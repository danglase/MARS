# MARS: Events Report (Power BI)

A Power BI dashboard for shift managers' weekly ER review. It shows what's overdue, what's due next, and which problems keep coming back.

![Overview page mock-up](Images/Mockups/01-overview.png)

## What's here
```
MARS/
├── Data/          tickets-dataset.csv, expected-values.txt, Deneb-Samples/
├── Images/        Backgrounds/ (page PNGs), Brand/ (Mars logo), Mockups/ (target look)
├── Scripts/
│   ├── Deneb/     Paste-ready Vega-Lite specs, one per chart (config included)
│   ├── DAX/       measures.dax
│   ├── PowerQuery/ 00_Parameters.m … 03_Dimensions.m
│   ├── Theme/     mars-er-theme.json
│   └── Tools/     Helper scripts (validation, sample data, renders, backgrounds)
└── Docs/          BUILD_GUIDE, DESIGN, INTERVIEW_NOTES, LAYOUT
```

| Path | What |
|---|---|
| `Data/tickets-dataset.csv` | Source extract (153 tickets, as at 14 Feb 2024) |
| `Data/expected-values.txt` | Numbers every visual should show (for checking the .pbix) |
| `Scripts/PowerQuery/*.m` | Parameters, theme rules, fact, dimensions. Paste into Advanced Editor |
| `Scripts/DAX/measures.dax` | All DAX measures as one DAX query view script, one measure table per page |
| `Scripts/Deneb/*.json` | Deneb specs. Edit these directly, then `npm run deneb` to re-render the mock-up charts |
| `Scripts/Theme/mars-er-theme.json` | Power BI report theme in the validated Mars palette |
| `Images/Backgrounds/` | Page background PNGs (1280×720 at 2×) |
| `Images/Brand/mars-logo-white.png` | Mars wordmark cut from the marketing PDF (white, transparent) |
| `Images/Mockups/` | `dashboard-mockup.html` and PNGs; charts are the real Deneb specs rendered |
| `Docs/BUILD_GUIDE.md` | Step-by-step build in Power BI Desktop (~2.5 h) |
| `Docs/LAYOUT.md` | Exact X/Y/W/H for every visual |

## Rebuild
```bash
pip install pandas
```
```bash
python Scripts/Tools/expected_values.py > Data/expected-values.txt
```
```bash
python Scripts/Tools/export_deneb_samples.py
```
```bash
npm install && npm run deneb
```
```bash
NODE_PATH=$(npm root -g) npm run backgrounds
```
