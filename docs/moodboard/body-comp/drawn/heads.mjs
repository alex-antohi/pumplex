/* PUMPLEX drawn bodies: the head rules (mockup, docs/moodboard/body-comp/DRAWN.md).
 *
 * One head per body, always built from the MALE cell of the same fat and muscle in assets/body/lifter/body.png
 * (rows 0-33: head, neck, the neck's skin inside the collar). The female head is no longer the cut-off male head:
 * it is the male head with column rules, and the same rules are applied to every row of every head layer
 * (hair_*.png, face_*.png: 104 x 144 cells, 16 extra rows on top, layer row = body row + 16) so hair and beards fit.
 *
 * Column operations (applied to every row; left half x <= 51, right half x >= 52; mirror pairs 46<->57, 47<->56):
 *   narrow: delete columns 46, 47, 56, 57; x < 46 moves right by 2, x > 57 moves left by 2   (head 4 px narrower)
 *   widen:  duplicate columns 46, 47 and 56, 57 (copy goes right after the original, the pair 46 47 46 47);
 *           x < 46 moves left by 2, x > 57 moves right by 2                                  (head 4 px wider)
 *   neck:   widen, but in rows 30-33 only (the neck 4 px thicker). The pair is 46 47 / 56 57; if column 46 (57)
 *           is the neck's ink edge in that row, the pair is 47 48 / 55 56, so the ink stays on the outside.
 * Female heads are NEVER widened (HEADS F04 / F44: widen 0): 20 px wide at every muscle, 24 px at the jowls (fat 4).
 *   short:  row op, female only: delete body rows 10 and 11 (two plain forehead rows); every row above (y < 10) moves down by 2.
 *           The head spans rows 6-29 (24 rows) instead of 4-29. Layers: delete layer rows 26 and 27 (= body rows 10, 11),
 *           rows above move down by 2 (the 2 top rows are empty). Rows >= 12 (body) / 28 (layer) do not move.
 *
 * Female face (the one the owner chose, after the column and row rules, whole art px = 2 px steps). The numbers are in JAW, NOSE,
 * BLUSH, LIPS (hand editable):
 *   soft jaw:    rows 26-27: 2 px less on each side than the row's own extent, row 28: 4 px less (chin 12 px on a 20 px head), never
 *                wider than the row above; ink on the new outer pixel; row 29 (the chin's bottom ink row, only when it is a chin:
 *                muscle 0) is cut to row 28's extent; any skin pixel of rows 0-31 that then touches empty space becomes ink.
 *   no nose line: rows 20-24, x 50..53 take the tone of the pixel to their left, then one 2 x 2 px nose tip
 *                (x 52..53, rows 23-24) one tone darker.
 *   blush:       a 2 x 2 px block per cheek at rows 22-23, 2 px in from the skin edge, fixed colour BLUSH_COL.
 *   lips:        FIXED colour (palette column LIP_COL, group 0), 4 x 2 px at x 50..53, rows 25-26; the old mouth pixels
 *          beside them (row 25 x 48, 49, 54, 55) take the tone of their outer neighbour.
 *          Both fixed columns are new in out/palette.png (the assets palette has no free column in row 0).
 * Not chosen (owner, see ANALYSIS-2.md): A: the soft jaw alone, with the nose line and no blush. C: lash ticks at the visor's top
 * corners (2 x 2 px ink outside the outline, rows 15-16): they read as a hat brim.
 * No body widens the head now (tried +4 px at muscle 4; the owner found it too big); the widen op is kept for later use.
 *   layers (face_*): in body rows 26-29 pixels outside the new head's silhouette of that row are removed (rows >= 30 untouched).
 *
 * Pixels are packed (r << 24 | g << 16 | b << 8 | a) >>> 0 ; -1 = empty. red = group (0 fixed, 1 skin, 2 hair), green = palette column.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { decode } from '../../../../tools/moodboard/png.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
export const ROOT = path.resolve(HERE, '..', '..', '..', '..');
export const CW = 104, CH = 128, LH = 144, TOP = 16, AW = 520;
export const LAYER_NAMES = ['hair_afro', 'hair_bun', 'hair_buzz', 'hair_crop', 'hair_long', 'hair_long_back', 'hair_mohawk', 'hair_pigtails', 'hair_spikes',
  'face_full', 'face_goatee', 'face_long', 'face_moustache', 'face_stubble'];

/* the numbers to hand edit: cell = [fat column, muscle row] in the atlas (F: row 5 + muscle) */
export const HEADS = {
  M00: { cell: [0, 0], sex: 'M', narrow: 0, widen: 0, neck: 0 },
  M04: { cell: [0, 4], sex: 'M', narrow: 0, widen: 0, neck: 0 },
  M40: { cell: [4, 0], sex: 'M', narrow: 0, widen: 0, neck: 1 },
  M44: { cell: [4, 4], sex: 'M', narrow: 0, widen: 0, neck: 0 },
  F00: { cell: [0, 5], sex: 'F', narrow: 1, widen: 0, neck: 0 },
  F04: { cell: [0, 9], sex: 'F', narrow: 1, widen: 0, neck: 0 },
  F40: { cell: [4, 5], sex: 'F', narrow: 1, widen: 0, neck: 1 },
  F44: { cell: [4, 9], sex: 'F', narrow: 1, widen: 0, neck: 0 },
};
for (const h of Object.values(HEADS)) h.short = h.sex === 'F' ? 1 : 0;   // the row op (female: 2 forehead rows out)
export const SHORT = { rows: [10, 11], shift: 2 };                    // body rows deleted by the row op
export const JAW = { cuts: [[26, 2], [27, 2], [28, 4]], chinRow: 29 };  // [row, px less on each side]
export const LIP_COL = 28, BLUSH_COL = 29;                           // new columns of palette row 0 (out/palette.png)
export const LIP_HEX = '#A83C66', BLUSH_HEX = '#D98A8A';
export const LIPS = { x0: 50, x1: 53, rows: [25, 26] };
export const NOSE = { x0: 50, x1: 53, y0: 20, y1: 24, tip: { x0: 52, x1: 53, y0: 23, y1: 24 } };
export const BLUSH = { rows: [22, 23], inset: 2, width: 2, mode: 'fixed' };   // mode 'fixed' = BLUSH_COL, 'tone' = one tone darker than the pixel

