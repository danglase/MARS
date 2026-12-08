// Page backgrounds for the Power BI report (canvas 1280x720).
//
//   npm run backgrounds
//
// Writes Images/Backgrounds/<page>.png (2x = 2560x1440, crisp on any
// screen), plus Docs/LAYOUT.md with the exact X/Y/W/H of
// every card so visuals can be typed into Format > General > Properties.
//
// Backgrounds hold shapes only (page colour, header band, white cards, MARS
// wordmark). All text - titles, subtitles, values - stays in Power BI so it
// uses Segoe UI and stays editable.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");
const out = path.join(root, "Images", "Backgrounds");
const layoutFile = path.join(root, "Docs", "LAYOUT.md");
fs.mkdirSync(out, { recursive: true });

const C = { page: "#F4F4FA", card: "#FFFFFF", hair: "#E4E4F0", blue: "#0000A0" };
const W = 1280, H = 720, M = 16, G = 12, HEADER = 60;
const BODY_TOP = 120;              // header 60 + 12 gap + filter row 36 + 12 gap
const BODY_BOTTOM = H - M;         // 704

// ---- layouts: [name, x, y, w, h] in Power BI canvas pixels -------------------
const col = (n, gap = G, x0 = M, width = W - 2 * M) => {
  const w = (width - gap * (n - 1)) / n;
  return Array.from({ length: n }, (_, i) => [x0 + i * (w + gap), w]);
};
const r = (v) => Math.round(v * 10) / 10;

function overview() {
  const cards = [];
  // KPI row: hero is 1.35x a stat tile
  // even pixels: hero 258 + 5 x 186 + 5 gaps of 12 = 1248
  const kpiY = BODY_TOP, kpiH = 88, unit = 186, hero = W - 2 * M - 5 * G - 5 * unit;
  let x = M;
  cards.push(["Hero tile: Overdue ERs", x, kpiY, hero, kpiH]); x += hero + G;
  for (const n of ["Open ERs", "Overdue, no update", "Due in next 7 days", "High priority", "New this week"]) {
    cards.push([`Tile: ${n}`, x, kpiY, unit, kpiH]); x += unit + G;
  }
  const r2y = kpiY + kpiH + G, r2h = 240;
  const [[x1, w3], [x2], [x3]] = col(3);
  cards.push(["Deneb 01: ERs raised by day", x1, r2y, w3, r2h]);
  cards.push(["Deneb 02: Where the overdue work sits", x2, r2y, w3, r2h]);
  cards.push(["Deneb 03: Recurring themes", x3, r2y, w3, r2h]);
  const r3y = r2y + r2h + G, r3h = BODY_BOTTOM - r3y;
  cards.push(["Table: Top overdue actions (full width)", M, r3y, W - 2 * M, r3h]);
  return cards;
}

function actionList() {
  return [["Table: Action list (full width)", M, BODY_TOP, W - 2 * M, BODY_BOTTOM - BODY_TOP]];
}

function trends() {
  const [[x1, w2], [x2]] = col(2);
  const h1 = 286, y2 = BODY_TOP + h1 + G;
  return [
    ["Deneb 05: Are we keeping up?", x1, BODY_TOP, w2, h1],
    ["Deneb 06: Where each theme lands", x2, BODY_TOP, w2, h1],
    ["Deneb 03: Recurring themes", x1, y2, w2, BODY_BOTTOM - y2],
    ["Text box: Top themes & owners", x2, y2, w2, BODY_BOTTOM - y2],
  ];
}

function dataHealth() {
  // left 616 / right 620 so the 2x2 tiles come out even (304 each)
  const x1 = M, w1 = 616, x2 = M + w1 + G, w2 = W - M - x2;
  const [[t1, tw], [t2]] = col(2, G, x2, w2);
  const th = 140, ty2 = BODY_TOP + th + G, ny = ty2 + th + G;
  return [
    ["Deneb 07: Who raises tickets", x1, BODY_TOP, w1, BODY_BOTTOM - BODY_TOP],
    ["Tile: Shared-login tickets", t1, BODY_TOP, tw, th],
    ["Tile: ERs with no priority", t2, BODY_TOP, tw, th],
    ["Tile: Abnormalities, no due date", t1, ty2, tw, th],
    ["Tile: Closed tickets in extract", t2, ty2, tw, th],
    ["Text box: What to fix in the process", x2, ny, w2, BODY_BOTTOM - ny],
  ];
}

function ticketDetail() {
  const leftW = 400, rx = M + leftW + G, rw = W - M - rx, h1 = 286, y2 = BODY_TOP + h1 + G;
  return [
    ["Multi-row card: Ticket facts", M, BODY_TOP, leftW, BODY_BOTTOM - BODY_TOP],
    ["Card: Summary", rx, BODY_TOP, rw, h1],
    ["Card: Ticket comments", rx, y2, rw, BODY_BOTTOM - y2],
  ];
}

