/* PUMPLEX lifter heads: the head rules of the generated bodies (docs/moodboard/body-comp/drawn/heads.mjs, for any sex, fat 0-4, muscle 0-4).
 *
 * A head is always built from the MALE cell [fat, muscle] of the OLD atlas (assets/body/index/: body.png, beard.png), bald,
 * rows 0-33 (head, neck, the neck's skin in the collar). The source is read through lifter_looks_draw.mjs (init + cell: bg / bc),
 * not from assets/body/lifter/ or assets/body/parts/ (both are written by this pipeline); index/ is never written.
 *
 *   male:    the source head, unchanged. No head is widened.
 *   female:  narrow = delete columns 46, 47, 56, 57 (4 px narrower); short = delete rows 10, 11 (rows above move down 2);
 *            soft jaw (rows 26-28), no nose line + a 2 x 2 nose tip, a blush block per cheek, lips (4 x 2 px).
 *   neck:    fat >= 3 and the source neck at row 30 at most 18 px wide: rows 30-33 get 4 px wider (M40 / F40 today).
 *   beard:   the male beard mask of the same cell, the same column / row ops (no neck op); female: clipped to the new jaw, rows 26-29.
 *
 * Packed pixel: (red << 24 | green << 16 | blue << 8 | alpha) >>> 0, -1 = empty. red = group (0 fixed, 1 skin, 3 beard), green = column.
 * Lips and blush are two FIXED colours: new columns of palette row 0 (LIP_COL, BLUSH_COL); the generator writes them into parts/palette.png.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { decode } from '../moodboard/png.mjs';
import { init, cell } from './lifter_looks_draw.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
export const ROOT = path.resolve(HERE, '..', '..');
export const CW = 104, CH = 128;
export const LIP_COL = 28, BLUSH_COL = 29;                       // new columns of palette row 0
export const LIP_HEX = '#A83C66', BLUSH_HEX = '#D98A8A';

/* the numbers to hand edit */
export const NARROW_COLS = [46, 47, 56, 57];                      // female: deleted in every row above the neck
/* female, from the chin's bottom down (rows 28-33): delete a shadow column, not 46-47, which is the neck's only lit
   column (colour 2): without it the neck was all shadow (owner, 5 Dec 2026: "the neck looks too dark on female bodies") */
export const NECK_NARROW = { fromRow: 28, cols: [50, 51, 56, 57] };
export const SHORT = { rows: [10, 11], shift: 2 };                // female: body rows deleted
export const JAW = { cuts: [[26, 2], [27, 2], [28, 4]], chinRow: 29 };   // [row, px less on each side]
export const LIPS = { x0: 50, x1: 53, rows: [25, 26] };
export const NOSE = { x0: 50, x1: 53, y0: 20, y1: 24, tip: { x0: 52, x1: 53, y0: 23, y1: 24 } };
export const BLUSH = { rows: [22, 23], inset: 2, width: 2 };
export const NECK = { minFat: 3, maxSourceWidth: 18, rows: [30, 33] };

export const red = (v) => v >>> 24, green = (v) => (v >>> 16) & 255;
const pack = (r, g, rest) => (((r << 24) | (g << 16) | (rest & 0xffff)) >>> 0);
export const isSkin = (v) => v !== -1 && red(v) === 1;
export const isInk = (v) => v !== -1 && red(v) === 0 && green(v) === 0;
export const extent = (row) => { let l = -1, r = -1; for (let x = 0; x < CW; x++) if (row[x] !== -1) { if (l < 0) l = x; r = x; } return l < 0 ? null : [l, r]; };
export const width = (row) => { const e = extent(row); return e ? e[1] - e[0] + 1 : 0; };

/* ---------- the old atlas through lifter_looks_draw ---------- */
const IDX = path.join(ROOT, 'assets/body/index');
const read = (f) => { const im = decode(fs.readFileSync(path.join(IDX, f))); return { width: im.w, height: im.h, data: im.data }; };
let ready = false;
export function loadIndex() {
  if (ready) return;
  init(read('body.png'), read('beard.png'), read('palette.png'));
  ready = true;
}

