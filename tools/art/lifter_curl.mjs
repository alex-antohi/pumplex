// PUMPLEX curl files for the app (docs/moodboard/lifter-anim/MOVES-PLAN.md, D227).
// Run from the repo root after `node tools/art/lifter_moves.mjs --all --only=curl`:
//   node tools/art/lifter_curl.mjs [--out <dir>]      (default: assets/body/anim/curl of this checkout)
// Copies the arm frames of docs/moodboard/lifter-anim/moves/all/curl/ and writes
//   arms_0..7.png  both arms in one pose (840 x 1440, 5 x 10 cells of 168 x 144), index colours, groups 0 and 1 only
//   arms_off.png   520 x 1280, 5 x 10 cells of 104 x 128: the pixels where the rest arms were. Alpha 255 = put this index
//                  colour there (the torso or leg that was under the arm), alpha 1 = clear the pixel. The app lays it over
//                  assets/body/lifter/body.png at run time, so a new head or neck needs no rerun: only arm pixels are in it.
//   curl.json      timing and, per body (row * 5 + column), the left hand's grip point per arm frame (hx, hy; the right hand is
//                  103 - hx) and the half width of the fist. Index px of the 104 x 128 body cell.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { png, decode } from "../moodboard/png.mjs";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const outArg = process.argv.indexOf("--out"), OUT = outArg > 0 ? path.resolve(process.argv[outArg + 1]) : path.join(ROOT, "assets/body/anim/curl");
const MOVES = path.join(ROOT, "docs/moodboard/lifter-anim/moves/all");
const rd = (f) => decode(fs.readFileSync(f));
const fail = (m) => { console.error("FAIL: " + m); process.exit(1); };
const src = JSON.parse(fs.readFileSync(path.join(MOVES, "curl/curl.json"), "utf8"));
const rest = rd(path.join(ROOT, "assets/body/parts-new/rest.png")), still = rd(path.join(MOVES, "still.png"));
fs.mkdirSync(OUT, { recursive: true });

// arms_off.png: where still and rest differ (only arm pixels do)
const W = 520, H = 1280, buf = new Uint8Array(W * H * 4); let changed = 0;
for (let i = 0; i < W * H * 4; i += 4) {
  const a = rest.data[i + 3] ? [rest.data[i], rest.data[i + 1]] : null, b = still.data[i + 3] ? [still.data[i], still.data[i + 1]] : null;
  if (JSON.stringify(a) === JSON.stringify(b)) continue;
  changed++;
  if (b) { buf[i] = b[0]; buf[i + 1] = b[1]; buf[i + 2] = 0; buf[i + 3] = 255; } else { buf[i + 3] = 1; }
}
fs.writeFileSync(path.join(OUT, "arms_off.png"), png(W, H, (x, y) => { const i = (y * W + x) * 4; return [buf[i], buf[i + 1], buf[i + 2], buf[i + 3]]; }));
for (let f = 0; f < 8; f++) fs.copyFileSync(path.join(MOVES, `curl/arms_${f}.png`), path.join(OUT, `arms_${f}.png`));

const bodies = [];
for (let n = 0; n < 50; n++) {
  const name = (n < 25 ? "M" : "F") + Math.floor((n % 25) / 5) + (n % 5), b = src.bodies[name];
  // the cell order of the atlases: row * 5 + column; the names are sex + fat + muscle
  const key = Object.keys(src.bodies).find((k) => src.bodies[k].cell[1] * 5 + src.bodies[k].cell[0] === n);
  if (!key) fail("no body for cell " + n);
  const e = src.bodies[key];
  bodies.push({ hx: e.hx, hy: e.hy, hw: e.hw, left: e.left });
  void name; void b;
}
const json = {
  fps: src.fps, cell: src.cell, origin: src.origin, ticks: src.ticks,
  gear: { bar: "the app's short bar (collar 8 px, big plate, 22 px from the hand), not drawn in the fist columns hx - hw .. hx + hw", dumbbell: "two heads 6 x 10 px, each right and left of the fist, centred on the grip row" },
  gearZ: "gear is drawn OVER the arms (the fists hold the bar, which is cut out in their columns); never behind",
  stillRule: "the body cell of assets/body/lifter/body.png with arms_off.png laid over it",
  bodies,
};
fs.writeFileSync(path.join(OUT, "curl.json"), JSON.stringify(json));
const kb = fs.readdirSync(OUT).reduce((s, f) => s + fs.statSync(path.join(OUT, f)).size, 0) / 1024;
console.log(`${OUT}: arms_0..7.png, arms_off.png (${changed} arm px), curl.json, ${kb.toFixed(0)} KB`);
