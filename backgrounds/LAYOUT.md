# Background layout (canvas 1280 × 720)

Type these into each visual's **Format > General > Properties** (X, Y, Width, Height).
Visuals sit *inside* the white cards, so inset them **8px** on every side
(X+8, Y+8, W−16, H−16). The theme already makes visual backgrounds transparent,
so the card shapes come from the image.

Shared on every page (except where noted):

| Element | X | Y | W | H |
|---|---|---|---|---|
| Header band (in background) | 0 | 0 | 1280 | 52 |
| Text box: "Event Report weekly review" (Segoe UI Semibold 14, white) | 104 | 12 | 300 | 28 |
| Page navigator | 420 | 10 | 500 | 32 |
| Card: `[Subtitle As Of]` (right-aligned, #C9C9F0) | 1080 | 12 | 184 | 28 |
| Slicer: Department | 16 | 64 | 160 | 34 |
| Slicer: Area | 186 | 64 | 160 | 34 |
| Slicer: Priority | 356 | 64 | 160 | 34 |

## Weekly review: `01-weekly-review.png`

| Card | X | Y | W | H |
|---|---|---|---|---|
| Hero tile: Overdue ERs | 16 | 110 | 253 | 88 |
| Tile: Open ERs | 281 | 110 | 187 | 88 |
| Tile: Overdue, no update | 480 | 110 | 187 | 88 |
| Tile: Due in next 7 days | 679 | 110 | 187 | 88 |
| Tile: High priority | 878 | 110 | 187 | 88 |
| Tile: New this week | 1077 | 110 | 187 | 88 |
| Deneb 01: ERs raised per week | 16 | 210 | 408 | 240 |
| Deneb 02: Where the overdue work sits | 436 | 210 | 408 | 240 |
| Deneb 03: Recurring themes | 856 | 210 | 408 | 240 |
| Table: Top overdue actions | 16 | 462 | 800 | 242 |
| Deneb 04: How old is the open work? | 828 | 462 | 436 | 242 |

## Action list: `02-action-list.png`

| Card | X | Y | W | H |
|---|---|---|---|---|
| Table: Action list (full width) | 16 | 110 | 1248 | 594 |

## Trends & themes: `03-trends-themes.png`

| Card | X | Y | W | H |
|---|---|---|---|---|
| Deneb 05: Are we keeping up? | 16 | 110 | 618 | 290 |
| Deneb 06: Where each theme lands | 646 | 110 | 618 | 290 |
| Deneb 03: Recurring themes | 16 | 412 | 618 | 292 |
| Text box: Top themes & owners | 646 | 412 | 618 | 292 |

## Data health: `04-data-health.png`

| Card | X | Y | W | H |
|---|---|---|---|---|
| Deneb 07: Who raises tickets | 16 | 110 | 618 | 594 |
| Tile: Shared-login tickets | 646 | 110 | 303 | 140 |
| Tile: ERs with no priority | 961 | 110 | 303 | 140 |
| Tile: Abnormalities, no due date | 646 | 262 | 303 | 140 |
| Tile: Closed tickets in extract | 961 | 262 | 303 | 140 |
| Text box: What to fix in the process | 646 | 414 | 618 | 290 |

## Ticket detail (drill-through): `05-ticket-detail.png`

| Card | X | Y | W | H |
|---|---|---|---|---|
| Multi-row card: Ticket facts | 16 | 110 | 400 | 594 |
| Card: Summary | 428 | 110 | 836 | 290 |
| Card: Ticket comments | 428 | 412 | 836 | 292 |

## Tooltip page: `06-tooltip.png` (page size 320 × 240)

White card with a thin Mars-blue top edge. Place Ticket (bold), Summary and Ticket Comments text cards inside at X 12, W 296.
