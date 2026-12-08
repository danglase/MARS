# MARS: Event Report weekly review (Power BI)

A Power BI dashboard for shift managers' weekly ER review. It shows what's overdue, what's due next, and which problems keep coming back.

![Weekly review mock-up](mockup/01-weekly-review.png)

## What's here
| Path | What |
|---|---|
| `data/tickets-dataset.csv` | Source extract (153 tickets, as at 14 Feb 2024) |
| `powerquery/*.m` | Power Query (M): parameters, theme rules, fact, dimensions. Paste into Advanced Editor |
| `model/measures.dax` | All DAX measures, grouped by display folder |
| `deneb/*.json` | **Paste-ready Deneb (Vega-Lite) specs**, one per chart, with the config included |
| `deneb/src/` | Spec sources + shared `_config.json` (edit these, then run `npm run deneb`) |
| `theme/mars-er-theme.json` | Power BI report theme in the validated Mars palette |
| `docs/BUILD_GUIDE.md` | Step-by-step build in Power BI Desktop (~2.5 h) |
| `docs/DESIGN.md` | Palette, validation results, chart rules, layout |
| `docs/INTERVIEW_NOTES.md` | Talk-track: cleaning, modelling, design, insights |
| `docs/expected-values.txt` | Numbers every visual should show (for checking the .pbix) |
| `mockup/` | Target look: HTML mock-up and PNGs; charts are the real Deneb specs rendered |
| `scripts/` | `expected_values.py` (validation), `export_deneb_samples.py`, `render_deneb.mjs` |

## Rebuild the specs / mock-up
```bash
pip install pandas
```
```bash
python scripts/expected_values.py > docs/expected-values.txt
```
```bash
python scripts/export_deneb_samples.py
```
```bash
npm install && npm run deneb
```
