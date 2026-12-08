# Build guide: ER Weekly Review dashboard (Power BI Desktop)

Target time is about 2.5 hours. Every query, measure and colour is already in this repo, so most of the work is pasting and laying out visuals.

| Step | What | Time |
|---|---|---|
| 1 | Power Query (parameters, fact, dimensions) | 30 min |
| 2 | Model: relationships, sort-by, hide columns | 15 min |
| 3 | Measures | 20 min |
| 4 | Theme, Deneb charts, 4 report pages + drill-through | 75 min |
| 5 | Check against `docs/expected-values.txt` | 10 min |

---

## 1. Power Query

1. Copy `data/tickets-dataset.csv` somewhere local, for example `C:\MARS\data\`.
2. **Home > Transform data**. For each query below, use **New Source > Blank Query > Advanced Editor**, paste the code, then rename the query to the name shown in the file header.

| Query | File | Load? |
|---|---|---|
| `pSourceFile` (parameter) | `powerquery/00_Parameters.m` (first block) | n/a |
| `pAsOfDate` (parameter) | `powerquery/00_Parameters.m` (second block) | n/a |
| `ThemeRules` | `powerquery/01_ThemeRules.m` | **Untick "Enable load"** |
| `Tickets` | `powerquery/02_Tickets.m` | Yes |
| `DimAsset` | `powerquery/03_Dimensions.m` (block 1) | Yes |
| `DimDate` | `powerquery/03_Dimensions.m` (block 2) | Yes |
| `ReportInfo` | `powerquery/03_Dimensions.m` (block 3) | Yes |

3. Set `pSourceFile` to your local path.
4. Put the queries in groups (right-click > Move to group): **Parameters**, **Staging** (ThemeRules), **Fact**, **Dimensions**. Interviewers notice this.
5. Check that `Tickets` has **153 rows**, that Due Date shows as a date (for example 29/01/2024), and that there are no errors (**View > Column quality**).
6. **Close & Apply**.

> If `Character.FromNumber(10145)` is rejected, replace the `Arrow` step with `Arrow = " ➡ "`, pasting the arrow straight from the CSV.

## 2. Model view

Relationships, all single direction and many-to-one:

| From (many) | To (one) | Active |
|---|---|---|
| `Tickets[Created Date]` | `DimDate[Date]` | ✅ |
| `Tickets[Due Date]` | `DimDate[Date]` | ❌ inactive (used by the `[ERs Due]` measure) |
| `Tickets[Asset]` | `DimAsset[Asset]` | ✅ |

`ReportInfo` stays disconnected.

Housekeeping:
- `DimDate`: **Mark as date table** on `[Date]`. Set Month to sort by `Month Sort` and Weekday to sort by `Weekday No`.
- `Tickets`: Status sorts by `Status Sort`, Priority by `Priority Sort`, Age Band by `Age Band Sort`.
- Hide the sort columns, `Row Key`, `Ticket No`, `Asset` in the fact table, and Area/Equipment in the fact table. Slicers should use the `DimAsset` columns.
- Formats: `Created` as `dd/mm/yy hh:nn`, dates as `d mmm yyyy`, and `% …` measures as percentages.

## 3. Measures

1. **Home > Enter data**, name the table `_Measures`, and load it.
2. Add every measure from `model/measures.dax`. In the file each one is written as `[Name] = expression`, so paste the part after `[Name] =` into a new measure with that name.
3. Display folders: Base, Overdue, Weekly flow, Improvement, Data health, Formatting.
4. Delete the dummy column. `_Measures` then moves to the top of the field list.

## 4. Report

Design rules, palette and layout are in `docs/DESIGN.md`. Target look: `mockup/01-weekly-review.png` and `mockup/03-trends-and-health.png`.

### 4a. Theme, canvas, shared chrome
1. **View > Themes > Browse for themes** and pick `theme/mars-er-theme.json`. Canvas: 16:9, 1280×720.
2. Header (build once, then copy to every page):
   - Rectangle, 1280×60, fill `#0000A0`, no border (already in the background images, so only needed if you skip them).
   - Text box "MARS", Segoe UI Bold 18, white.
   - Text box "Event Report weekly review", Semibold 14, white.
   - **Page navigator** (Insert > Buttons > Navigator > Page navigator). Default: transparent fill, text `#C9C9F0`. Selected: fill `#00D7B9`, text `#0000A0` bold, fully rounded.
   - Card bound to `[Subtitle As Of]`, transparent, text `#C9C9F0`, right-aligned.