/* male source cell [fat, muscle]: bald body rows 0-33 and the beard mask, as packed grids */
export function sourceRaw(f, m, rows = 34) {
  loadIndex();
  const C = cell([f, m]), g = [];
  for (let y = 0; y < rows; y++) {
    const row = new Array(CW).fill(-1);
    for (let x = 0; x < CW; x++) { const k = y * CW + x; if (C.bg[k] >= 0) row[x] = pack(C.bg[k], C.bc[k], 0xff); }
    g.push(row);
  }
  return g;
}
export function sourceBeard(f, m) {
  loadIndex();
  const C = cell([f, m]), g = [];
  for (let y = 0; y < CH; y++) {
    const row = new Array(CW).fill(-1);
    for (let x = 0; x < CW; x++) { const k = y * CW + x; if (C.beard[k] >= 0) row[x] = pack(3, C.beard[k], 0xff); }
    g.push(row);
  }
  return g;
}

/* ---------- column and row operations ---------- */
export function narrowRow(row, y = 0) {
  const out = new Array(CW).fill(-1), seq = [], del = y >= NECK_NARROW.fromRow ? NECK_NARROW.cols : NARROW_COLS;
  for (let x = 0; x < CW; x++) if (!del.includes(x)) seq.push(x);
  const off = (CW - seq.length) / 2;
  seq.forEach((sx, i) => { out[i + off] = row[sx]; });
  return out;
}
/* the neck op: rows 30-33 get 4 px wider, by repeating a pair of columns on each side */
function widenRow(row, a, b) {          // a = [a0, a1] left pair, b = [b0, b1] right pair; copies go right after the originals
  const seq = [];
  for (let x = 0; x < CW; x++) { seq.push(x); if (x === a[1]) seq.push(a[0], a[1]); if (x === b[1]) seq.push(b[0], b[1]); }
  const off = (CW - seq.length) / 2, out = new Array(CW).fill(-1);
  seq.forEach((sx, i) => { const x = i + off; if (x >= 0 && x < CW) out[x] = row[sx]; });
  return out;
}
function neckRow(row, y) {
  const e = extent(row); if (!e) return row.slice();
  if (y <= 31) return widenRow(row, [row[45] === -1 ? 47 : 46, (row[45] === -1 ? 47 : 46) + 1], [row[58] === -1 ? 55 : 56, (row[58] === -1 ? 55 : 56) + 1]);
  const a = Math.max(46, e[0]), b = Math.min(57, e[1]);
  return widenRow(row, [a, a + 1], [b - 1, b]);
}
export function shortRows(g) {
  const d = SHORT.rows[0], n = SHORT.shift;
  return g.map((_, y) => (y >= d + n ? g[y].slice() : y >= n ? g[y - n].slice() : new Array(CW).fill(-1)));
}
/* rows 32-33: only the neck's skin, limited to the neck's width at row 31 */
function limitCollar(g) {
  const e = extent(g[31]); if (!e) return;
  for (const y of [32, 33]) for (let x = 0; x < CW; x++) if (g[y][x] !== -1 && (x < e[0] || x > e[1] || !isSkin(g[y][x]))) g[y][x] = -1;
}

