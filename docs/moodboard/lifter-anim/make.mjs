// Writes the overhead-press frames for promo use, into this folder:
//   press_strip.png       the key poses of the default lifter side by side (1x, index px)
//   press_looks.png       one row of key poses per look (1x)
//   press.gif             the animation of the default lifter, 3x, at 10 fps, looping
//   press_looks.gif       four looks side by side, 2x
//   frames/press_NN.png   every tick as its own 3x PNG (ffmpeg -framerate 10 -i frames/press_%02d.png ...)
// Run from the repo root: node docs/moodboard/lifter-anim/make.mjs
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { png, decode } from "../../../tools/moodboard/png.mjs";
import { init } from "../../../tools/art/lifter_looks_draw.mjs";
import { FW, FH, FPS, rep, KEYS } from "./press.mjs";
import { LOOKS } from "./looks.mjs";
import { gif } from "./gif.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "../../..");
const rd = (f) => { const { w, h, data } = decode(fs.readFileSync(path.join(ROOT, f))); return { width: w, height: h, data }; };
init(rd("assets/body/index/body.png"), rd("assets/body/index/beard.png"), rd("assets/body/index/palette.png"));
const outfits = {};
const outfitImg = (o) => o ? (outfits[o] ||= rd(`assets/outfits/${o}.png`)) : null;
const BG = [18, 6, 31];

// compose RGBA tiles onto one canvas with the app background, at integer scale
function sheet(tiles, cols, scale, gap = 0) {
  const rows = Math.ceil(tiles.length / cols), W = cols * FW * scale + (cols - 1) * gap, H = rows * FH * scale + (rows - 1) * gap;
  const px = new Uint8Array(W * H * 3); for (let i = 0; i < W * H; i++) px.set(BG, i * 3);
  tiles.forEach((t, n) => { const ox = (n % cols) * (FW * scale + gap), oy = Math.floor(n / cols) * (FH * scale + gap);
    for (let y = 0; y < FH * scale; y++) for (let x = 0; x < FW * scale; x++) { const i = (((y / scale) | 0) * FW + ((x / scale) | 0)) * 4;
      if (t[i + 3]) px.set([t[i], t[i + 1], t[i + 2]], ((oy + y) * W + ox + x) * 3); } });
  return { W, H, px };
}
const writePng = (f, { W, H, px }) => fs.writeFileSync(path.join(HERE, f), png(W, H, (x, y) => { const i = (y * W + x) * 3; return [px[i], px[i + 1], px[i + 2], 255]; }));

const reps = LOOKS.map((l) => rep(l.body, l, outfitImg(l.outfit), l.outfit || ""));
writePng("press_strip.png", sheet(reps[0].keys.map((k) => k.img), KEYS.length, 1, 4));
writePng("press_looks.png", sheet(reps.flatMap((r) => r.keys.map((k) => k.img)), KEYS.length, 1, 4));

// ticks -> frames
const ticks = (r) => r.frames.flatMap((f) => Array(f.ticks).fill(f.img));
const main = ticks(reps[0]);
fs.mkdirSync(path.join(HERE, "frames"), { recursive: true });
main.forEach((img, i) => writePng(`frames/press_${String(i).padStart(2, "0")}.png`, sheet([img], 1, 3)));
const delay = Math.round(100 / FPS);                                    // GIF delay in 1/100 s
fs.writeFileSync(path.join(HERE, "press.gif"), gif(main.map((img) => sheet([img], 1, 3)), delay));
const four = reps.slice(0, 4).map(ticks);
fs.writeFileSync(path.join(HERE, "press_looks.gif"), gif(four[0].map((_, i) => sheet(four.map((t) => t[i]), 4, 2, 8)), delay));
console.log(`wrote ${main.length} ticks, ${KEYS.length} key poses, ${reps.length} looks`);
