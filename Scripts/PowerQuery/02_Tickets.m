// ============================================================================
// Query name: Tickets         (FACT table - one row per ticket, loaded)
//
// Cleaning decisions (talk-track for the interview is in Docs/INTERVIEW_NOTES.md)
//  1. Header row has "Last form update" TWICE. Promoting headers would give an
//     ambiguous "Last form update_1", so columns are renamed by position.
//     The 2nd one tracks status changes (Despatch Area 5S row: form updated
//     9/02 21:29, 2nd column 10/02 00:06 = when Stephanie changed the status
//     to Work Started), so it becomes "Status Last Updated".
//  2. Dates are Australian d/mm/yyyy h:mm -> typed with culture "en-AU".
//  3. Trailing blank row removed.
//  4. Escaped apostrophes ('' -> ') and double spaces cleaned in free text.
//  5. "Closing Comment" is 100% empty (nothing has been closed) -> removed.
//  6. Unique ID prefix -> Ticket Type (ER = Event Report, DEFECT = Abnormality,
//     blank = Scheduled Inspection checklist submission).
//  7. Asset "Area ➡ Equipment" split into two columns (key kept for DimAsset).
//  8. Priority "High - affecting production output" split into Level + Impact;
//     blanks -> "Not set" (all 8 are ERs raised before ~22 Jan, i.e. before the
//     field was mandatory).
//  9. Derived: age, days overdue, due-soon flag, has-update flag, shared
//     account flag, shift, recurring theme (ThemeRules), safety keyword flag.
// ============================================================================
let
    // ---------- 1. Load ----------
    AsOf = ReportInfo{0}[As Of Date],   // pAsOfDate, already coerced to a date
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

    // ---------- 2. Remove blank rows, blank strings -> null ----------
    NoBlankRows = Table.SelectRows(Renamed, each Text.Trim([Created]) <> ""),
    DropClosing = Table.RemoveColumns(NoBlankRows, {"Closing Comment"}),
    TextCols = Table.ColumnNames(DropClosing),
    Trimmed = Table.TransformColumns(DropClosing,
        List.Transform(TextCols, (c) => {c, each let t = Text.Trim(_) in if t = "" then null else t, type nullable text})
    ),

    // ---------- 3. Clean free text ----------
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

    // ---------- 4. Types (Australian dates) ----------
    Typed = Table.TransformColumnTypes(CleanedText, {
        {"Created",             type datetime},
        {"Due Date",            type date},
        {"Form Last Updated",   type datetime},
        {"Status Last Updated", type datetime}
    }, "en-AU"),

    // ---------- 5. Ticket type & number ----------
    AddType = Table.AddColumn(Typed, "Ticket Type", each
        let p = Text.BeforeDelimiter([Ticket ID] ?? "", "-") in
        if p = "ER" then "Event Report"
        else if p = "DEFECT" then "Abnormality"
        else "Scheduled Inspection", type text),
    AddNum = Table.AddColumn(AddType, "Ticket No", each
        if [Ticket ID] = null then null else Number.From(Text.AfterDelimiter([Ticket ID], "-")), Int64.Type),
    // Inspections have no ID -> give them a readable one for tables/drill-through
    AddIndex = Table.AddIndexColumn(AddNum, "Row Key", 1, 1, Int64.Type),
    AddLabel = Table.AddColumn(AddIndex, "Ticket", each
        [Ticket ID] ?? ("INSP-" & Text.PadStart(Text.From([Row Key]), 3, "0")), type text),

    // ---------- 6. Asset split ----------
    Arrow = " " & Character.FromNumber(10145) & " ",   // " ➡ " (U+27A1)
    // No arrow -> both columns get the whole Asset
    AddArea = Table.AddColumn(AddLabel, "Area", each List.First(Text.Split([Asset], Arrow)), type text),
    AddEquip = Table.AddColumn(AddArea, "Equipment", each List.Last(Text.Split([Asset], Arrow)), type text),

    // ---------- 7. Priority split ----------
    AddPriority = Table.AddColumn(AddEquip, "Priority", each
        if [Priority Raw] = null then (if [Ticket Type] = "Event Report" then "Not set" else "n/a")
        else Text.Trim(Text.BeforeDelimiter([Priority Raw], " - ")), type text),
    AddImpact = Table.AddColumn(AddPriority, "Priority Impact", each
        if [Priority Raw] = null then null else Text.Trim(Text.AfterDelimiter([Priority Raw], " - ")), type nullable text),
    AddPrioSort = Table.AddColumn(AddImpact, "Priority Sort", each
        List.PositionOf({"High", "Medium", "Low", "Not set", "n/a"}, [Priority]) + 1, Int64.Type),
    AddStatusSort = Table.AddColumn(AddPrioSort, "Status Sort", each
        List.PositionOf({"Overdue", "Open", "Work Started"}, [Status]) + 1, Int64.Type),

    // ---------- 8. Dates, ageing, overdue ----------
    AddCreatedDate = Table.AddColumn(AddStatusSort, "Created Date", each DateTime.Date([Created]), type date),
    AddHour  = Table.AddColumn(AddCreatedDate, "Created Hour", each Time.Hour([Created]), Int64.Type),
    // ASSUMPTION: 12h shifts 06:00-17:59 Day / 18:00-05:59 Night. Confirm with site.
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

    // ---------- 9. Behavioural / quality flags ----------
    AddHasUpdate = Table.AddColumn(AddDaysSinceUpdate, "Has Update Comment", each [Ticket Comments] <> null, type logical),
    SharedAccounts = {"Line", "GenericUser"},
    AddShared = Table.AddColumn(AddHasUpdate, "Raised On Shared Account", each
        List.Contains(SharedAccounts, [Created By]), type logical),

    // ---------- 10. Recurring theme + safety keyword ----------
    // Summary + comments, lower case, hyphens -> spaces, with a leading space so
    // " e stop" matches "E-stop" / "e stop" at the start of the text too.
    Separators = " -" & Character.FromNumber(8209),   // space, hyphen, non-breaking hyphen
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

    // ---------- 11. Tidy ----------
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
