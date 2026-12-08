// ============================================================================
// PARAMETERS  (Home > Manage Parameters > New Parameter, or Advanced Editor)
// Create each block below as its own query. Mark both as Parameters.
// ============================================================================

// ---- Query name: pSourceFile  (Type: Text) --------------------------------
// Full path to the CSV. Change this once and every query follows.
"C:\MARS\Data\tickets-dataset.csv" meta [IsParameterQuery = true, Type = "Text", IsParameterQueryRequired = true]


// ---- Query name: pAsOfDate  (Type: Date) ----------------------------------
// The "today" used for ageing and overdue maths.
// The extract was taken on 14-Feb-2024 (latest timestamp in the file is
// 14/02/2024 09:57). Using the real today would make every ticket ~3 years
// old, so the snapshot date is pinned here.
// In production swap the value for: Date.From(DateTime.LocalNow())
#date(2024, 2, 14) meta [IsParameterQuery = true, Type = "Date", IsParameterQueryRequired = true]