export const red = (v) => v >>> 24, green = (v) => (v >>> 16) & 255;
const pack = (r, g, rest) => (((r << 24) | (g << 16) | (rest & 0xffff)) >>> 0);
export const isSkin = (v) => v !== -1 && red(v) === 1;
export const isInk = (v) => v !== -1 && red(v) === 0 && green(v) === 0;

/* ---------- column operations ---------- */
export function netOp(h) { return h.narrow && h.widen ? null : h.narrow ? 'narrow' : h.widen ? 'widen' : null; }
/* the list of source columns that make the new row, and the x of its first entry */
/* narrow, from the chin's bottom down (body rows 28+): delete a shadow column, not 46-47, the neck's only lit one
   (owner, 5 Dec 2026: the female neck looked too dark); tools/art/lifter_heads.mjs NECK_NARROW does the same */
const NECK_FROM = 28, NECK_COLS = [50, 51, 56, 57];
function seqFor(op, pairs, y = 0) {
  const seq = [];
  if (op === 'narrow') { const del = y >= NECK_FROM ? NECK_COLS : [46, 47, 56, 57]; for (let x = 0; x < CW; x++) if (!del.includes(x)) seq.push(x); }
  else { const [[a, b], [c, d]] = pairs; for (let x = 0; x < CW; x++) { seq.push(x); if (x === b) seq.push(a, b); if (x === d) seq.push(c, d); } }
  return { seq, off: (CW - seq.length) / 2 };
}
const PAIRS = [[46, 47], [56, 57]];
/* one row through an operation; dropped = non-empty pixels pushed outside the cell */
export function opRow(row, op, pairs = PAIRS, dropped, y = 0) {
  if (!op) return row.slice();
  const { seq, off } = seqFor(op, pairs, y), out = new Array(CW).fill(-1);
  seq.forEach((sx, i) => { const x = i + off; if (x >= 0 && x < CW) out[x] = row[sx]; else if (row[sx] !== -1 && dropped) dropped.push([sx, x]); });
  return out;
}
/* [top]: rows above body row 0 (the head layers have TOP) */
export const opGrid = (g, op, dropped, top = 0) => g.map((r, y) => opRow(r, op, PAIRS, dropped, y - top));
function neckRow(row, y) {
  const e = extent(row); if (!e) return row.slice();
  // rows 30-31: the ink edge stays outside; rows 32-33 (skin only): the pair starts at the skin edge if that is inside x 46..57
  const a = y <= 31 ? (row[45] === -1 ? 47 : 46) : Math.max(46, e[0]), b = y <= 31 ? (row[58] === -1 ? 55 : 56) : Math.min(57, e[1]);
  if (y > 31) return opRow(row, 'widen', [[a, a + 1], [b - 1, b]]);
  return opRow(row, 'widen', [[a, a + 1], [b, b + 1]]);
}