3. Filter row at Y 72: three **dropdown** slicers, `DimAsset[Department]`, `DimAsset[Area]`, `Tickets[Priority]`, each 160×36 (exact positions in `backgrounds/LAYOUT.md`). Sync them on all pages (**View > Sync slicers**). No other slicers anywhere.
4. Layout: 16px page margin, 12px gutters. Every visual keeps the theme's white card with 8px radius.

### 4b. Install Deneb
**Visualizations > … > Get more visuals** > search **Deneb** (by Daniel Marsh-Patrick) > Add. If AppSource is blocked, download the `.pbiviz` from deneb-viz.github.io and use **Import a visual from a file**.

### 4c. Add each Deneb chart (same five steps every time)
1. Add a Deneb visual and size it to fill its card.
2. Drag in the fields listed in the table below. **The field names must match exactly**, because the specs refer to them by display name. If Power BI shows `Sum of …` or `First …`, rename the field in the visual (double-click it in the well), or set it to **Don't summarize**.
3. **… > Edit**. Choose **Vega-Lite** and an **empty** template, then **Create**.
4. Delete everything in the **Specification** tab, paste the whole file from `deneb/` (config is already inside), and click **Apply** (Ctrl+Enter).
5. Turn on **Settings > Cross-filtering / Cross-highlighting** if you want click-to-filter. Tooltips already work through `"tooltip": true`.

| Spec file (paste from `deneb/`) | Page | Fields to drag in (exact names) | Card title / subtitle |
|---|---|---|---|
| `01-weekly-priority.json` | 1 | `DimDate[Week Start]`, `Tickets[Priority]`, `Tickets[Priority Sort]`, `[Event Reports]` | ERs raised per week / by priority |
| `02-area-overdue.json` | 1 | `DimAsset[Area]`, `[Event Reports]`, `[Overdue ERs]` | Where the overdue work sits / top 8 areas |
| `03-themes.json` | 1, 3 | `Tickets[Theme]`, `[Issues]` | Recurring themes / 2+ issues with the same root cause |
| `04-ageing.json` | 1 | `Tickets[Age Band]`, `[Issues]` | How old is the open work? |
| `05-raised-vs-due.json` | 3 | `DimDate[Week Start]`, `[Event Reports]`, `[ERs Due]`, `[As Of Date]` | Are we keeping up? |
| `06-theme-heatmap.json` | 3 | `Tickets[Theme]`, `DimAsset[Department]`, `[Issues]` | Where each theme lands |
| `07-created-by.json` | 4 | `Tickets[Created By]`, `Tickets[Raised On Shared Account]`, `[Tickets]` | Who raises tickets |

Card titles: use the visual's own **Title** (Segoe UI Semibold 12, `#1A1A40`) and **Subtitle** (10, `#5A5A7A`). The specs leave axis titles off on purpose, so the card title says what is plotted.

> Tips: if a chart renders blank, open the **Data** tab in the Deneb editor and compare its column names to the table above. Date columns arrive as dates, so keep `DimDate[Week Start]` as a Date type, not a date hierarchy (right-click the field > *Week Start*, not *Date Hierarchy*).

### Page 1: Weekly review
Page filter: `Tickets[Ticket Type]` = Event Report. On the **ageing** visual, set the Ticket Type filter to Event Report + Abnormality, so it overrides the page filter for that visual only.

