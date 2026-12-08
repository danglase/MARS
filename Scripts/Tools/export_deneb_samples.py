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
from expected_values import AS_OF, PRIORITY_ORDER, ROOT, load, week_start  # noqa: E402

# Copy of DeptMap in Scripts/PowerQuery/03_Dimensions.m (DimAsset): change both.
DEPT = {
    "Process": ["Extrusion", "Dry Process - Line A", "Dry Process - Line B", "DMH", "Line 7 Process", "Receivals", "IMS"],
    "Packing": ["SBL Pack 1", "SBL Pack 2", "SBL Pack 3", "SBL Pack 1 and Pack 2 Palletisers", "LBL Pack 5", "LBL Pack 6", "Line 7 Pack"],
    "Logistics": ["Despatch"],
    "Site & GMP": ["GMP Inspections", "Blue Tower", "Site - Environment"],
}
AREA_TO_DEPT = {a: d for d, areas in DEPT.items() for a in areas}
OUT = ROOT / "Data" / "Deneb-Samples"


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

    d = er.groupby(["Created Date", "Priority"]).size().rename("Event Reports").reset_index()
    d = d.rename(columns={"Created Date": "Date"})
    d["Priority Sort"] = d["Priority"].map(PRIORITY_ORDER.index) + 1
    dump("raised-by-day", d)

    a = er.groupby("Area").agg(**{"Event Reports": ("Status", "size"),
                                  "Overdue ERs": ("Status", lambda s: (s == "Overdue").sum())}).reset_index()
    a["Overdue ERs"] = a["Overdue ERs"].replace(0, None)  # a blank measure arrives as null
    dump("area-overdue", a)

    t = issues.groupby("Theme").size().rename("Issues").reset_index()
    dump("themes", t)

    g = issues.groupby("Age Band", observed=True).size().rename("Issues").reset_index()
    g["Age Band Sort"] = range(1, len(g) + 1)
    dump("ageing", g)

    raised = er.groupby("Week Start").size().rename("Event Reports")
    due = er.groupby(week_start(er["Due Date"].dropna())).size().rename("ERs Due")
    r = pd.concat([raised, due], axis=1).reset_index().rename(columns={"index": "Week Start"})
    r["As Of Date"] = AS_OF
    dump("raised-vs-due", r.sort_values("Week Start"))

    h = issues.groupby(["Theme", "Department"]).size().rename("Issues").reset_index()
    dump("theme-heatmap", h)

    c = df.groupby(["Created By", "Raised On Shared Account"]).size().rename("Tickets").reset_index()
    dump("created-by", c)


if __name__ == "__main__":
    main()
