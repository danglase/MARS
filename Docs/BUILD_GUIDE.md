# Build guide: ER Weekly Review dashboard (Power BI Desktop)

Target time is about 2.5 hours. Every query, measure and colour is already in this repo, so most of the work is pasting and laying out visuals.

| Step | What | Time |
|---|---|---|
| 1 | Power Query (parameters, fact, dimensions) | 30 min |
| 2 | Model: relationships, sort-by, hide columns | 15 min |
| 3 | Measures | 20 min |
| 4 | Theme, Deneb charts, 3 report pages + drill-through | 75 min |
| 5 | Check against `Data/expected-values.txt` | 10 min |

---

## 1. Power Query

1. Copy `Data/tickets-dataset.csv` somewhere local, for example `C:\MARS\Data\`.
2. **Home > Transform data**. For each query below, use **New Source > Blank Query > Advanced Editor**, paste the code, then rename the query to the name shown in the file header.

| Query | File | Load? |
|---|---|---|
| `pSourceFile` (parameter) | `Scripts/PowerQuery/00_Parameters.m` (first block) | n/a |
| `pAsOfDate` (parameter) | `Scripts/PowerQuery/00_Parameters.m` (second block) | n/a |
| `ThemeRules` | `Scripts/PowerQuery/01_ThemeRules.m` | **Untick "Enable load"** |
| `Tickets` | `Scripts/PowerQuery/02_Tickets.m` | Yes |
| `DimAsset` | `Scripts/PowerQuery/03_Dimensions.m` (block 1) | Yes |
| `DimDate` | `Scripts/PowerQuery/03_Dimensions.m` (block 2) | Yes |
| `ReportInfo` | `Scripts/PowerQuery/03_Dimensions.m` (block 3) | Yes |
| `KPIFilter` | `Scripts/PowerQuery/04_KPIFilter.m` | Yes (hide in report view) |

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
| `KPIFilter[Row Key]` | `Tickets[Row Key]` | ✅ cross filter direction **Both** (so a KPI selection reaches Tickets) |

`ReportInfo` stays disconnected.

Housekeeping:
- `DimDate`: **Mark as date table** on `[Date]`. Set Month to sort by `Month Sort` and Weekday to sort by `Weekday No`.
- `Tickets`: Status sorts by `Status Sort`, Priority by `Priority Sort`, Age Band by `Age Band Sort`.
- Hide the sort columns, `Row Key`, `Ticket No`, `Asset` in the fact table, and Area/Equipment in the fact table. Slicers should use the `DimAsset` columns.
- Formats: `Created` as `dd/mm/yy hh:nn`, dates as `d mmm yyyy`, and `% …` measures as percentages.

## 3. Measures

1. Make one measure table per page: **Home > Enter data**, name it `_Overview`, and load it. Repeat for `_Action` and `_Trends`.
2. **View > DAX query view > New query**. Paste all of `Scripts/DAX/measures.dax`.
3. Click **Run** (Ctrl+F5). The result row at the bottom should read 46, 17, 5, 17, 7, 6, 14, 10.
4. Click **Update model: Add 39 new measures** (the grey link above `DEFINE`). Every measure is created in its page table in one go. Shared measures (`[Tickets]`, `[Event Reports]`, `[Issues]`, `[As Of Date]`) are in `_Overview`.
5. Delete each table's dummy column. The four tables then move to the top of the field list.
6. Formats can't be set from a query: in Model view set `% ERs Overdue` and `% Raised On Shared Account` to Percentage. Optionally give `_Overview` display folders (Base, Tiles, Formatting; marked in the script).

To change a measure later, edit it in the script and click **Update model: Overwrite measure** above it.

## 4. Report

Design rules, palette and layout are in `Docs/DESIGN.md`. Target look: `Images/Mockups/01-overview.png` and `Images/Mockups/03-trends-and-health.png`.

### 4a. Theme, canvas, shared chrome
1. **View > Themes > Browse for themes** and pick `Scripts/Theme/mars-er-theme.json`. Canvas: 16:9, 1280×720.
2. Header (the blue band and the Mars logo are already in the background images; positions are in `Docs/LAYOUT.md`):
   - Mars logo: in the background. If you need it as a separate visual, use `Images/Brand/mars-logo-white.png` (Insert > Image, 70×20 at X 24, Y 20).
   - Text box "Events Report", Segoe UI Semibold 14, white, at X 108.
   - Rename the first page **Overview** (double-click the page tab).
   - **Page navigator** (Insert > Buttons > Navigator > Page navigator). Default: transparent fill, text `#C9C9F0`. Selected: fill `#00D7B9`, text `#0000A0` bold, fully rounded.
   - Card bound to `[Subtitle As Of]`, transparent, text `#C9C9F0`, right-aligned.
