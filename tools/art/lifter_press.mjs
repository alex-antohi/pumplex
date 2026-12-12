// PUMPLEX lifter press frames for the app (docs/moodboard/lifter-anim/APP-PLAN.md, step 1).
// Run from the repo root: node tools/art/lifter_press.mjs
// Writes assets/body/anim/press/:
//   still.png      the body with both arms lifted off (520 x 1280, 5 x 10 cells of 104 x 128), index colours
//   arms_0..7.png  both arms in one pose (800 x 1440, 5 x 10 cells of 160 x 144), index colours, groups 0 and 1 only
//   press.json     timing and, per body, the hands, the bar rows and the bar-behind-hair flags
// The rig is docs/moodboard/lifter-anim/press.mjs, unchanged, started from the source atlas assets/body/index/.
// The pixels of the body come from assets/body/lifter/body.png (the file the app ships); only where the rig
// lifted an arm off (empty or new ink) is the rig's own value written. Index colours: red = group, green =
// column of the palette, blue = 0 (opaque), alpha 255 (like the other lifter atlases).
// Coordinates in press.json are index px of the 104 x 128 body cell (negative = above it).
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { png, decode } from "../moodboard/png.mjs";
import { init, CW, CH } from "./lifter_looks_draw.mjs";
import { FW, FH, OX, OY, FPS, TIMING, rig, ticks } from "../../docs/moodboard/lifter-anim/press.mjs";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const OUT = path.join(ROOT, "assets/body/anim/press");
const rd = (f) => { const { w, h, data } = decode(fs.readFileSync(path.join(ROOT, f))); return { width: w, height: h, data }; };
const COLS = 5, ROWS = 10, AW = 160, AH = 144, AOX = 28, AOY = 16, MAXKB = 400;
const fail = (m) => { console.error("FAIL: " + m); process.exit(1); };

init(rd("assets/body/index/body.png"), rd("assets/body/index/beard.png"), rd("assets/body/index/palette.png"));
const shipped = rd("assets/body/lifter/body.png");
if (shipped.width !== COLS * CW || shipped.height !== ROWS * CH) fail("assets/body/lifter/body.png has an unexpected size");

const OPTS_PER_TICK = TIMING.flatMap(([, k, op = {}]) => Array(k).fill(op));
const sig = (m) => [...m].sort((a, b) => a[0] - b[0]).map(([k, c]) => k + ":" + c).join(",");
const cellsList = []; for (let r = 0; r < ROWS; r++) for (let c = 0; c < COLS; c++) cellsList.push([c, r]);

const stillPx = new Uint8Array(COLS * CW * ROWS * CH * 4);
const armPx = Array.from({ length: 8 }, () => new Uint8Array(COLS * AW * ROWS * AH * 4));
const json = { fps: FPS, cell: [AW, AH], origin: [AOX, AOY], ticks: null, bodies: [] };
const expectArms = [];      // per body: the 8 maps, for the read-back check
const report = { changed: [], lifted: [], disagree: 0, disagreeCells: 0 };
let tickList = null;

for (const [c, r] of cellsList) {
  const R = rig([c, r]), T = ticks(R), n = r * COLS + c;
  // arm frames: distinct arm drawings, in the order they first appear
  const frames = [], bySig = new Map(), idx = [];
  for (const t of T) { const s = sig(t.P.arms); if (!bySig.has(s)) { bySig.set(s, frames.length); frames.push(t.P); } idx.push(bySig.get(s)); }
  if (frames.length !== 8) fail(`body ${c},${r}: ${frames.length} arm frames, expected 8`);
  const tl = T.map((t, i) => { const e = { f: idx[i] }; if (t.id === "dip") e.dip = true; if (OPTS_PER_TICK[i].lag) e.lag = true; return e; });
  if (!tickList) tickList = tl; else if (JSON.stringify(tl) !== JSON.stringify(tickList)) fail(`body ${c},${r}: tick list differs from body 0`);
  let left = Infinity;
  frames.forEach((P, f) => {
    for (const [k, code] of P.arms) {
      const x = (k % FW) - OX + AOX, y = ((k / FW) | 0) - OY + AOY, g = (code - 1) >> 8, col = (code - 1) & 255;
      if (code >= 0x1000000 || code < 1) fail(`body ${c},${r} frame ${f}: a plain colour in the arm`);
      if (g > 1) fail(`body ${c},${r} frame ${f}: group ${g} in the arm`);
      if (x < 0 || y < 0 || x >= AW || y >= AH) fail(`body ${c},${r} frame ${f}: arm pixel outside the 160 x 144 cell`);
      const i = ((r * AH + y) * COLS * AW + c * AW + x) * 4;
      armPx[f][i] = g; armPx[f][i + 1] = col; armPx[f][i + 2] = 0; armPx[f][i + 3] = 255;
      left = Math.min(left, x - AOX);
    }
  });
  expectArms.push(frames.map((P) => sig(P.arms)));
  // still body: the shipped pixel, except where the rig lifted an arm off
  let changed = 0, disagree = 0; const lifted = [];
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    const k = y * CW + x, i = ((r * CH + y) * COLS * CW + c * CW + x) * 4, bg = R.C.bg[k];
    const own = bg >= 0 ? 1 + ((bg << 8) | R.C.bc[k]) : 0;
    const sh = shipped.data[i + 3] ? [shipped.data[i], shipped.data[i + 1], shipped.data[i + 2]] : null;
    if (R.still[k] !== own) {
      changed++; lifted.push([i, R.still[k]]);
      if (R.still[k] === 0) { /* empty */ }
      else if (R.still[k] === 1) { stillPx[i] = 0; stillPx[i + 1] = 0; stillPx[i + 2] = 0; stillPx[i + 3] = 255; }
      else fail(`body ${c},${r}: the rig put code ${R.still[k]} into the still body`);
    } else if (sh) { stillPx[i] = sh[0]; stillPx[i + 1] = sh[1]; stillPx[i + 2] = sh[2]; stillPx[i + 3] = 255; }
    if (y > R.S) { const a = own ? [(own - 1) >> 8, (own - 1) & 255, 0] : null; if (JSON.stringify(a) !== JSON.stringify(sh)) disagree++; }
  }
  report.changed.push(changed); report.lifted.push(lifted); report.disagree += disagree; if (disagree) report.disagreeCells++;
  const hands = frames[0].hands;
  json.bodies[n] = {
    hands: [hands[0][0] - OX, hands[1][0] - OX],
    bar: frames.map((P) => P.barY - OY),
    behind: frames.map((P) => P.barY - OY + 3 < R.top),
    left,
  };
}
json.ticks = tickList;

