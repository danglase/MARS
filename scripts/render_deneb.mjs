// Build paste-ready Deneb specs and render each against sample data.
//
//   npm install && npm run deneb
//
// deneb/src/_config.json + deneb/src/<name>.json  ->  deneb/<name>.json
//   (one self-contained spec per visual: paste into Deneb > Specification)
// deneb/sample-data/<name>.json                    ->  mockup/charts/<name>.svg
//   (proof the spec compiles and renders with the rows Power BI will send)
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import * as vega from "vega";
import * as vl from "vega-lite";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const src = path.join(root, "deneb", "src");
const config = JSON.parse(fs.readFileSync(path.join(src, "_config.json"), "utf8"));
// Size of each chart in the mock-up (= the Deneb visual's size on the canvas)
const SIZES = {
  "01-raised-by-day": [384, 172], "02-area-overdue": [384, 186], "03-themes": [384, 186],
  "04-ageing": [412, 142], "05-raised-vs-due": [580, 230], "06-theme-heatmap": [580, 230],
  "07-created-by": [580, 200],
};
fs.mkdirSync(path.join(root, "mockup", "charts"), { recursive: true });

for (const file of fs.readdirSync(src).filter((f) => !f.startsWith("_") && f.endsWith(".json"))) {
  const name = file.replace(/\.json$/, "");
  const spec = { ...JSON.parse(fs.readFileSync(path.join(src, file), "utf8")), config };
  fs.writeFileSync(path.join(root, "deneb", file), JSON.stringify(spec, null, 2) + "\n");

  const dataFile = path.join(root, "deneb", "sample-data", name.replace(/^\d+-/, "") + ".json");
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
  fs.writeFileSync(path.join(root, "mockup", "charts", `${name}.svg`), svg);
  console.log(`ok  ${name}  (${rows.length} rows)`);
}
