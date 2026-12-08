# Design system: Mars ER Review

The aim is a simple, calm dashboard for a 30-minute weekly review. Mars blue is the frame, the data uses one family of blues, and red appears only where something is overdue.

## Where the colours come from
All colours are sampled from the *Mars Marketing Code (Oct 2025)* PDF:

| Brand colour | Hex | Role in the dashboard |
|---|---|---|
| Mars Blue | `#0000A0` | Header band, hero number, single-series bars, darkest ramp step |
| Mars Teal | `#00D7B9` | Accent only: the active page pill. Never a data mark (1.8:1 on white is too faint) |
| Mars Red | `#FF3C14` | **Critical status only**: overdue, "no update" flag |
| Mars Orange | `#FF8200` | **Warning status only**: due in the next 7 days, always with a ▲ icon |
| Pink, purple, lime, yellow, sky | | Not used. Keeping them out is what keeps the dashboard clean |

## Validated palette
Each colour has one job. Checked with the dataviz skill's `validate_palette.js` (OKLab ΔE, protan/deutan simulation, WCAG contrast on white):

| Job | Colours | Result |
|---|---|---|
| **Ordinal ramp** (priority Low→High, age bands): darker means more urgent or older | `#A3A3E0` `#6262C8` `#2E2EB0` `#0000A0` | ✅ monotone lightness, single hue (20° spread), light end 2.37:1 |
| **Overdue vs not yet due** (area chart) | `#FF3C14` / `#6262C8` | ✅ all checks pass: CVD ΔE 26, contrast ≥ 3:1 |
| **Raised vs falling due** (line chart) | `#4646D2` / `#E06C00` (Mars orange, one step darker) | ✅ all checks pass: CVD ΔE 32, contrast ≥ 3:1 |
| **Sequential** (theme heatmap) | `#DCDCF3` → `#0000A0` | single hue, light to dark |
| **Emphasis** (shared logins) | `#0000A0` vs neutral `#C9C9D6` | the neutral is de-emphasis and every bar is value-labelled |
| **No data / Not set** | `#D4D4DE` | neutral grey, named in the legend |
| **Status**: critical / warning / good | `#FF3C14` / `#FF8200` / `#00A88F` | always icon + word (● Overdue, ▲ Due soon, ✓), never colour alone |

What the validator ruled out, and why:
- Raw Mars Blue `#0000A0` is too dark (OKLCH L 0.32) to sit next to other series, so it only ever appears alone or as the darkest ramp step. `#6262C8`/`#4646D2` are the in-band blues.
- Mars Red next to Mars Orange fails the normal-vision floor (ΔE 12 < 15), so they never touch in a chart.
- Mars Teal and Mars Orange are under 3:1 on white, so they are not used as fills that carry values without labels.

## Ink & surfaces
| Token | Hex |
|---|---|
| Text primary | `#1A1A40` |
| Text secondary | `#5A5A7A` |
| Hairline / grid | `#E4E4F0` |
| Page background | `#F4F4FA` |
| Card surface | `#FFFFFF` (8px radius, 1px hairline border, no shadow) |

Text is never drawn in a series colour. Values and labels use the ink colours, and the coloured mark beside them identifies the series.

## Chart rules (all built into the Deneb specs)
- Bars are at most 24px thick, with a 4px rounded end and a square base. Stacked segments are separated by a 2px white gap, never an outline.
- Gridlines are solid 1px hairlines. No tick marks and no axis titles, because the card title says what is plotted.
- Labels are selective: a total on each column cap or bar end, never a number on every segment.
- Legend sits at the top for 2 or more series. A single-series chart has no legend.
- One y-axis per chart. "Raised vs due" shares a scale and is not a dual axis.
- Every chart has a tooltip (`"tooltip": true`, so Power BI tooltips work). Power BI's **Show as table** gives the table view.
- Exactly one hero number per page (Overdue ERs, 52px type). Every other tile is 30px.

## Layout (1280 × 720)
```
┌ header 60px: MARS · title · page pills · "Data as at" ────────────────┐
│ filter row: Department ▾  Area ▾  Priority ▾  (synced on every page)  │
│ [ HERO 17 overdue ] [Open] [No update] [Due 7d] [High] [New this wk]   │
│ [ ERs per week   ] [ Where overdue sits ] [ Recurring themes ]         │
│ [ Top overdue actions (table, 800px)    ] [ Age of open work ]         │
└───────────────────────────────────────────────────────────────────────┘
```
16px page margin, 12px gutters, every visual in a white card. One filter row sits above everything it filters, and charts never have their own filters.
