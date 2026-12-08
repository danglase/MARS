let
    // 1. Load
    AsOf = ReportInfo{0}[As Of Date],
    Source = Csv.Document(
        File.Contents(pSourceFile),
        [Delimiter = ",", Columns = 17, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]
    ),
    SkipHeader = Table.Skip(Source, 1),
    Renamed = Table.RenameColumns(SkipHeader, {
        {"Column1",  "Created"},
        {"Column2",  "Status"},
        {"Column3",  "Closing Comment"},
        {"Column4",  "Ticket Comments"},
        {"Column5",  "Due Date"},
        {"Column6",  "Priority Raw"},
        {"Column7",  "Summary"},
        {"Column8",  "Form"},
        {"Column9",  "Ticket ID"},
        {"Column10", "Folder"},
        {"Column11", "Asset"},
        {"Column12", "Reported By"},
        {"Column13", "Status Updated By"},
        {"Column14", "Created By"},
        {"Column15", "Form Last Updated"},
        {"Column16", "Form Updated By"},
        {"Column17", "Status Last Updated"}
    }),

    // 2. Remove blank rows
    NoBlankRows = Table.SelectRows(Renamed, each Text.Trim([Created]) <> ""),
    DropClosing = Table.RemoveColumns(NoBlankRows, {"Closing Comment"}),
    TextCols = Table.ColumnNames(DropClosing),
    Trimmed = Table.TransformColumns(DropClosing,
        List.Transform(TextCols, (c) => {c, each let t = Text.Trim(_) in if t = "" then null else t, type nullable text})
    ),

    // 3. Clean text
    CleanText = (t as nullable text) as nullable text =>
        if t = null then null else
        let
            fixQuotes = Text.Replace(t, "''", "'"),
            words     = List.Select(Text.Split(fixQuotes, " "), each _ <> "")
        in
            Text.Combine(words, " "),
    CleanedText = Table.TransformColumns(Trimmed, {
        {"Summary",         CleanText, type nullable text},
        {"Ticket Comments", CleanText, type nullable text}
    }),

    // 4. Australian dates
    Typed = Table.TransformColumnTypes(CleanedText, {
        {"Created",             type datetime},
        {"Due Date",            type date},
        {"Form Last Updated",   type datetime},
        {"Status Last Updated", type datetime}
    }, "en-AU"),

    // 5. Ticket type & number
    AddType = Table.AddColumn(Typed, "Ticket Type", each
        let p = Text.BeforeDelimiter([Ticket ID] ?? "", "-") in
        if p = "ER" then "Event Report"
        else if p = "DEFECT" then "Abnormality"
        else "Scheduled Inspection", type text),
    AddNum = Table.AddColumn(AddType, "Ticket No", each
        if [Ticket ID] = null then null else Number.From(Text.AfterDelimiter([Ticket ID], "-")), Int64.Type),
    AddIndex = Table.AddIndexColumn(AddNum, "Row Key", 1, 1, Int64.Type),
    AddLabel = Table.AddColumn(AddIndex, "Ticket", each
        [Ticket ID] ?? ("INSP-" & Text.PadStart(Text.From([Row Key]), 3, "0")), type text),

    // 6. Asset split
    Arrow = " " & Character.FromNumber(10145) & " ",
    AddArea = Table.AddColumn(AddLabel, "Area", each List.First(Text.Split([Asset], Arrow)), type text),
    AddEquip = Table.AddColumn(AddArea, "Equipment", each List.Last(Text.Split([Asset], Arrow)), type text),

    // 7. Priority split
    AddPriority = Table.AddColumn(AddEquip, "Priority", each
        if [Priority Raw] = null then (if [Ticket Type] = "Event Report" then "Not set" else "n/a")
        else Text.Trim(Text.BeforeDelimiter([Priority Raw], " - ")), type text),
    AddImpact = Table.AddColumn(AddPriority, "Priority Impact", each
        if [Priority Raw] = null then null else Text.Trim(Text.AfterDelimiter([Priority Raw], " - ")), type nullable text),
    AddPrioSort = Table.AddColumn(AddImpact, "Priority Sort", each
        List.PositionOf({"High", "Medium", "Low", "Not set", "n/a"}, [Priority]) + 1, Int64.Type),
    AddStatusSort = Table.AddColumn(AddPrioSort, "Status Sort", each
        List.PositionOf({"Overdue", "Open", "Work Started"}, [Status]) + 1, Int64.Type),

    // 8. Dates, ageing, overdue
    AddCreatedDate = Table.AddColumn(AddStatusSort, "Created Date", each DateTime.Date([Created]), type date),
    AddHour  = Table.AddColumn(AddCreatedDate, "Created Hour", each Time.Hour([Created]), Int64.Type),
    AddShift = Table.AddColumn(AddHour, "Shift", each
        if [Created Hour] >= 6 and [Created Hour] < 18 then "Day" else "Night", type text),
    AddAge = Table.AddColumn(AddShift, "Age (days)", each
        Duration.Days(AsOf - [Created Date]), Int64.Type),
    AddAgeBand = Table.AddColumn(AddAge, "Age Band", each
		if [#"Age (days)"] <= 7 then "0-7 days"
		else if [#"Age (days)"] <= 14 then "8-14 days"
		else if [#"Age (days)"] <= 28 then "15-28 days"
		else "29+ days", type text),
    AddAgeBandSort = Table.AddColumn(AddAgeBand, "Age Band Sort", each
        List.PositionOf({"0-7 days", "8-14 days", "15-28 days", "29+ days"}, [Age Band]) + 1, Int64.Type),
    AddDaysOver = Table.AddColumn(AddAgeBandSort, "Days Overdue", each
        if [Due Date] <> null and [Due Date] < AsOf then Duration.Days(AsOf - [Due Date]) else null,
        type nullable number),
    AddDueSoon = Table.AddColumn(AddDaysOver, "Due Next 7 Days", each
        [Due Date] <> null and [Due Date] >= AsOf and [Due Date] <= Date.AddDays(AsOf, 7), type logical),
    AddDaysSinceUpdate = Table.AddColumn(AddDueSoon, "Days Since Update", each
        Duration.Days(AsOf - DateTime.Date([Status Last Updated])), Int64.Type),

    // 9. Quality flags
    AddHasUpdate = Table.AddColumn(AddDaysSinceUpdate, "Has Update Comment", each [Ticket Comments] <> null, type logical),
    SharedAccounts = {"Line", "GenericUser"},
    AddShared = Table.AddColumn(AddHasUpdate, "Raised On Shared Account", each
        List.Contains(SharedAccounts, [Created By]), type logical),

    // 10. Recurring theme
    Separators = " -" & Character.FromNumber(8209),
    AddSearch = Table.AddColumn(AddShared, "Search Text", each
        let
            t     = Text.Lower(Text.Combine(List.RemoveNulls({[Summary], [Ticket Comments]}), " ")),
            words = List.Select(Text.SplitAny(t, Separators), each _ <> "")
        in
            " " & Text.Combine(words, " "), type text),
    Rules = List.Buffer(Table.ToRecords(ThemeRules)),
    HasAny = (t as text, words as list) as logical => List.MatchesAny(words, (k) => Text.Contains(t, k)),
    AddTheme = Table.AddColumn(AddSearch, "Theme", each
        if [Ticket Type] = "Scheduled Inspection" then "n/a (inspection)"
        else (List.First(List.Select(Rules, (r) => HasAny([Search Text], r[KeywordList])), [Theme = "Other / one-off"]))[Theme], type text),
    SafetyWords = {"injur", "health", "hazard", "estop", " e stop", "guard"},
    AddSafety = Table.AddColumn(AddTheme, "People Safety Flag", each HasAny([Search Text], SafetyWords), type logical),

    // 11. Tidy
    Removed = Table.RemoveColumns(AddSafety, {"Priority Raw", "Form Updated By", "Search Text"}),
    Reordered = Table.ReorderColumns(Removed, {
        "Row Key", "Ticket", "Ticket ID", "Ticket No", "Ticket Type", "Form", "Folder",
        "Status", "Status Sort", "Priority", "Priority Sort", "Priority Impact",
        "Asset", "Area", "Equipment", "Theme", "People Safety Flag",
        "Summary", "Ticket Comments", "Has Update Comment",
        "Created", "Created Date", "Created Hour", "Shift", "Due Date",
        "Age (days)", "Age Band", "Age Band Sort", "Days Overdue", "Due Next 7 Days",
        "Status Last Updated", "Days Since Update", "Form Last Updated",
        "Reported By", "Created By", "Status Updated By", "Raised On Shared Account"
    })
in
    Reordered