// ---- drawing --------------------------------------------------------------
// Real Mars wordmark, cut from the Mars Marketing Code PDF (white on transparent)
const LOGO_H = 20, LOGO_X = 24, LOGO_Y = (HEADER - LOGO_H) / 2;
const logoPng = fs.readFileSync(path.join(root, "Images", "Brand", "mars-logo-white.png"));
// box rounded up to an even 70px; the image keeps its aspect ratio inside it
const LOGO_W = 2 * Math.ceil(LOGO_H * logoPng.readUInt32BE(16) / logoPng.readUInt32BE(20) / 2);
const wordmark = () =>
  `<image href="data:image/png;base64,${logoPng.toString("base64")}" x="${LOGO_X}" y="${LOGO_Y}" width="${LOGO_W}" height="${LOGO_H}"/>`;

function pageSvg(cards, { header = true, filterRow = true } = {}) {
  const rects = cards.map(([, x, y, w, h]) =>
    `<rect x="${x + 0.5}" y="${y + 0.5}" width="${w - 1}" height="${h - 1}" rx="8" fill="${C.card}" stroke="${C.hair}" stroke-width="1"/>`).join("\n  ");
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">
  <rect width="${W}" height="${H}" fill="${C.page}"/>
  ${header ? `<rect width="${W}" height="${HEADER}" fill="${C.blue}"/>\n  ${wordmark()}` : ""}
  ${rects}
</svg>`;
}

function tooltipSvg() {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="320" height="240" viewBox="0 0 320 240">
  <rect x="0.5" y="0.5" width="319" height="239" rx="8" fill="${C.card}" stroke="${C.hair}"/>
  <rect x="0" y="0" width="320" height="4" fill="${C.blue}"/>
</svg>`;
}

const PAGES = [
  ["01-overview", "Overview", overview()],
  ["02-action-list", "Action list", actionList()],
  ["03-trends-themes", "Trends & themes", trends()],
  ["04-data-health", "Data health", dataHealth()],
  ["05-ticket-detail", "Ticket detail (drill-through)", ticketDetail()],
];

const { chromium } = require("playwright");
const browser = await chromium.launch();
const shot = async (name, svg, w, h) => {
  const page = await browser.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 2 });
  await page.setContent(`<html><body style="margin:0">${svg}</body></html>`);
  await page.screenshot({ path: path.join(out, `${name}.png`), clip: { x: 0, y: 0, width: w, height: h } });
  await page.close();
};

let md = `# Background layout (canvas 1280 × 720)

Type these into each visual's **Format > General > Properties** (X, Y, Width, Height).
Visuals sit *inside* the white cards, so inset them **8px** on every side
(X+8, Y+8, W−16, H−16). The theme already makes visual backgrounds transparent,
so the card shapes come from the image.

Shared on every page (except where noted):

| Element | X | Y | W | H |
|---|---|---|---|---|
| Header band (in background, #0000A0) | 0 | 0 | 1280 | 60 |
| Mars logo (in background) | 24 | 20 | ${LOGO_W} | 20 |
| Text box: "Events Report" (Segoe UI Semibold 14, white) | 108 | 16 | 160 | 28 |
| Page navigator: Overview · Action list · Trends & themes · Data health | 300 | 14 | 500 | 32 |
| Card: \`[Subtitle As Of]\` (right-aligned, #C9C9F0) | 1080 | 16 | 184 | 28 |
| Slicer: Week | 16 | 72 | 160 | 36 |
| Slicer: Department | 186 | 72 | 160 | 36 |
| Slicer: Area | 356 | 72 | 160 | 36 |
| Slicer: Priority | 526 | 72 | 160 | 36 |
`;

for (const [name, title, cards] of PAGES) {
  await shot(name, pageSvg(cards), W, H);
  md += `\n## ${title}: \`Images/Backgrounds/${name}.png\`\n\n| Card | X | Y | W | H |\n|---|---|---|---|---|\n`;
  md += cards.map(([n, x, y, w, h]) => `| ${n} | ${r(x)} | ${r(y)} | ${r(w)} | ${r(h)} |`).join("\n") + "\n";
}
await shot("06-tooltip", tooltipSvg(), 320, 240);
md += `\n## Tooltip page: \`Images/Backgrounds/06-tooltip.png\` (page size 320 × 240)\n\nWhite card with a thin Mars-blue top edge. Place Ticket (bold), Summary and Ticket Comments text cards inside at X 12, W 296.\n`;
fs.writeFileSync(layoutFile, md);
await browser.close();
console.log("backgrounds written:", fs.readdirSync(out).join(", "), "+ Docs/LAYOUT.md");
