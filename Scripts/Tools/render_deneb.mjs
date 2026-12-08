// Render every Deneb spec against sample data, as a check and for the mock-up.
//
//   npm install && npm run deneb
//
// Scripts/Deneb/<name>.json      the spec you paste into Deneb (edit these directly)
// Data/Deneb-Samples/<name>.json the rows Power BI will send that visual
//   -> Images/Mockups/charts/<name>.svg
//   (proof the spec compiles and renders before it goes into Power BI)
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import * as vega from "vega";
import * as vl from "vega-lite";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");
const specDir = path.join(root, "Scripts", "Deneb");
const sampleDir = path.join(root, "Data", "Deneb-Samples");
const chartDir = path.join(root, "Images", "Mockups", "charts");
// Size of each chart in the mock-up (= the Deneb visual's size on the canvas)
const SIZES = {
  "01-raised-by-day": [384, 172], "02-area-overdue": [384, 186], "03-themes": [384, 186],
  "04-ageing": [412, 142], "05-raised-vs-due": [580, 230], "06-theme-heatmap": [580, 230],
  "07-created-by": [580, 200],
};
fs.mkdirSync(chartDir, { recursive: true });

for (const file of fs.readdirSync(specDir).filter((f) => f.endsWith(".json")).sort()) {
  const name = file.replace(/\.json$/, "");
  const spec = JSON.parse(fs.readFileSync(path.join(specDir, file), "utf8"));

  const dataFile = path.join(sampleDir, name.replace(/^\d+-/, "") + ".json");
  const rows = JSON.parse(fs.readFileSync(dataFile, "utf8")).map((r) => {
    for (const k of Object.keys(r)) if (/Date|Week Start|^Date$/.test(k) && r[k]) r[k] = new Date(r[k]);
    return r;
  });
  const [w, h] = SIZES[name] ?? [400, 220];
  const renderSpec = { ...spec, width: w, height: h, autosize: { type: "fit", contains: "padding" } };
  const { spec: vgSpec } = vl.compile(renderSpec);
  const view = new vega.View(vega.parse(vgSpec), { renderer: "none" });
  view.data("dataset", rows);
  await view.runAsync();
  const svg = await view.toSVG();
  fs.writeFileSync(path.join(chartDir, `${name}.svg`), svg);
  console.log(`ok  ${name}  (${rows.length} rows)`);
}