// ---------- write ----------
const sheet = (px, w, h) => png(w, h, (x, y) => { const i = (y * w + x) * 4; return [px[i], px[i + 1], px[i + 2], px[i + 3]]; });
const files = { "still.png": sheet(stillPx, COLS * CW, ROWS * CH) };
armPx.forEach((px, f) => { files[`arms_${f}.png`] = sheet(px, COLS * AW, ROWS * AH); });
files["press.json"] = Buffer.from(JSON.stringify(json) + "\n");
fs.mkdirSync(OUT, { recursive: true });
let total = 0;
for (const [name, buf] of Object.entries(files)) { fs.writeFileSync(path.join(OUT, name), buf); total += buf.length; console.log(`  ${name.padEnd(12)} ${(buf.length / 1024).toFixed(1)} KB`); }
console.log(`total ${(total / 1024).toFixed(1)} KB`);
if (total > MAXKB * 1024) fail(`total above ${MAXKB} KB`);

// ---------- checks ----------
// 1. the files read back equal the rig, for every body and frame
const back = (name) => { const d = decode(fs.readFileSync(path.join(OUT, name))); return d; };
const ra = Array.from({ length: 8 }, (_, f) => back(`arms_${f}.png`));
cellsList.forEach(([c, r], n) => {
  ra.forEach((d, f) => {
    if (d.w !== COLS * AW || d.h !== ROWS * AH) fail(`arms_${f}.png has a wrong size`);
    const m = new Map();
    for (let y = 0; y < AH; y++) for (let x = 0; x < AW; x++) {
      const i = ((r * AH + y) * d.w + c * AW + x) * 4; if (!d.data[i + 3]) continue;
      if (d.data[i] > 1) fail(`arms_${f}.png: group ${d.data[i]}`);
      m.set((y - AOY + OY) * FW + (x - AOX + OX), 1 + ((d.data[i] << 8) | d.data[i + 1]));
    }
    if (sig(m) !== expectArms[n][f]) fail(`body ${c},${r} frame ${f}: the file does not read back equal to the rig`);
  });
});
{
  const s = back("still.png");
  report.lifted.forEach((list, n) => { for (const [i, want] of list) { const got = s.data[i + 3] ? 1 + ((s.data[i] << 8) | s.data[i + 1]) : 0; if (got !== want) fail(`body ${n}: still.png does not read back equal to the rig`); } });
}
// 2. an outfit never changes an arm frame (an outfit with sleeves would fail here, not on the phone)
for (const o of ["scrapper", "bruiser", "paladin", "cablemancer"]) {
  const img = rd(`assets/outfits/${o}.png`);
  cellsList.forEach(([c, r], n) => {
    const R = rig([c, r], img, o), T = ticks(R), seen = new Set();
    for (const t of T) seen.add(sig(t.P.arms));
    const want = new Set(expectArms[n]);
    if (seen.size !== want.size || [...seen].some((s) => !want.has(s))) fail(`outfit ${o}, body ${c},${r}: the arm frames differ from the no-outfit ones`);
  });
}
console.log("changed px of still.png per body: min " + Math.min(...report.changed) + ", max " + Math.max(...report.changed));
console.log(`px where the two source atlases disagree below the shoulders: ${report.disagree} in ${report.disagreeCells} of 50 bodies`);
console.log("ok: 8 arm frames per body, " + json.ticks.length + " ticks, read-back equal, outfits do not touch the arms");