3. Filter row at Y 72: four **dropdown** slicers, each 160×36 (positions in `Docs/LAYOUT.md`). Sync them on all pages (**View > Sync slicers**). No other slicers anywhere.
   - **Week**: `DimDate[Week]` (shows "Wk 15 Jan"). In Data view, set `DimDate[Week]` to **Sort by column > Week Start** so the weeks list in date order. Single-select on, with "All" allowed.
   - **Department**: `DimAsset[Department]`.
   - **Area**: `DimAsset[Area]`.
   - **Priority**: `Tickets[Priority]`.
   - The Week slicer filters on the date an ER was **created**. Picking a week therefore narrows every visual to ERs raised that week, which is what you want for "what came in last week?". The **New this week** tile compares weeks itself, so turn the Week slicer's interaction with that tile off (select the slicer > **Format > Edit interactions** > click ⃠ on the tile).
4. Layout: 16px page margin, 12px gutters. Every visual keeps the theme's white card with 8px radius.

### 4b. Install Deneb
**Visualizations > … > Get more visuals** > search **Deneb** (by Daniel Marsh-Patrick) > Add. If AppSource is blocked, download the `.pbiviz` from deneb-viz.github.io and use **Import a visual from a file**.

### 4c. Add each Deneb chart (same five steps every time)
1. Add a Deneb visual and size it to fill its card.
2. Drag in the fields listed in the table below. **The field names must match exactly**, because the specs refer to them by display name. If Power BI shows `Sum of …` or `First …`, rename the field in the visual (double-click it in the well), or set it to **Don't summarize**.
3. **… > Edit**. Choose **Vega-Lite** and an **empty** template, then **Create**.
4. Delete everything in the **Specification** tab, paste the whole file from `Scripts/Deneb/` (config is already inside), and click **Apply** (Ctrl+Enter).
5. In the Deneb editor's **Settings** tab, turn on **Cross-filtering** (and **Cross-highlighting** if you want other visuals to highlight it). Every spec is already set up for it:
   - **Hover:** the mark under the pointer gets an ink outline.
   - **Click:** the clicked mark filters the rest of the page, and every other mark in the chart fades to 30%. Ctrl+click adds more. Click empty space to clear.
   - **Tooltips:** turn on **Tooltips** in the same Settings tab. Each spec names its tooltip fields, so only the useful ones show (no internal fields such as Rank).

| Spec file (paste from `Scripts/Deneb/`) | Page | Fields to drag in (exact names) | Card title / subtitle |
|---|---|---|---|
| `01-raised-by-day.json` | 1 | `DimDate[Date]`, `Tickets[Priority]`, `Tickets[Priority Sort]`, `[Event Reports]` | ERs raised by day / by priority |
| `02-area-overdue.json` | 1 | `DimAsset[Area]`, `[Event Reports]`, `[Overdue ERs]` | Where the overdue work sits / top 8 areas |
| `03-themes.json` | 1 | `Tickets[Theme]`, `[Issues]` | Recurring themes / 2+ issues with the same root cause |
| `04-ageing.json` | optional (removed from Overview) | `Tickets[Age Band]`, `[Issues]` | How old is the open work? |
| `05-raised-vs-due.json` | 3 | `DimDate[Week Start]`, `[Event Reports]`, `[ERs Due]`, `[As Of Date]` | Are we keeping up? |
| `06-theme-heatmap.json` | 3 | `Tickets[Theme]`, `DimAsset[Department]`, `[Issues]` | Where each theme lands |
| `07-created-by.json` | 3 | `Tickets[Created By]`, `Tickets[Raised On Shared Account]`, `[Tickets]` | Who raises tickets |