/* ---------- source images ---------- */
let bodyImg; const layerImg = {};
export const loadBody = () => (bodyImg ??= decode(fs.readFileSync(path.join(ROOT, 'assets/body/lifter/body.png'))));
export const loadLayer = (name) => (layerImg[name] ??= decode(fs.readFileSync(path.join(ROOT, `assets/body/lifter/${name}.png`))));
function cellGrid(img, cx, cy, ch, rows) {
  const g = [];
  for (let y = 0; y < rows; y++) {
    const row = new Array(CW).fill(-1);
    for (let x = 0; x < CW; x++) { const i = ((cy * ch + y) * img.w + cx * CW + x) * 4; if (img.data[i + 3]) row[x] = ((img.data[i] << 24) | (img.data[i + 1] << 16) | (img.data[i + 2] << 8) | img.data[i + 3]) >>> 0; }
    g.push(row);
  }
  return g;
}
export const srcCell = (key) => { const [cx, cy] = HEADS[key].cell; return [cx, cy % 5]; };   // the male cell with the same fat and muscle
const extent = (row) => { let l = -1, r = -1; for (let x = 0; x < CW; x++) if (row[x] !== -1) { if (l < 0) l = x; r = x; } return l < 0 ? null : [l, r]; };
export { extent };

/* rows 32-33: only the neck's skin, limited to the neck's width at row 31 */
function limitCollar(g) {
  const e = extent(g[31]); if (!e) return;
  for (const y of [32, 33]) for (let x = 0; x < CW; x++) if (g[y][x] !== -1 && (x < e[0] || x > e[1] || !isSkin(g[y][x]))) g[y][x] = -1;
}

/* the source head: male cell, rows 0-33, collar limited (this is today's male head) */
export function sourceHead(key) {
  const [cx, cy] = srcCell(key), g = cellGrid(loadBody(), cx, cy, CH, 34);
  limitCollar(g);
  return g;
}

/* ---------- female face ---------- */
/* the row op: delete rows top+10, top+11, rows above move down by 2 (top = 0 for a head, 16 for a layer) */
export function shortRows(g, top = 0) {
  const d = top + SHORT.rows[0], n = SHORT.shift;
  return g.map((_, y) => (y >= d + n ? g[y].slice() : y >= n ? g[y - n].slice() : new Array(CW).fill(-1)));
}
export const lostByShort = (g, top = 0) => { let c = 0; for (const y of [top + SHORT.rows[0], top + SHORT.rows[1]]) for (const v of g[y]) if (v !== -1) c++; return c; };

