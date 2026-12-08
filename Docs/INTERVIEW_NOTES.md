# Part 1 talk-track: dashboard showcase (30 min)

## 1. The user and the job (2 min)
- The users are shift managers running a **weekly review** for 120 operators. They need three things: what's overdue, what's about to be, and what keeps coming back.
- The design follows from that. One page answers "what do we do this week" in under 10 seconds, with the big red number first. Every other page is a drill-down.

## 2. Power Query: cleaning decisions (5 min)
| Issue found | Fix | Why it matters |
|---|---|---|
| Header has **"Last form update" twice** | Rename by position. The 2nd column is the status-change timestamp, which I checked against the Despatch row where the status changed at 00:06 | Promoting headers silently creates `…_1`, which is ambiguous |
| Australian dates `d/mm/yyyy h:mm` | Type with culture `en-AU` | With US culture, 1/02 would become 2 Jan |
| Escaped apostrophes `''` and double spaces | Cleaned in the free-text fields | Clean text in tooltips and the drill-through |
| `Closing Comment` 100% empty, **0 closed tickets** | Column dropped. Flagged in the data health card on Trends & themes | The extract has no closures, so cycle time can't be measured yet |
| `Area ➡ Equipment` in one field | Split into Area and Equipment, plus a Department grouping in DimAsset | Managers filter to their own floor |
| Priority as a sentence, 8 blank | Split into Level + Impact; blank becomes "Not set" | All 8 blanks were raised before ~22 Jan, so the field probably became mandatory then |
| 80 rows are checklist submissions with no ID or description | `Ticket Type` comes from the ID prefix. Issue KPIs exclude inspections | Otherwise "open tickets" is inflated by 80 |
| "Today" for ageing | Parameter `pAsOfDate` = 14 Feb 2024, the extract date | `TODAY()` would make everything 2+ years overdue. One line switches it to live |
| Recurring causes are buried in free text | A `ThemeRules` keyword table, first match wins, editable | Turns descriptions into trend data with no ML needed. Easy to explain and to change |

Query groups: Parameters / Staging / Fact / Dimensions. Staging queries are not loaded.

## 3. Model (5 min)
- **Star schema**: `Tickets` fact, plus `DimDate` (marked as date table) and `DimAsset`. `ReportInfo` holds the as-of date for DAX.
- **Role-playing date**: Created is the active relationship, Due is inactive and used through `USERELATIONSHIP` in `[ERs Due]`. That gives "raised vs falling due" on one axis.
- All relationships are single direction except one: the `KPIFilter` bridge to Tickets is **Both**, so clicking a KPI (a ticket can count towards several) filters the page. It's isolated, so there are no ambiguous filter paths. Measures live in one table per report page (`_Overview`, `_Action`, `_Trends`), so whoever maintains a page finds its logic in one place.
- Ageing is precomputed in PQ for slicer-friendly bands. Flow measures are in DAX.
- Validation: `Scripts/Tools/expected_values.py` re-implements the logic in pandas. I reconciled every card against it, which is effectively a unit test for the report.

## 4. Visual design for the shop floor (8 min)
- **Colour has one job each.** Mars blue is the frame. Red appears only when something is overdue. Priority and age use one blue ramp, darker meaning more urgent or older. I checked the palette with a colour-blind simulation (see DESIGN.md). That's why Mars teal is only an accent: at 1.8:1 contrast it would disappear on a projector.
- **One hero number** (17 overdue). Every other tile is quiet.
- **Action, not just information**: the "Overdue, no update" tile (5) is the escalation list. The 12 overdue tickets that do have an update are probably admin: close them or reset the due date.
- **Deneb (Vega-Lite)** for full control: 2px gaps instead of borders, selective labels, no dual axis, and Power BI tooltips and cross-filtering still work. Specs live in git, so they can be reviewed and reused.
- Tooltip page and right-click drill-through to the full ticket text, so nobody has to open the source system mid-meeting.

## 5. What the data says (5 min), my opening for the demo
1. **17 of 46 ERs (37%) are overdue**, on average 11 days late. All 8 ERs with no priority set are among them: the oldest tickets were never triaged.
2. **5 overdue ERs have no update at all**, including **ER-61 (air quality, health, High)** and **ER-77 (wedgy kibble, High)**. Those are the first escalations.
3. **ER-13, the oldest overdue ticket (25 days)**: an operator couldn't find an E-stop on the lung stuffer. It's flagged for safety. Is the guarding/E-stop action closed?
4. **Recurring themes**:
   - **Pilz safety PLC** tripped 4 times across Extrusion, IMS and Pack 1, and dropped the whole pack hall. One root cause, four tickets, still waiting on the vendor.
   - **Vision/date code on Pack 3 (GP777)**: 3 tickets, with a training gap called out explicitly.
   - **WRS drain**: 2 tickets, with an excessive-reject-batches RCA open.
   - **Material supply (STPP)**: repeated weekend call-outs because MRP safety stock isn't driving requirements.
5. **Data health**: 50% of tickets are raised on shared logins ("Line", "GenericUser"), so there's no accountability trail. 25 of 27 abnormalities have no due date, so nothing makes them age.

**Recommendations**:
- Close the loop by making a closing comment mandatory, so cycle time becomes measurable.
- Use named logins.
- Make priority and due date mandatory on abnormalities.
- Review the "no update" list first in every weekly meeting.

## 6. Next steps if I had more time
- Incremental refresh and a direct connection to the ticketing system's API or SQL instead of CSV.
- Row-level security by department.
- Replace keyword themes with an LLM classification step, keeping the keyword table as the fallback and audit trail.
- A Power Automate alert when an ER passes its due date with no update.

## Parts 2 and 3 quick prep
- **SQL + AI**: think aloud and state the expected result before running anything. Ask the AI for an explanation and the edge cases, not just the fix. Verify with a small test query, and check the execution plan or indexes when optimising.
- **Roadblock role-play**: start with safety, then stop the bleeding (containment), then communicate (who needs to know and by when), then find the root cause (5-why / 10-step), then prevent recurrence. Say the trade-off out loud.