Card titles: use the visual's own **Title** (Segoe UI Semibold 12, `#1A1A40`) and **Subtitle** (10, `#5A5A7A`). The specs leave axis titles off on purpose, so the card title says what is plotted.

> Tips: if a chart renders blank, open the **Data** tab in the Deneb editor and compare its column names to the table above. Date columns arrive as dates, so drag in `DimDate[Date]` / `DimDate[Week Start]` as plain dates, not a date hierarchy (click the arrow on the field in the well and pick the field name, not *Date Hierarchy*).

### Page 1: Overview
Page filter: `Tickets[Ticket Type]` = Event Report.

| Visual | Build |
|---|---|
| **Hero tile**: Overdue ERs | New **Card** visual. Value `[Overdue ERs]`, 44pt, colour `#0000A0`. Label "Overdue ERs". Reference label `[KPI Overdue Subtitle]` |
| 5 stat tiles | New Card visual with 5 values: `[Event Reports]` ("Open ERs"), `[Overdue - No Update]`, `[Due Next 7 Days]`, `[High Priority Open]`, `[New ERs This Week]` (reference label `[KPI New Subtitle]`). Values 24pt `#1A1A40`, labels 10pt `#5A5A7A`. No accent bars or coloured numbers: the hero is the only loud number |
| 3 Deneb charts | specs 01, 02, 03 (see 4c), one row, equal widths |
| Table: Top overdue actions (full width, 1248 wide) | `Tickets[Ticket]`, `DimAsset[Area]`, `DimAsset[Equipment]`, Priority, Due Date, Days Overdue (rename "Days late"), Status Updated By (rename "Last update by"), Summary. Visual filter: Days Overdue **is greater than 0**. Sort by Days Overdue descending; the table scrolls past the first 7 rows. Row padding 3px. **Days Overdue**: background colour from field value `[Days Overdue Colour]`. Header and gridlines come from the theme. Tooltip: tooltip page (below) |

### Clickable KPI cards (Overview)
Clicking a card filters the whole page to that card's tickets. Click again (or Clear) to show everything.

1. **Hidden slicer.** Add a slicer on `KPIFilter[KPI]`, single select, and park it anywhere. Hide it later in the Selection pane.
2. **Edit interactions.** Select the slicer, then **Format > Edit interactions**. Set the six KPI cards to **None** so they keep their full numbers. Leave every other visual on **Filter**.
3. **Bookmarks.** Open **View > Bookmarks** and **View > Selection**. For each KPI:
   - Pick it in the slicer, select only the slicer in the Selection pane, and click **Add** in Bookmarks.
   - Name the bookmark after the KPI. In its **…** menu keep **Data** ticked, untick **Display** and **Current page**, and tick **Selected visuals**.
   - Make one more bookmark called **Clear** with nothing selected in the slicer.
   - You end up with six: Overdue, Overdue no update, Due in 7 days, High priority, New this week, Clear. (The KPI values cover ERs and abnormalities; the Overview page filter keeps them to ERs.)
4. **Buttons.** Insert > Buttons > **Blank** for each card. Size it exactly over the card and set **Fill** to off (fully transparent). Under **Action**, set Type to Bookmark and pick that card's bookmark. On hover, set Fill to `#0000A0` at 94% transparency, which gives a faint tint.
5. **Label.** Add a small text card bound to `[KPI Filter Label]` ("Showing: Overdue") at the right of the filter row, plus a "Clear" button using the Clear bookmark. In Edit interactions, leave the slicer → label interaction on **Filter**.
6. In the Selection pane, order the layers so the buttons sit above the cards, and hide the slicer.

