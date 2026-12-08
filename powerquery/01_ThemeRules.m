// ============================================================================
// Query name: ThemeRules        (right-click > uncheck "Enable load")
//
// Keyword lookup that tags each ticket with a recurring-issue theme.
// Rules are checked top to bottom; first match wins. Shift managers can add
// a row here (or move this to a SharePoint list / Excel table) without
// touching any other query.
// ============================================================================
let
    Source = #table(
        type table [Order = Int64.Type, Theme = text, Keywords = text],
        {
            {1, "Pilz safety PLC", "pilz|safety plc|safety zone|safeties|safety fault"},
            {2, "Vision / date code", "vision|datecode|date code|camera|gp777"},
            {3, "WRS drain", "wrs|drain"},
            {4, "Material supply", "stpp|shortage|short of|supplier|supplied|telescoped|bsb"},
            {5, "Master data", "scanned it into the system|mrp|auto queue"},
            {6, "Film & splice", "film|splice|sealer"},
            {7, "AGV & despatch", "agv|roller door"},
            {8, "Air lines", "air hose|airline|air line|pneumatic"},
            {9, "Product quality", "kibble|moisture|dye|density|foreign|rubber seal|wedgy|out of tolerance|over dispensing"}
        }
    ),
    // Turn "a|b|c" into a list once, so the fact query doesn't re-split per row
    AddList = Table.AddColumn(Source, "KeywordList", each Text.Split([Keywords], "|"), type list),
    Sorted  = Table.Sort(AddList, {{"Order", Order.Ascending}}),
    Buffered = Table.Buffer(Sorted)
in
    Buffered