/* ---------- the female face ---------- */
function jaw(g, muscle) {
  let prev = extent(g[25]);
  for (const [y, cut] of JAW.cuts) {
    const e = extent(g[y]); if (!e) continue;
    const ink = g[y][e[0]] & 0xffff;
    const l = Math.max(e[0] + cut, prev[0]), r = Math.min(e[1] - cut, prev[1]);
    for (let x = 0; x < CW; x++) if (x < l || x > r) g[y][x] = -1;
    g[y][l] = pack(0, 0, ink); g[y][r] = pack(0, 0, ink);
    prev = [l, r];
  }
  if (muscle === 0) {      // row 29 is the chin's bottom ink row: cut it to the jaw above
    const e28 = extent(g[JAW.cuts[JAW.cuts.length - 1][0]]), y = JAW.chinRow;
    for (let x = 0; x < CW; x++) if (g[y][x] !== -1 && isInk(g[y][x]) && (x < e28[0] || x > e28[1])) g[y][x] = -1;
  }
  const fix = [];      // close the outline: a skin pixel of rows 0-31 touching empty space becomes ink
  for (let y = 0; y <= 31; y++) for (let x = 0; x < CW; x++) {
    if (!isSkin(g[y][x])) continue;
    const nb = [[x - 1, y], [x + 1, y], [x, y - 1], ...(y < 31 ? [[x, y + 1]] : [])];
    if (nb.some(([a, b]) => a < 0 || a >= CW || b < 0 || g[b][a] === -1)) fix.push([x, y]);
  }
  for (const [x, y] of fix) g[y][x] = pack(0, 0, g[y][x]);
}
function nose(g) {
  for (let y = NOSE.y0; y <= NOSE.y1; y++) for (let x = NOSE.x0; x <= NOSE.x1; x++) if (isSkin(g[y][x])) g[y][x] = g[y][x - 1];
  const t = NOSE.tip;
  for (let y = t.y0; y <= t.y1; y++) for (let x = t.x0; x <= t.x1; x++) g[y][x] = pack(1, Math.max(0, green(g[y][t.x0 - 1]) - 1), g[y][x]);
}
function blush(g) {
  const e = extent(g[BLUSH.rows[0]]), xs = [e[0] + 1 + BLUSH.inset, e[1] - BLUSH.inset - BLUSH.width];
  for (const xl of xs) for (let y = BLUSH.rows[0]; y <= BLUSH.rows[1]; y++) for (let x = xl; x < xl + BLUSH.width; x++) g[y][x] = pack(0, BLUSH_COL, g[y][x]);
}
function lips(g) {
  const { x0, x1, rows: [ur, lr] } = LIPS;
  for (let x = x0; x <= x1; x++) { g[ur][x] = pack(0, LIP_COL, 0xff); g[lr][x] = pack(0, LIP_COL, 0xff); }
  for (const [xs, step] of [[[x0 - 2, x0 - 1], -1], [[x1 + 2, x1 + 1], 1]]) {
    if (red(g[ur][xs[0]]) !== 1) g[ur][xs[0]] = g[ur][xs[0] + step];
    g[ur][xs[1]] = g[ur][xs[1] + step];
    for (const x of xs) if (isSkin(g[lr][x]) && green(g[lr][x]) === 0) g[lr][x] = g[lr][x + step];
  }
}

/* ---------- the head of a body: rows 0-33, 104 columns ---------- */
export function neckFor(f, m) {
  const src = sourceRaw(f, m), w = width(src[30]);
  return { on: f >= NECK.minFat && w <= NECK.maxSourceWidth, sourceWidth: w };
}
export function headGrid(sex, f, m) {
  let g = sourceRaw(f, m);
  limitCollar(g);                                  // the source is today's male head with its collar limited
  if (sex === 'F') { g = g.map(narrowRow); g = shortRows(g); }
  if (neckFor(f, m).on) { limitCollar(g); for (let y = NECK.rows[0]; y <= NECK.rows[1]; y++) g[y] = neckRow(g[y], y); }
  if (sex === 'F') { jaw(g, m); nose(g); lips(g); blush(g); }
  limitCollar(g);
  return g;
}
/* the beard mask of a cell: 128 rows, same encoding as index/beard.png (red 3, green tone) */
export function beardGrid(sex, f, m, head) {
  let g = sourceBeard(f, m);
  if (sex !== 'F') return g;
  g = shortRows(g.map(narrowRow));
  head ??= headGrid(sex, f, m);
  for (let y = 26; y <= 29; y++) {
    const e = extent(head[y]); if (!e) continue;
    for (let x = 0; x < CW; x++) if (g[y][x] !== -1 && (x < e[0] || x > e[1])) g[y][x] = -1;
  }
  for (const y of LIPS.rows) for (let x = LIPS.x0; x <= LIPS.x1; x++) g[y][x] = -1;     // the lips stay visible under a full or long beard
  return g;
}
/* [x, y, (group << 8) | column] of the head, for the body renderer */
export function headPixels(sex, f, m) {
  const g = headGrid(sex, f, m), out = [];
  for (let y = 0; y < g.length; y++) for (let x = 0; x < CW; x++) if (g[y][x] !== -1) out.push([x, y, (red(g[y][x]) << 8) | green(g[y][x])]);
  return out;
}