The grid's visual filter (Days Overdue > 0) still applies. With "Due in 7 days" picked, the grid is empty because none of those tickets are overdue yet. If you'd rather it follow the KPI, remove that filter and rely on the buttons.

### Page 2: Action list (used live in the meeting)
Mock-up: `Images/Mockups/02-action-list.png`. Background `02-action-list.png`: one full-width card.

- **Button slicer** on `KPIFilter[KPI]` at the right of the filter row (X 784, Y 72, 480 × 36). Insert > Slicer, then switch the visual to **Button slicer**. Turn on **Show "Select all" option** and rename it "All actions". Single select. Add a visual filter that excludes "New this week". Selected style: fill `#0000A0`, white bold text. Unselected: white, ink text, 4px radius.
- **Table** (inside the card, 8px inset). Title from `[Action List Title]` (Format > Title > fx). Subtitle: "most days late first, then by due date · hover for full text · right-click → Ticket detail".

| Column | Field | Notes |
|---|---|---|
| Ticket | `Tickets[Ticket]` | Bold |
| Status | `[Status Label]` | Font colour fx → field value `[Status Colour]` (● Overdue red, ✓ Work started green) |
| Priority | `Tickets[Priority]` | |
| Area | `DimAsset[Area]` | |
| Equipment | `DimAsset[Equipment]` | |
| Due | `Tickets[Due Date]` | Format `d mmm` |
| Late | `Tickets[Days Overdue]` (Don't summarize) | Background fx → `[Days Overdue Colour]` |
| Updated by | `Tickets[Status Updated By]` | |
| Idle | `Tickets[Days Since Update]` (Don't summarize) | Background fx → `[Days Idle Colour]` (amber past 7 days) |
| Summary | `Tickets[Summary]` | Word wrap **off**, so rows stay one line and the tooltip page shows the full text |
| Latest comment | `Tickets[Ticket Comments]` | Word wrap off |

- Visual filter: `[Is Action]` **is 1**. This keeps issues that are overdue **or** due in the next 7 days (35 at the 14 Feb extract: 18 overdue, 17 due by 21 Feb).
- Sort: Late descending. Then Shift+click Due to sort ascending as the second key.
- Column widths (px): 80, 110, 64, 130, 132, 56, 46, 88, 46, 250, then the rest. Row padding 4px.
- Tooltip: the tooltip page. Drill-through: Ticket detail.

### Page 3: Trends & themes (with data health)
Mock-up: `Images/Mockups/03-trends-and-health.png`.
- 2×2 grid. Top row: Deneb **05** (raised vs due), Deneb **06** (heatmap). Bottom row: Deneb **07** (who raises tickets) and a **Data health** card.
- Data health card: New Card visual, 2×2 layout, with 4 values: `[% Raised On Shared Account]` ("Shared-login tickets"), `[ERs Priority Not Set]` ("ERs with no priority"), `[Abnormalities Without Due Date]` ("Abnormalities, no due date"), `[Closed Tickets]` ("Closed tickets in extract", 0, with the note "cycle time not measurable yet").

### Page 4: Ticket detail (drill-through, hidden) + tooltip page
- Drill-through field `Tickets[Ticket]`. Multi-row card: ID, Status, Priority, Area, Equipment, Created, Due, Days Overdue, Reported By, Status Updated By. Two large text cards for Summary and Ticket Comments. Back button in the header.
- **Tooltip page** (320×240, Page information > Allow use as tooltip): Ticket, Summary, Ticket Comments. Assign it to the tables on Pages 1 and 2.

### Finishing touches
- **Alt text** on every visual: one sentence on what it shows.
- Format > Edit interactions: the cards don't filter the charts.
- Turn the visual header off on cards and the header shapes.
- Mobile layout for Page 2 (Action list) only, since supervisors are on the floor.

## 5. Check
Run `python Scripts/Tools/expected_values.py` (output is saved in `Data/expected-values.txt`). With no slicers set, the cards should read:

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
