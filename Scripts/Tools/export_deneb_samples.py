"""Write the rows each Deneb visual will receive from Power BI, as JSON.

Run:  python Scripts/Tools/export_deneb_samples.py
Output: Data/Deneb-Samples/<visual>.json, using the same field names the
Power BI field well passes to Deneb. These rows feed Scripts/Tools/render_deneb.mjs,
so every spec is rendered against real values before it goes into Power BI.
"""
import json
import sys
from pathlib import Path

import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from expected_values import AS_OF, ROOT, load  # noqa: E402

# Copy of DeptMap in Scripts/PowerQuery/03_Dimensions.m (DimAsset): change both.
DEPT = {
    "Process": ["Extrusion", "Dry Process - Line A", "Dry Process - Line B", "DMH", "Line 7 Process", "Receivals", "IMS"],
    "Packing": ["SBL Pack 1", "SBL Pack 2", "SBL Pack 3", "SBL Pack 1 and Pack 2 Palletisers", "LBL Pack 5", "LBL Pack 6", "Line 7 Pack"],
    "Logistics": ["Despatch"],
    "Site & GMP": ["GMP Inspections", "Blue Tower", "Site - Environment"],
}
AREA_TO_DEPT = {a: d for d, areas in DEPT.items() for a in areas}
OUT = ROOT / "Data" / "Deneb-Samples"


def week(s: pd.Series) -> pd.Series:
    return s - pd.to_timedelta(s.dt.weekday, unit="D")


def dump(name: str, df: pd.DataFrame) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    recs = json.loads(df.to_json(orient="records", date_format="iso"))
    (OUT / f"{name}.json").write_text(json.dumps(recs, indent=1))
    print(f"{name:<22} {len(recs):>3} rows")


def main() -> None:
    df = load(ROOT / "Data" / "tickets-dataset.csv")
    df["Department"] = df["Area"].map(AREA_TO_DEPT).fillna("Unmapped")
    er = df[df["Ticket Type"] == "Event Report"]
    issues = df[df["Ticket Type"] != "Scheduled Inspection"]
    sort = {"High": 1, "Medium": 2, "Low": 3, "Not set": 4}

    d = er.groupby(["Created Date", "Priority"]).size().rename("Event Reports").reset_index()
    d = d.rename(columns={"Created Date": "Date"})
    d["Priority Sort"] = d["Priority"].map(sort)
    dump("raised-by-day", d)

    a = er.groupby("Area").agg(**{"Event Reports": ("Status", "size"),
                                  "Overdue ERs": ("Status", lambda s: (s == "Overdue").sum())}).reset_index()
    a["Overdue ERs"] = a["Overdue ERs"].replace(0, None)  # a blank measure arrives as null
    dump("area-overdue", a)

    t = issues.groupby("Theme").size().rename("Issues").reset_index()
    dump("themes", t)

    bands = pd.cut(issues["Age (days)"], [-1, 7, 14, 28, 10_000], labels=["0-7 days", "8-14 days", "15-28 days", "29+ days"])
    g = issues.groupby(bands, observed=True).size().rename("Issues").reset_index().rename(columns={"Age (days)": "Age Band"})
    g["Age Band Sort"] = range(1, len(g) + 1)
    dump("ageing", g)

    raised = er.groupby("Week Start").size().rename("Event Reports")
    due = er.groupby(week(er["Due Date"].dropna())).size().rename("ERs Due")
    r = pd.concat([raised, due], axis=1).reset_index().rename(columns={"index": "Week Start"})
    r["As Of Date"] = AS_OF
    dump("raised-vs-due", r.sort_values("Week Start"))

    h = issues.groupby(["Theme", "Department"]).size().rename("Issues").reset_index()
    dump("theme-heatmap", h)

    c = df.groupby("Created By").size().rename("Tickets").reset_index()
    c["Raised On Shared Account"] = c["Created By"].isin(["Line", "GenericUser"])
    dump("created-by", c)


if __name__ == "__main__":
    main()