function jaw(g, h, log) {
  let prev = extent(g[25]);
  for (const [y, cut] of JAW.cuts) {
    const e = extent(g[y]); if (!e) continue;
    const ink = g[y][e[0]] & 0xffff;
    const l = Math.max(e[0] + cut, prev[0]), r = Math.min(e[1] - cut, prev[1]);   // never wider than the row above
    for (let x = 0; x < CW; x++) if (x < l || x > r) g[y][x] = -1;
    g[y][l] = pack(0, 0, ink); g[y][r] = pack(0, 0, ink);
    prev = [l, r];
  }
  if (h.cell[1] % 5 === 0) {      // muscle 0: row 29 is the chin's bottom ink row; cut it to the jaw above
    const e28 = extent(g[JAW.cuts[JAW.cuts.length - 1][0]]), y = JAW.chinRow;
    for (let x = 0; x < CW; x++) if (g[y][x] !== -1 && isInk(g[y][x]) && (x < e28[0] || x > e28[1])) g[y][x] = -1;
  }
  // close the outline: a skin pixel of rows 0-31 touching empty space becomes ink (row 31 may rest on the collar)
  const fix = [];
  for (let y = 0; y <= 31; y++) for (let x = 0; x < CW; x++) {
    if (!isSkin(g[y][x])) continue;
    const nb = [[x - 1, y], [x + 1, y], [x, y - 1], ...(y < 31 ? [[x, y + 1]] : [])];
    if (nb.some(([a, b]) => a < 0 || a >= CW || b < 0 || (g[b] ?? [])[a] === -1)) fix.push([x, y]);
  }
  for (const [x, y] of fix) g[y][x] = pack(0, 0, g[y][x]);
  log.inked = fix.length;
}
function nose(g) {      // no nose: the nose columns take the tone to their left, one 2 x 2 px tip stays one tone darker
  for (let y = NOSE.y0; y <= NOSE.y1; y++) for (let x = NOSE.x0; x <= NOSE.x1; x++) if (isSkin(g[y][x])) g[y][x] = g[y][x - 1];
  const t = NOSE.tip;
  for (let y = t.y0; y <= t.y1; y++) for (let x = t.x0; x <= t.x1; x++) g[y][x] = pack(1, Math.max(0, green(g[y][t.x0 - 1]) - 1), g[y][x]);
}
function blush(g) {     // one 2 x 2 px block per cheek, 2 px in from the skin edge
  const e = extent(g[BLUSH.rows[0]]), xs = [e[0] + 1 + BLUSH.inset, e[1] - BLUSH.inset - BLUSH.width];
  for (const xl of xs) for (let y = BLUSH.rows[0]; y <= BLUSH.rows[1]; y++) for (let x = xl; x < xl + BLUSH.width; x++)
    g[y][x] = BLUSH.mode === 'fixed' ? pack(0, BLUSH_COL, g[y][x]) : pack(1, Math.max(0, green(g[y][x]) - 1), g[y][x]);
}
function lips(g) {
  const { x0, x1, rows: [ur, lr] } = LIPS;
  for (let x = x0; x <= x1; x++) { g[ur][x] = pack(0, LIP_COL, 0xff); g[lr][x] = pack(0, LIP_COL, 0xff); }
  // the old mouth beside the lips takes the tone of its outer neighbour (outer pixel first, so the tone travels inward)
  for (const [xs, step] of [[[x0 - 2, x0 - 1], -1], [[x1 + 2, x1 + 1], 1]]) {
    if (red(g[ur][xs[0]]) !== 1) g[ur][xs[0]] = g[ur][xs[0] + step];       // the dark mouth corner (x 47 / 56)
    g[ur][xs[1]] = g[ur][xs[1] + step];                                     // the light mouth end (x 48 / 55)
    for (const x of xs) if (isSkin(g[lr][x]) && green(g[lr][x]) === 0) g[lr][x] = g[lr][x + step];   // a dark pixel of the old mouth in row 26
  }
}

/* ---------- the head of a body: rows 0-33, 104 columns ---------- */
export function headGrid(key, info = {}) {
  const h = HEADS[key], dropped = [];
  let g = opGrid(sourceHead(key), netOp(h), dropped);
  if (h.short) g = shortRows(g);
  // the source was limited to its own neck; the columns moved, so the collar rows are limited again below
  if (h.neck) { limitCollar(g); for (let y = 30; y <= 33; y++) g[y] = neckRow(g[y], y); }
  if (h.sex === 'F') {
    jaw(g, h, info);
    nose(g);
    lips(g);
    blush(g);
  }
  limitCollar(g);
  info.dropped = dropped.length;
  return g;
}

/* ---------- head layers: all 144 rows of the male cell, the same column rule (no neck op) ---------- */
export function sourceLayer(key, name) { const [cx, cy] = srcCell(key); return cellGrid(loadLayer(name), cx, cy, LH, LH); }
export function layerGrid(key, name, head, info = {}) {
  const h = HEADS[key], dropped = [];
  let g = opGrid(sourceLayer(key, name), netOp(h), dropped, TOP);
  info.lostShort = h.short ? lostByShort(g, TOP) : 0;
  if (h.short) g = shortRows(g, TOP);
  let clipped = 0;
  if (h.sex === 'F' && name.startsWith('face_')) {
    head ??= headGrid(key, {});
    for (let y = 26; y <= 29; y++) {
      const e = extent(head[y]); if (!e) continue;
      for (let x = 0; x < CW; x++) if (g[y + TOP][x] !== -1 && (x < e[0] || x > e[1])) { g[y + TOP][x] = -1; clipped++; }
    }
  }
  info.dropped = dropped; info.clipped = clipped;
  return g;
}

/* for drawn.mjs: [x, y, (red << 8) | green] of the head, neck and the neck's skin in the collar */
export function headPixelsFor(key) {
  const g = headGrid(key, {}), out = [];
  for (let y = 0; y < g.length; y++) for (let x = 0; x < CW; x++) if (g[y][x] !== -1) {
    if ((g[y][x] & 0xffff) !== 0xff) throw new Error(`head ${key}: pixel ${x},${y} has a blue/alpha value other than 0/255`);
    out.push([x, y, (red(g[y][x]) << 8) | green(g[y][x])]);
  }
  return out;
}