| Visual | Build |
|---|---|
| **Hero tile**: Overdue ERs | New **Card** visual. Value `[Overdue ERs]`, 44pt, colour `#0000A0`. Label "Overdue ERs". Reference label `[KPI Overdue Subtitle]` |
| 5 stat tiles | New Card visual with 5 values: `[Event Reports]` ("Open ERs"), `[Overdue - No Update]`, `[Due Next 7 Days]`, `[High Priority Open]`, `[New ERs This Week]` (reference label `[KPI New Subtitle]`). Values 24pt `#1A1A40`, labels 10pt `#5A5A7A`. No accent bars or coloured numbers: the hero is the only loud number |
| 3 Deneb charts | specs 01, 02, 03 (see 4c), one row, equal widths |
| Table: Top overdue actions | Ticket, Area, Priority, Days Overdue, Status Updated By, `[Update Label]` (rename it "Update"), Summary. Filter Status = Overdue, Top N 8 by Days Overdue. **Days Overdue**: background colour from field value `[Days Overdue Colour]`. **Update**: font colour from field value `[Update Colour]`, which turns "! None" red. Header and gridlines come from the theme. Tooltip: tooltip page (below) |
| Deneb: ageing | spec 04 |

### Page 2: Action list (used live in the meeting)
- Title from `[Action List Title]`.
- Three bookmark toggle buttons in the filter row: **Overdue** / **Due next 7 days** (`Due Next 7 Days` = True) / **Safety flagged** (`People Safety Flag` = True). Selected style: fill `#0000A0`, white text.
- One full-width table: Ticket, Type, Area, Equipment, Priority, Due Date, Days Overdue, Days Since Update, Status Updated By, Summary, Ticket Comments. Word wrap on Summary and Comments.
- Status column: use `[Status Label]` (● Overdue / ✓ Work started / Open) with font colour from field value `[Status Colour]`. The icon and the word always appear together.

### Page 3: Trends & themes
- 2×2 grid. Top row: Deneb **05** (raised vs due), Deneb **06** (heatmap). Bottom row: Deneb **03** (themes) and a text box naming the top 3 themes with an owner for each (see INTERVIEW_NOTES).

### Page 4: Data health
- Deneb **07** (who raises tickets).
- New Card visual with 4 values: `[% Raised On Shared Account]`, `[ERs Priority Not Set]`, `[Abnormalities Without Due Date]`, `[Inspections Logged]`.
- Text box: "No tickets are Closed in this extract, so cycle time can't be measured yet. Close tickets with a closing comment."

### Page 5: Ticket detail (drill-through, hidden) + tooltip page
- Drill-through field `Tickets[Ticket]`. Multi-row card: ID, Status, Priority, Area, Equipment, Created, Due, Days Overdue, Reported By, Status Updated By. Two large text cards for Summary and Ticket Comments. Back button in the header.
- **Tooltip page** (320×240, Page information > Allow use as tooltip): Ticket, Summary, Ticket Comments. Assign it to the tables on Pages 1 and 2.

### Finishing touches
- **Alt text** on every visual: one sentence on what it shows.
- Format > Edit interactions: the cards don't filter the charts.
- Turn the visual header off on cards and the header shapes.
- Mobile layout for Page 2 only, since supervisors are on the floor.

## 5. Check
Run `python scripts/expected_values.py` (output is saved in `docs/expected-values.txt`). With no slicers set, the cards should read:

| Card | Value |
|---|---|
| Event Reports | 46 |
| Overdue ERs | 17 (37%) |
| Avg days overdue | 10.9 |
| Overdue – no update | 5 |
| Due next 7 days | 17 |
| High priority | 7 |
| New ERs this week / last week | 6 / 14 |
| Priority not set | 8 |
| Abnormalities without due date | 25 of 27 |
| Raised on shared account | 77 of 153 (50%) |

## Publishing
Save as `MARS_ER_Weekly_Review.pbix`. If you have a Power BI Service licence: **Publish > My workspace**, then share the link. Otherwise email the .pbix. In both cases, keep the file on your laptop for Thursday.
