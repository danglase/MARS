"""Independent re-implementation of the Power Query logic in pandas.

Run:  python Scripts/Tools/expected_values.py > Data/expected-values.txt
Prints the numbers each Power BI visual should show, so the .pbix can be
checked against a second source (a "unit test" for the dashboard).
"""
import sys
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parents[2]  # Scripts/Tools -> repo root
AS_OF = pd.Timestamp("2024-02-14")
THEMES = [
    ("Pilz safety PLC", "pilz|safety plc|safety zone|safeties|safety fault"),
    ("Vision / date code", "vision|datecode|date code|camera|gp777"),
    ("WRS drain", "wrs|drain"),
    ("Material supply", "stpp|shortage|short of|supplier|supplied|telescoped|bsb"),
    ("Master data", "scanned it into the system|mrp|auto queue"),
    ("Film & splice", "film|splice|sealer"),
    ("AGV & despatch", "agv|roller door"),
    ("Air lines", "air hose|airline|air line|pneumatic"),
    ("Product quality", "kibble|moisture|dye|density|foreign|rubber seal|wedgy|out of tolerance|over dispensing"),
]
THEMES = [(name, kws.split("|")) for name, kws in THEMES]
SAFETY = ["injur", "health", "hazard", "estop", " e stop", "guard"]
SHARED_ACCOUNTS = ["Line", "GenericUser"]
PRIORITY_ORDER = ["High", "Medium", "Low", "Not set", "n/a"]
AGE_BANDS = ([-1, 7, 14, 28, 10_000], ["0-7 days", "8-14 days", "15-28 days", "29+ days"])


def week_start(d: pd.Series) -> pd.Series:
    return d - pd.to_timedelta(d.dt.weekday, unit="D")


def theme(t: str) -> str:
    """t is the lower-cased search text."""
    return next((name for name, kws in THEMES if any(k in t for k in kws)), "Other / one-off")


def load(path: Path) -> pd.DataFrame:
    df = pd.read_csv(path, header=None, skiprows=1, dtype=str)
    df.columns = ["Created", "Status", "Closing Comment", "Ticket Comments", "Due Date",
                  "Priority Raw", "Summary", "Form", "Ticket ID", "Folder", "Asset",
                  "Reported By", "Status Updated By", "Created By", "Form Last Updated",
                  "Form Updated By", "Status Last Updated"]
    df = df[df["Created"].fillna("").str.strip() != ""].copy()
    for c in ["Summary", "Ticket Comments"]:
        df[c] = df[c].str.replace("''", "'", regex=False).str.split().str.join(" ")
    for c in ["Created", "Form Last Updated", "Status Last Updated"]:
        df[c] = pd.to_datetime(df[c], dayfirst=True)
    df["Due Date"] = pd.to_datetime(df["Due Date"], dayfirst=True)
    prefix = df["Ticket ID"].fillna("").str.split("-").str[0]
    df["Ticket Type"] = prefix.map({"ER": "Event Report", "DEFECT": "Abnormality"}).fillna("Scheduled Inspection")
    parts = df["Asset"].str.split(" ➡ ", n=1, expand=True)
    df["Area"], df["Equipment"] = parts[0], parts[1].fillna(parts[0])
    df["Priority"] = df["Priority Raw"].str.split(" - ").str[0]
    df.loc[df["Priority"].isna() & (df["Ticket Type"] == "Event Report"), "Priority"] = "Not set"
    df["Priority"] = df["Priority"].fillna("n/a")
    df["Created Date"] = df["Created"].dt.normalize()
    df["Age (days)"] = (AS_OF - df["Created Date"]).dt.days
    df["Days Overdue"] = (AS_OF - df["Due Date"]).dt.days.where(df["Due Date"] < AS_OF)
    df["Has Update Comment"] = df["Ticket Comments"].notna()
    # Same search text as Power Query: lower case, hyphens -> spaces, leading space
    txt = " " + (df["Summary"].fillna("") + " " + df["Ticket Comments"].fillna("")).str.lower() \
        .str.replace("[-\u2011]", " ", regex=True).str.split().str.join(" ")
    df["Theme"] = txt.map(theme).where(df["Ticket Type"] != "Scheduled Inspection", "n/a (inspection)")
    df["People Safety Flag"] = txt.apply(lambda t: any(k in t for k in SAFETY))
    df["Raised On Shared Account"] = df["Created By"].isin(SHARED_ACCOUNTS)
    df["Age Band"] = pd.cut(df["Age (days)"], AGE_BANDS[0], labels=AGE_BANDS[1])
    df["Week Start"] = week_start(df["Created Date"])
    return df


