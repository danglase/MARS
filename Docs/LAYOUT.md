# Background layout (canvas 1280 × 720)

Type these into each visual's **Format > General > Properties** (X, Y, Width, Height).
Visuals sit *inside* the white cards, so inset them **8px** on every side
(X+8, Y+8, W−16, H−16). The theme already makes visual backgrounds transparent,
so the card shapes come from the image.

Shared on every page (except where noted):

| Element | X | Y | W | H |
|---|---|---|---|---|
| Header band (in background, #0000A0) | 0 | 0 | 1280 | 60 |
| Mars logo (in background) | 24 | 20 | 70 | 20 |
| Text box: "Events Report" (Segoe UI Semibold 14, white) | 108 | 16 | 160 | 28 |
| Page navigator: Overview · Action list · Trends & themes · Data health | 300 | 14 | 500 | 32 |
| Card: `[Subtitle As Of]` (right-aligned, #C9C9F0) | 1080 | 16 | 184 | 28 |
| Slicer: Week | 16 | 72 | 160 | 36 |
| Slicer: Department | 186 | 72 | 160 | 36 |
| Slicer: Area | 356 | 72 | 160 | 36 |
| Slicer: Priority | 526 | 72 | 160 | 36 |

## Overview: `Images/Backgrounds/01-overview.png`

| Card | X | Y | W | H |
|---|---|---|---|---|
| Hero tile: Overdue ERs | 16 | 120 | 258 | 88 |
| Tile: Open ERs | 286 | 120 | 186 | 88 |
| Tile: Overdue, no update | 484 | 120 | 186 | 88 |
| Tile: Due in next 7 days | 682 | 120 | 186 | 88 |
| Tile: High priority | 880 | 120 | 186 | 88 |
| Tile: New this week | 1078 | 120 | 186 | 88 |
| Deneb 01: ERs raised by day | 16 | 220 | 408 | 240 |
| Deneb 02: Where the overdue work sits | 436 | 220 | 408 | 240 |
| Deneb 03: Recurring themes | 856 | 220 | 408 | 240 |
| Table: Top overdue actions (full width) | 16 | 472 | 1248 | 232 |

## Action list: `Images/Backgrounds/02-action-list.png`

| Card | X | Y | W | H |
|---|---|---|---|---|
| Table: Action list (full width) | 16 | 120 | 1248 | 584 |

## Trends & themes: `Images/Backgrounds/03-trends-themes.png`

| Card | X | Y | W | H |
|---|---|---|---|---|
| Deneb 05: Are we keeping up? | 16 | 120 | 618 | 286 |
| Deneb 06: Where each theme lands | 646 | 120 | 618 | 286 |
| Deneb 03: Recurring themes | 16 | 418 | 618 | 286 |
| Text box: Top themes & owners | 646 | 418 | 618 | 286 |

## Data health: `Images/Backgrounds/04-data-health.png`

| Card | X | Y | W | H |
|---|---|---|---|---|
| Deneb 07: Who raises tickets | 16 | 120 | 616 | 584 |
| Tile: Shared-login tickets | 644 | 120 | 304 | 140 |
| Tile: ERs with no priority | 960 | 120 | 304 | 140 |
| Tile: Abnormalities, no due date | 644 | 272 | 304 | 140 |
| Tile: Closed tickets in extract | 960 | 272 | 304 | 140 |
| Text box: What to fix in the process | 644 | 424 | 620 | 280 |

## Ticket detail (drill-through): `Images/Backgrounds/05-ticket-detail.png`

| Card | X | Y | W | H |
|---|---|---|---|---|
| Multi-row card: Ticket facts | 16 | 120 | 400 | 584 |
| Card: Summary | 428 | 120 | 836 | 286 |
| Card: Ticket comments | 428 | 418 | 836 | 286 |

## Tooltip page: `Images/Backgrounds/06-tooltip.png` (page size 320 × 240)

White card with a thin Mars-blue top edge. Place Ticket (bold), Summary and Ticket Comments text cards inside at X 12, W 296.
