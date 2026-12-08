// ============================================================================
// Query name: DimAsset          (loaded)  -  one row per Asset
// Adds a Department grouping so a shift manager can filter to "their" floor.
// ============================================================================
let
    Source   = Table.Distinct(Table.SelectColumns(Tickets, {"Asset", "Area", "Equipment"})),
    // Same mapping is copied in Scripts/Tools/export_deneb_samples.py (DEPT): change both.
    DeptMap  = {
        {"Process",     {"Extrusion", "Dry Process - Line A", "Dry Process - Line B", "DMH", "Line 7 Process", "Receivals", "IMS"}},
        {"Packing",     {"SBL Pack 1", "SBL Pack 2", "SBL Pack 3", "SBL Pack 1 and Pack 2 Palletisers",
                         "LBL Pack 5", "LBL Pack 6", "Line 7 Pack"}},
        {"Logistics",   {"Despatch"}},
        {"Site & GMP",  {"GMP Inspections", "Blue Tower", "Site - Environment"}}
    },
    AddDept  = Table.AddColumn(Source, "Department", each
        let m = List.Select(DeptMap, (d) => List.Contains(d{1}, [Area])) in
        if List.IsEmpty(m) then "Unmapped" else m{0}{0}, type text),
    Sorted   = Table.Sort(AddDept, {{"Department", Order.Ascending}, {"Area", Order.Ascending}, {"Equipment", Order.Ascending}})
in
    Sorted


// ============================================================================
// Query name: DimDate           (loaded)  -  Mark as Date Table on [Date]
// Spans first ticket created -> last due date, whole months, Monday weeks.
// ============================================================================
let
    AsOf     = ReportInfo{0}[As Of Date],
    AsOfWeek = Date.StartOfWeek(AsOf, Day.Monday),
    MinDate  = List.Min(Tickets[Created Date]),
    MaxDate  = List.Max(List.RemoveNulls(Tickets[Due Date]) & {AsOf}),
    Start    = Date.StartOfMonth(MinDate),
    End      = Date.EndOfMonth(MaxDate),
    Dates    = List.Dates(Start, Duration.Days(End - Start) + 1, #duration(1, 0, 0, 0)),
    T        = Table.FromList(Dates, Splitter.SplitByNothing(), type table [Date = date]),
    AddYear  = Table.AddColumn(T, "Year", each Date.Year([Date]), Int64.Type),
    AddMonth = Table.AddColumn(AddYear, "Month", each Date.ToText([Date], "MMM yyyy", "en-AU"), type text),
    AddMSort = Table.AddColumn(AddMonth, "Month Sort", each [Year] * 100 + Date.Month([Date]), Int64.Type),
    AddWeek  = Table.AddColumn(AddMSort, "Week Start", each Date.StartOfWeek([Date], Day.Monday), type date),
    AddWLbl  = Table.AddColumn(AddWeek, "Week", each "Wk " & Date.ToText([Week Start], "dd MMM", "en-AU"), type text),
    AddDow   = Table.AddColumn(AddWLbl, "Weekday", each Date.ToText([Date], "ddd", "en-AU"), type text),
    AddDowN  = Table.AddColumn(AddDow, "Weekday No", each Date.DayOfWeek([Date], Day.Monday) + 1, Int64.Type),
    AddRelW  = Table.AddColumn(AddDowN, "Weeks From As-Of", each
        Number.IntegerDivide(Duration.Days([Week Start] - AsOfWeek), 7), Int64.Type),
    AddCur   = Table.AddColumn(AddRelW, "Is As-Of Week", each [#"Weeks From As-Of"] = 0, type logical)
in
    AddCur


// ============================================================================
// Query name: ReportInfo        (loaded, hidden)  -  exposes pAsOfDate to DAX
// The one place pAsOfDate is turned into a date (works whether the parameter
// is Date, Date/Time or d/mm/yyyy Text). Tickets and DimDate read it from here.
// ============================================================================
let
    Source = #table(type table [#"As Of Date" = date], {{Date.From(pAsOfDate, "en-AU")}})
in
    Source