def main() -> None:
    df = load(Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "Data" / "tickets-dataset.csv")
    er = df[df["Ticket Type"] == "Event Report"]
    issues = df[df["Ticket Type"] != "Scheduled Inspection"]
    od = er[er["Status"] == "Overdue"]
    wk0 = AS_OF - pd.Timedelta(days=AS_OF.weekday())

    print("== KPI cards ==")
    print(f"Rows (tickets)            {len(df)}")
    print(f"Ticket types              {df['Ticket Type'].value_counts().to_dict()}")
    print(f"Event Reports             {len(er)}")
    print(f"Overdue ERs               {len(od)}  ({len(od)/len(er):.0%})")
    print(f"Avg / max days overdue    {od['Days Overdue'].mean():.1f} / {od['Days Overdue'].max():.0f}")
    print(f"Overdue - no update       {(~od['Has Update Comment']).sum()}")
    print(f"Overdue - has update      {od['Has Update Comment'].sum()}")
    due7 = issues[(issues['Due Date'] >= AS_OF) & (issues['Due Date'] <= AS_OF + pd.Timedelta(days=7))]
    print(f"Due next 7 days (issues)  {len(due7)}")
    print(f"High priority ERs         {(er['Priority']=='High').sum()}")
    print(f"New ERs this week (Mon {wk0:%d %b})  {(er['Week Start']==wk0).sum()}")
    print(f"New ERs last week         {(er['Week Start']==wk0-pd.Timedelta(days=7)).sum()}")
    prior4 = er['Week Start'].between(wk0 - pd.Timedelta(days=28), wk0 - pd.Timedelta(days=7)).sum() / 4
    print(f"New ERs prior 4-wk avg    {prior4:.1f}")
    print(f"Avg age of issues (days)  {issues['Age (days)'].mean():.1f}")
    print(f"Issue age bands           {issues['Age Band'].value_counts().sort_index().to_dict()}")
    print(f"Safety-flagged issues     {issues['People Safety Flag'].sum()}  {issues.loc[issues['People Safety Flag'],'Ticket ID'].tolist()}")

    print("\n== ERs by week created x priority ==")
    print(pd.crosstab(er["Week Start"].dt.strftime("%d %b"), er["Priority"]).to_string())
    print("\n== ERs by area x status ==")
    print(pd.crosstab(er["Area"], er["Status"], margins=True).sort_values("All", ascending=False).to_string())
    print("\n== Issues by theme ==")
    print(pd.crosstab(issues["Theme"], issues["Ticket Type"], margins=True).sort_values("All", ascending=False).to_string())
    print("\n== Overdue action list ==")
    cols = ["Ticket ID", "Area", "Priority", "Days Overdue", "Has Update Comment", "Status Updated By"]
    print(od.sort_values("Days Overdue", ascending=False)[cols].to_string(index=False))
    print("\n== Data health ==")
    print(f"ERs with priority not set {(er['Priority']=='Not set').sum()}")
    print(f"Abnormalities w/o due date {issues[(issues['Ticket Type']=='Abnormality') & issues['Due Date'].isna()].shape[0]} of {(issues['Ticket Type']=='Abnormality').sum()}")
    shared = df["Raised On Shared Account"]
    print(f"Raised on shared account  {shared.sum()} of {len(df)} ({shared.mean():.0%})")
    print(f"Closed tickets in extract {0 if 'Closed' not in df['Status'].values else (df['Status']=='Closed').sum()}")


if __name__ == "__main__":
    main()
