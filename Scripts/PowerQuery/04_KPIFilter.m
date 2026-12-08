// ============================================================================
// Query name: KPIFilter         (loaded, hidden)  -  makes the KPI cards clickable
//
// One row per ticket per KPI card it counts towards. A ticket can sit in
// several (overdue AND high priority), so this is a bridge table:
//   KPIFilter[Row Key]  *--1  Tickets[Row Key]   cross filter: BOTH
// Overview: a hidden slicer on KPIFilter[KPI], set by bookmark buttons over
// each card. Action list: the same field as a visible button slicer.
// Rules count ERs + abnormalities; the Overview page filter (Event Reports)
// keeps its cards to ERs.
// The rules match the card measures in Scripts/DAX/measures.dax.
// ============================================================================
let
    AsOfWeek = Date.StartOfWeek(ReportInfo{0}[As Of Date], Day.Monday),
    T = Table.SelectColumns(Tickets, {"Row Key", "Ticket Type", "Days Overdue",
        "Has Update Comment", "Due Next 7 Days", "Priority", "Created Date"}),
    IsIssue = (r) => r[Ticket Type] <> "Scheduled Inspection",
    Rules = {
        {1, "Overdue",              (r) => IsIssue(r) and r[Days Overdue] <> null},
        {2, "Overdue, no update",   (r) => IsIssue(r) and r[Days Overdue] <> null and not r[Has Update Comment]},
        {3, "Due in 7 days",        (r) => IsIssue(r) and r[Due Next 7 Days]},
        {4, "High priority",        (r) => r[Priority] = "High"},
        {5, "New this week",        (r) => IsIssue(r) and Date.StartOfWeek(r[Created Date], Day.Monday) = AsOfWeek}
    },
    PerRule = List.Transform(Rules, (rule) =>
        Table.AddColumn(
            Table.AddColumn(
                Table.SelectColumns(Table.SelectRows(T, rule{2}), {"Row Key"}),
                "KPI", each rule{1}, type text),
            "KPI Sort", each rule{0}, Int64.Type)),
    Combined = Table.Combine(PerRule),
    Typed = Table.TransformColumnTypes(Combined, {{"Row Key", Int64.Type}})
in
    Typed
