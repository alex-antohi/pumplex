/* PUMPLEX lifter bodies built from PARTS (prototype, docs/moodboard/body-comp/PARTS.md).
 *
 *   node docs/moodboard/body-comp/parts/parts.mjs
 *
 * Every body is a stack of simple boxes: torso, shorts, upper arm, forearm, hand, thigh, shin, foot, sole
 * (left and right mirrored). The head and neck are copied from the shipped atlas, so hair and beards fit.
 * Each part has a size from a small table (fat 0-4, muscle 0-4, sex), a pivot, a draw order and its own
 * 1 px ink outline. Light comes from the top left and is worked out per part, in the part's own turn.
 *
 * Writes into out/ (nothing in tools/, assets/, lib/ or test/ is touched):
 *   body.png         the 50 bodies, index colours, same size and format as assets/body/lifter/body.png
 *   partmap.png      the same cells, red = part id (for the page's part view)
 *   outfits/<id>.png the 4 class outfits rebuilt on the PARTS bodies with the shipped outfit rules
 *   pose_base.png    pose demo frames, everything but the moving arms (index colours)
 *   pose_arms.png    pose demo frames, only the moving arms (drawn over the hair)
 *   parts.json       size tables, pivots, pose list and self checks
 * Index colours: red = group (0 fixed, 1 skin), green = palette column, blue 0 = opaque.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { png, decode } from '../../../../tools/moodboard/png.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '..', '..', '..', '..');
const OUT = path.join(HERE, 'out');
export const CW = 104, CH = 128, COLS = 5, ROWS = 10;

/* ---------- palette: find the fixed columns of the cloth ramps (same maths as tools/art_hd/characters.mjs) ---------- */
const hx = (h) => parseInt(h.slice(1), 16);
const mix = (a, b, t) => { const c = [16, 8, 0].map((s) => Math.round(((a >> s) & 255) * (1 - t) + ((b >> s) & 255) * t)); return (c[0] << 16) | (c[1] << 8) | c[2]; };
const ramp5 = ([a, b, c]) => [mix(hx(a), 0xffffff, 0.35), hx(a), hx(b), hx(c), mix(hx(c), hx('#0b0414'), 0.45)];
const palImg = decode(fs.readFileSync(path.join(ROOT, 'assets/body/lifter/palette.png')));
const fixedCol = (rgb) => {
  for (let x = 0; x < palImg.w; x++) { const i = x * 4; if (palImg.data[i + 3] && ((palImg.data[i] << 16) | (palImg.data[i + 1] << 8) | palImg.data[i + 2]) === rgb) return x; }
  throw new Error('colour #' + rgb.toString(16) + ' is not in palette row 0');
};
const COLS_OF = (r) => r.map(fixedCol);
const SHIRT = COLS_OF(ramp5(['#decfe5', '#c9b8e8', '#8672a5'])), SHORTS = COLS_OF(ramp5(['#ad8ed6', '#7b4fd0', '#593597'])), FEET = COLS_OF(ramp5(['#857788', '#3a2a52', '#33204e']));
const MIDSOLE = [hx('#f9f0f3'), hx('#f6eeff'), hx('#a091b2')].map(fixedCol);   // the white sole stripe of today's shoes
const INK_COL = fixedCol(hx('#0b0414'));

/* ---------- size tables (index px; 2 index px = 1 art px). f = fat 0..4, m = muscle 0..4 ---------- */
const ev = (v) => 2 * Math.round(v / 2);                     // even widths keep both halves the same
export function sizes(f, m, female) {
  const s = {};
  if (!female) {
    s.chest = ev(34 + 4 * m + 3 * f);
    s.waist = ev(28 + f * (6 + 0.5 * m));
    s.hip = ev(30 + 3.5 * m + (6 - 0.5 * m) * f);
    s.thigh = s.hip - 2;                                       // both legs together
    s.upper = ev(8 + 2.5 * m + 0.5 * f);                       // skin width, without the outline
  } else {
    s.chest = ev(26 + 4 * m + 2.5 * f);
    s.waist = ev(22 + 0.5 * m + f * (4 + 0.5 * m));
    s.thigh = ev(30 + 3 * m + 6.5 * f);
    s.hip = Math.max(ev(32 + 3 * m + 6 * f), s.thigh + 2);
    s.upper = ev(6 + 2.2 * m + 0.5 * f);
  }
  s.hem = Math.max(s.hip, s.thigh + 2);                        // shorts at the hem: never narrower than the thighs (no hip shelf)
  s.fore = Math.max(6, s.upper - (s.upper >= 12 ? 4 : 2));            // the forearm steps in 1 art px a side on strong arms
  s.hand = Math.min(s.upper, s.fore + 2);
  s.leg = s.thigh / 2;                                         // one leg
  return s;
}
export const SIZE_KEYS = ['chest', 'waist', 'hip', 'hem', 'thigh', 'upper', 'fore', 'hand'];

/* ---------- rows (fixed for every body, same as today) ---------- */
export const Y = {
  torsoTop: 32, chestEnd: 44, waistAt: 58, torsoBot: 67,     // torso box rows; the shirt shows from row 33
  shortsTop: 66, flareEnd: 76, shortsBot: 84,                // shorts fill 68..83, hem ink on 84
  armTop: 33, shoulder: 40, upperBot: 60, foreTop: 57, elbow: 58, foreBot: 78, handTop: 76, wrist: 77, handBot: 87,
  thighTop: 82, hipJoint: 84, thighBot: 96, shinTop: 95, knee: 96, shinBot: 107, footTop: 107, ankle: 107, footBot: 121, soleTop: 120, soleBot: 124,
};

/* ---------- parts ---------- */
/* A part: world box [x0,x1) x [y0,y1) at rest, a pivot (px, py), an angle (deg, + = clockwise on screen),
   a parent (its pivot follows the parent's turn), a material, an order (higher = in front),
   bevels {tl,tr,bl,br} in px, and which ends are joined to the next bone (no edge light there). */
const ORDER = { legs: 1, sole: 1.5, shorts: 2, torso: 3, head: 4, cap: 4.5, upper: 5, fore: 6, hand: 7 };
const JOINED = new Set(['torso|shorts', 'torso|head', 'upper|fore', 'fore|hand', 'thigh|shin', 'shin|foot', 'foot|sole', 'head|shorts', 'cap|upper', 'cap|torso']);
const joinKey = (a, b) => JOINED.has(a + '|' + b) || JOINED.has(b + '|' + a);

export function bodyParts(f, m, female) {
  const s = sizes(f, m, female), C = 52;                     // the cell's middle line is between x 51 and 52
  const P = [];
  const add = (p) => { P.push(p); return p; };
  // torso: a trapezoid (chest box, straight taper to the waist, waist box); one row span per row
  const torsoRows = [];
  for (let y = Y.torsoTop; y <= Y.torsoBot; y++) {
    const t = y <= Y.chestEnd ? 0 : y >= Y.waistAt ? 1 : (y - Y.chestEnd) / (Y.waistAt - Y.chestEnd);
    const hw = Math.round((s.chest + (s.waist - s.chest) * t) / 2);
    torsoRows.push([C - hw, C + hw]);
  }
  add({ id: 'torso', kind: 'torso', mat: 'shirt', rows: torsoRows, y0: Y.torsoTop, x0: C - Math.max(s.chest, s.waist) / 2, x1: C + Math.max(s.chest, s.waist) / 2, y1: Y.torsoBot + 1, px: C, py: Y.torsoTop, order: ORDER.torso });
  // shorts: from the shirt's hem width, flaring to the hem width
  const shortsRows = [];
  for (let y = Y.shortsTop; y <= Y.shortsBot; y++) {
    const top = s.waist + 2, t = Math.max(0, Math.min(1, (y - 69) / (Y.flareEnd - 69)));
    const hw = Math.round((top + (s.hem - top) * t) / 2);
    shortsRows.push([C - hw, C + hw]);
  }
  add({ id: 'shorts', kind: 'shorts', mat: 'shorts', rows: shortsRows, y0: Y.shortsTop, x0: C - s.hem / 2, x1: C + s.hem / 2, y1: Y.shortsBot + 1, px: C, py: Y.shortsTop, order: ORDER.shorts });
  for (const side of [-1, 1]) {                               // -1 = left on screen, +1 = right
    const S = side < 0 ? 'L' : 'R';
    const box = (inner, w) => (side < 0 ? [inner - w, inner] : [inner, inner + w]);   // [x0, x1) from the edge nearest the middle
    // arm: hangs straight down from the chest edge; its inner outline sits on the torso's edge pixel
    const chestEdge = side < 0 ? C - s.chest / 2 + 1 : C + s.chest / 2 - 1;
    const uw = s.upper + 2, fw = s.fore + 2, hw = s.hand + 2;
    const [ux0, ux1] = box(chestEdge, uw), axis = (ux0 + ux1) / 2;
    // shoulder cap: a fixed block on the shoulder pivot, hidden under the upper arm at rest; it fills the corner when the arm turns
    add({ id: 'cap' + S, kind: 'cap', side, mat: 'skin', x0: ux0, x1: ux1, y0: Y.armTop, y1: Math.min(Y.armTop + uw, 47), px: axis, py: Y.shoulder, order: ORDER.cap, bevel: side < 0 ? { tl: 2, bl: 2 } : { tr: 2, br: 2 }, joinedEnds: { bottom: true } });
    const upper = add({ id: 'upper' + S, kind: 'upper', side, mat: 'skin', x0: ux0, x1: ux1, y0: Y.armTop, y1: Y.upperBot + 1, px: axis, py: Y.shoulder, order: ORDER.upper,
      bevel: side < 0 ? { tl: 2 } : { tr: 2 }, joinedEnds: { bottom: true } });
    const fore = add({ id: 'fore' + S, kind: 'fore', side, mat: 'skin', x0: axis - fw / 2, x1: axis + fw / 2, y0: Y.foreTop, y1: Y.foreBot + 1, px: axis, py: Y.elbow, order: ORDER.fore,
      parent: upper, joinedEnds: { top: true, bottom: true }, crease: [Y.upperBot - Y.foreTop] });
    add({ id: 'hand' + S, kind: 'hand', side, mat: 'skin', x0: axis - hw / 2, x1: axis + hw / 2, y0: Y.handTop, y1: Y.handBot + 1, px: axis, py: Y.wrist, order: ORDER.hand,
      parent: fore, bevel: { bl: 2, br: 2 }, joinedEnds: { top: true }, crease: [Y.handBot - Y.handTop - 3] });
    // leg: thigh and shin share the inner edge (the middle line), the shin steps in 1 art px on the outside
    const [tx0, tx1] = side < 0 ? [C - s.leg, C] : [C, C + s.leg];
    const thigh = add({ id: 'thigh' + S, kind: 'thigh', side, mat: 'skin', x0: tx0, x1: tx1, y0: Y.thighTop, y1: Y.thighBot + 1, px: (tx0 + tx1) / 2, py: Y.hipJoint, order: ORDER.legs, joinedEnds: { top: true, bottom: true } });
    const [sx0, sx1] = side < 0 ? [C - s.leg + 2, C] : [C, C + s.leg - 2];
    const shin = add({ id: 'shin' + S, kind: 'shin', side, mat: 'skin', x0: sx0, x1: sx1, y0: Y.shinTop, y1: Y.shinBot + 1, px: (sx0 + sx1) / 2, py: Y.knee, order: ORDER.legs, parent: thigh, joinedEnds: { top: true, bottom: true } });
    const [fx0, fx1] = side < 0 ? [C - s.leg - 1, C] : [C, C + s.leg + 1];
    const foot = add({ id: 'foot' + S, kind: 'foot', side, mat: 'shoe', x0: fx0, x1: fx1, y0: Y.footTop, y1: Y.footBot + 1, px: (sx0 + sx1) / 2, py: Y.ankle, order: ORDER.legs, parent: shin,
      bevel: side < 0 ? { tl: 1 } : { tr: 1 }, joinedEnds: { top: true, bottom: true } });
    const [ox0, ox1] = side < 0 ? [C - s.leg - 2, C] : [C, C + s.leg + 2];
    add({ id: 'sole' + S, kind: 'sole', side, mat: 'sole', x0: ox0, x1: ox1, y0: Y.soleTop, y1: Y.soleBot + 1, px: (sx0 + sx1) / 2, py: Y.ankle, order: ORDER.sole, parent: foot, joinedEnds: { top: true } });
  }
  return { s, parts: P };
}
const groupOf = (p) => (p.id === 'head' ? 'head' : p.kind);   // joins are by kind: upperL joins foreL (and nothing joins across sides)

/* ---------- pose: world transform of every part (angles in degrees, + = clockwise on screen) ---------- */
function place(parts, pose = {}) {
  for (const p of parts) {
    const own = (pose[p.id] || 0) * Math.PI / 180;
    if (p.parent) {
      const q = p.parent;                                      // the pivot rides on the parent: turn it about the parent's pivot
      const dx = p.px - q.px, dy = p.py - q.py, a = q.wa;
      p.wpx = q.wpx + dx * Math.cos(a) - dy * Math.sin(a); p.wpy = q.wpy + dx * Math.sin(a) + dy * Math.cos(a);
      p.wa = a + own;
    } else { p.wpx = p.px; p.wpy = p.py; p.wa = own; }
  }
}

/* ---------- light ---------- */
const L = [-0.6, -0.8];                                        // toward the light: up and left
function shadeSkin(p, ix, iy, w, h) {
  // world normal of each local edge -> how much it faces the light
  const ca = Math.cos(p.wa), sa = Math.sin(p.wa), n = (x, y) => (x * ca - y * sa) * L[0] + (x * sa + y * ca) * L[1];
  const J = p.joinedEnds || {};
  const edges = [[ix, n(-1, 0), true], [w - 1 - ix, n(1, 0), true]];
  if (!J.top) edges.push([iy, n(0, -1), false]); if (!J.bottom) edges.push([h - 1 - iy, n(0, 1), false]);
  let lit = 2, dark = 2;
  const wide = w >= 10;
  for (const [d0, k, side] of edges) {
    const d = Math.max(1, d0);                                 // the edge pixel itself is ink when it shows; if it does not, shade it like d = 1
    if (k > 0.25) { if (d <= 2) lit = Math.min(lit, 1); else if (d === 3 && wide && side) lit = Math.min(lit, 0); }
    else if (k < -0.25) { if (d === 1) dark = Math.max(dark, side ? 4 : 3); else if (side && d <= (wide ? 3 : 2)) dark = Math.max(dark, 3); }
  }
  let t = dark > 2 ? dark : lit;
  if (p.crease && p.crease.includes(iy) && t >= 1 && ix > 2) t = Math.max(t, 3);   // elbow fold, in the forearm's own frame: it turns with it
  return t;
}
function shadeShirt(p, ix, iy, w, f, m) {
  const y = p.y0 + iy, C = w / 2;
  let t = ix < Math.round(w * 0.22) ? 1 : ix >= w - 1 - 1 ? 4 : ix >= w - Math.round(w * 0.3) ? 3 : 2;
  if (iy === 1) t = 3;                                         // shoulder seam under the top outline
  else if (iy <= 3) t = Math.max(0, t - 1);                    // lit top of the shoulders
  const u = ix - C + 0.5;                                      // from the middle line
  if (m >= 1 && y === 43 && Math.abs(u) <= w * 0.3 && Math.abs(u) >= 2) t = Math.max(t, 3);          // pecs
  if (m >= 2 && y >= 37 && y <= 42 && Math.abs(u) < 1) t = Math.max(t, 3);                             // breastbone
  if (m >= 3 && (y === 49 || y === 53) && Math.abs(u) <= 6 && Math.abs(u) >= 1) t = Math.max(t, 3);    // abs
  if (f >= 2) { const by = 66 - Math.round((1 - (u / (w / 2)) ** 2) * (f - 1)); if (y === by && y < 66 && Math.abs(u) < w * 0.34) t = Math.max(t, 3); }   // belly fold
  if (y === Y.torsoBot) t = Math.max(t, 3);                    // shirt hem
  return t;
}
function shadeShorts(p, ix, iy, w) {
  let t = ix < Math.round(w * 0.22) ? 1 : ix >= w - 1 - 1 ? 4 : ix >= w - Math.round(w * 0.3) ? 3 : 2;
  const y = p.y0 + iy;
  if (y === 68) t = ix < w * 0.25 ? 0 : Math.min(t, 1);        // lit waistband
  const u = ix - w / 2 + 0.5;
  if (y >= 74 && Math.abs(u) < 1) t = Math.max(t, 3);         // the seam between the legs
  return t;
}
function shadeShoe(p, ix, iy, w) {
  // light on the left of each shoe, like today
  let t = ix < Math.max(2, Math.round(w * 0.25)) ? 1 : ix >= w - 2 ? 4 : ix >= w - Math.round(w * 0.35) ? 3 : 2;
  if (iy === 1 && ix < w * 0.5) t = 0;
  return t;
}

/* ---------- raster ---------- */
/* Draws the parts into a W x H grid with the body cell's origin at (ox, oy).
   Returns per pixel: owner (part index + 1, 0 = empty), code (group<<8 | column), class and tone (for outfits). */
export const K = { EMPTY: 0, INK: 1, SKIN: 2, SHIRT: 3, SHORTS: 4, SHOE: 5, SOLE_X: 6, HEAD: 7 };
function raster({ parts, s, f, m }, head, W, H, ox, oy) {
  const owner = new Int16Array(W * H), cls = new Uint8Array(W * H), tone = new Uint8Array(W * H), code = new Int32Array(W * H).fill(-1);
  const ord = new Float32Array(W * H).fill(-1);
  const sorted = parts.map((p, i) => [p, i]).sort((a, b) => a[0].order - b[0].order);
  for (const [p, pi] of sorted) {
    const ca = Math.cos(-p.wa), sa = Math.sin(-p.wa);
    const lx0 = p.x0 - p.px, ly0 = p.y0 - p.py, w = Math.round(p.x1 - p.x0), h = Math.round(p.y1 - p.y0);
    // search box: the rotated rectangle's bounds
    const R = Math.hypot(Math.max(Math.abs(p.x0 - p.px), Math.abs(p.x1 - p.px)), Math.max(Math.abs(p.y0 - p.py), Math.abs(p.y1 - p.py))) + 2;
    const bx0 = Math.max(0, Math.floor(p.wpx + ox - R)), bx1 = Math.min(W - 1, Math.ceil(p.wpx + ox + R));
    const by0 = Math.max(0, Math.floor(p.wpy + oy - R)), by1 = Math.min(H - 1, Math.ceil(p.wpy + oy + R));
    const bv = p.bevel || {};
    for (let y = by0; y <= by1; y++) for (let x = bx0; x <= bx1; x++) {
      const dx = x + 0.5 - ox - p.wpx, dy = y + 0.5 - oy - p.wpy;
      const lx = dx * ca - dy * sa - lx0, ly = dx * sa + dy * ca - ly0;    // from the box's top-left corner, in the part's frame
      const ix = Math.floor(lx + 1e-6), iy = Math.floor(ly + 1e-6);
      if (iy < 0 || iy >= h) continue;
      let rx0 = 0, rw = w;
      if (p.rows) { const r = p.rows[iy]; rx0 = r[0] - p.x0; rw = r[1] - r[0]; }
      const jx = ix - rx0; if (jx < 0 || jx >= rw) continue;
      if ((bv.tl && jx + iy < bv.tl) || (bv.tr && rw - 1 - jx + iy < bv.tr) || (bv.bl && jx + h - 1 - iy < bv.bl) || (bv.br && rw - 1 - jx + h - 1 - iy < bv.br)) continue;
      const k = y * W + x;
      owner[k] = pi + 1; ord[k] = p.order;
      let t, c, cl;
      if (p.mat === 'skin') { t = shadeSkin(p, jx, iy, rw, h); cl = K.SKIN; c = (1 << 8) | (4 - t); }
      else if (p.mat === 'shirt') { t = shadeShirt(p, jx, iy, rw, f, m); cl = K.SHIRT; c = SHIRT[t]; }
      else if (p.mat === 'shorts') { t = shadeShorts(p, jx, iy, rw); cl = K.SHORTS; c = SHORTS[t]; }
      else if (p.mat === 'shoe') { t = shadeShoe(p, jx, iy, rw); cl = K.SHOE; c = FEET[t]; }
      else { // sole: two rows of the white stripe, then the dark sole
        if (iy <= 1) { t = 3; cl = K.SOLE_X; c = MIDSOLE[jx < rw * 0.3 ? 0 : jx < rw * 0.7 ? 1 : 2]; } else { t = 4; cl = K.SHOE; c = FEET[4]; }
      }
      cls[k] = cl; tone[k] = t; code[k] = c;
    }
  }
  // head and neck: today's pixels, in front of the torso
  const headIdx = parts.length;
  for (const [x, y, c] of head) { const X = x + ox, Yy = y + oy; if (X < 0 || Yy < 0 || X >= W || Yy >= H) continue; const k = Yy * W + X; owner[k] = headIdx + 1; ord[k] = ORDER.head; code[k] = c; cls[k] = K.HEAD; tone[k] = 0; }
  // outlines: a part's pixel is ink where it touches empty space, or a part that is not in front of it and not joined to it
  const grp = (i) => (i === headIdx ? 'head' : groupOf(parts[i]));
  const sideOf = (i) => (i === headIdx ? 0 : parts[i].side || 0);
  const ink = new Uint8Array(W * H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const k = y * W + x, a = owner[k]; if (!a || a === headIdx + 1) continue;
    for (const [nx, ny] of [[x - 1, y], [x + 1, y], [x, y - 1], [x, y + 1]]) {
      const b = nx < 0 || ny < 0 || nx >= W || ny >= H ? 0 : owner[ny * W + nx];
      if (b === a) continue;
      if (!b) { ink[k] = 1; break; }
      const A = a - 1, B = b - 1;
      const joined = joinKey(grp(A), grp(B)) && (sideOf(A) === sideOf(B) || !sideOf(A) || !sideOf(B));
      if (!joined && ord[ny * W + nx] <= ord[k]) { ink[k] = 1; break; }
    }
  }
  for (let k = 0; k < W * H; k++) if (ink[k]) { code[k] = INK_COL; cls[k] = K.INK; }
  return { owner, cls, tone, code, headIdx };
}

/* ---------- today's head: every pixel above the shoulders, plus the neck down to row 33 ---------- */
const today = decode(fs.readFileSync(path.join(ROOT, 'assets/body/lifter/body.png')));
function headPixels(cx, cy) {
  const out = [], at = (x, y) => ((cy * CH + y) * today.w + cx * CW + x) * 4;
  let nl = CW, nr = -1;
  for (let x = 0; x < CW; x++) if (today.data[at(x, 31) + 3]) { nl = Math.min(nl, x); nr = x; }
  for (let y = 0; y <= 33; y++) for (let x = 0; x < CW; x++) {
    const i = at(x, y); if (!today.data[i + 3]) continue;
    if (y >= 32 && (x < nl || x > nr || today.data[i] !== 1)) continue;   // rows 32-33: only the neck's skin
    out.push([x, y, (today.data[i] << 8) | today.data[i + 1]]);
  }
  return out;
}

/* ---------- build ---------- */
export function cellBody(cx, cy, pose) {
  const f = cx, m = cy % 5, female = cy >= 5, b = bodyParts(f, m, female);
  place(b.parts, pose);
  return { ...b, f, m, female };
}

function main() {
  fs.mkdirSync(path.join(OUT, 'outfits'), { recursive: true });
  const AW = COLS * CW, AH = ROWS * CH;
  const atlas = new Int32Array(AW * AH).fill(-1), pmap = new Int32Array(AW * AH).fill(-1);
  const clsA = new Uint8Array(AW * AH), toneA = new Uint8Array(AW * AH);
  const info = {}, partIds = [];
  for (let cy = 0; cy < ROWS; cy++) for (let cx = 0; cx < COLS; cx++) {
    const b = cellBody(cx, cy), r = raster(b, headPixels(cx, cy), CW, CH, 0, 0);
    for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
      const k = y * CW + x, o = (cy * CH + y) * AW + cx * CW + x;
      atlas[o] = r.code[k]; clsA[o] = r.cls[k]; toneA[o] = r.tone[k];
      if (r.owner[k]) { const id = r.owner[k] - 1 === r.headIdx ? 'head' : b.parts[r.owner[k] - 1].id; let n = partIds.indexOf(id); if (n < 0) { partIds.push(id); n = partIds.length - 1; } pmap[o] = n; }
    }
    const pv = (id) => { const p = b.parts.find((q) => q.id === id); return [p.px, p.py]; };
    info[`${cx},${cy}`] = { sizes: b.s, pivots: { shoulder: pv('upperL'), elbow: pv('foreL'), wrist: pv('handL'), hip: pv('thighL'), knee: pv('shinL'), ankle: pv('footL') } };
  }
  const enc = (arr) => (x, y) => { const c = arr[y * AW + x]; return c < 0 ? [0, 0, 0, 0] : [c >> 8, c & 255, 0, 255]; };
  fs.writeFileSync(path.join(OUT, 'body.png'), png(AW, AH, enc(atlas)));
  fs.writeFileSync(path.join(OUT, 'partmap.png'), png(AW, AH, (x, y) => { const c = pmap[y * AW + x]; return c < 0 ? [0, 0, 0, 0] : [c, 0, 0, 255]; }));

  /* outfits: the shipped rules from tools/art_hd/characters.mjs, run on the PARTS class map */
  for (const [id, buf] of Object.entries(outfits(clsA, toneA, AW))) fs.writeFileSync(path.join(OUT, 'outfits', `${id}.png`), buf);

  /* pose demo: body 2,2 (and 2,7), frames 160 x 176 with the body cell at (28, 40) */
  const FW = 160, FH = 176, OX = 28, OY = 40;
  const POSES = [];
  const lat = [0, 15, 30, 45, 60, 75, 90, 105, 120, 135, 150, 165];
  for (const a of lat) POSES.push({ name: `raise ${a}`, cell: [2, 2], pose: { upperL: a } });
  for (const e of [0, -30, -60, -90, -120]) POSES.push({ name: `curl ${-e}`, cell: [2, 2], pose: { upperL: 20, foreL: e } });
  POSES.push({ name: 'flex', cell: [2, 2], pose: { upperL: 95, foreL: 85, upperR: -95, foreR: -85 } });
  POSES.push({ name: 'press lockout', cell: [2, 2], pose: { upperL: 165, upperR: -165 } });
  POSES.push({ name: 'press rack', cell: [2, 2], pose: { upperL: 60, foreL: 110, upperR: -60, foreR: -110 } });
  POSES.push({ name: 'flex F', cell: [2, 7], pose: { upperL: 95, foreL: 85, upperR: -95, foreR: -85 } });
  POSES.push({ name: 'flex big', cell: [4, 4], pose: { upperL: 95, foreL: 85, upperR: -95, foreR: -85 } });
  const n = POSES.length, base = new Int32Array(FW * n * FH).fill(-1), arms = new Int32Array(FW * n * FH).fill(-1);
  POSES.forEach((P, i) => {
    const b = cellBody(P.cell[0], P.cell[1], P.pose), r = raster(b, headPixels(...P.cell), FW, FH, OX, OY);
    for (let y = 0; y < FH; y++) for (let x = 0; x < FW; x++) {
      const k = y * FW + x, o = y * FW * n + i * FW + x; if (r.code[k] < 0) continue;
      const own = r.owner[k] - 1, isArm = own !== r.headIdx && ['upper', 'fore', 'hand'].includes(b.parts[own].kind) && (P.pose['upper' + (b.parts[own].side < 0 ? 'L' : 'R')] || P.pose['fore' + (b.parts[own].side < 0 ? 'L' : 'R')]);
      (isArm ? arms : base)[o] = r.code[k];
    }
  });
  const encF = (arr) => (x, y) => { const c = arr[y * FW * n + x]; return c < 0 ? [0, 0, 0, 0] : [c >> 8, c & 255, 0, 255]; };
  fs.writeFileSync(path.join(OUT, 'pose_base.png'), png(FW * n, FH, encF(base)));
  fs.writeFileSync(path.join(OUT, 'pose_arms.png'), png(FW * n, FH, encF(arms)));

  /* self checks */
  const checks = { monotone: {}, symmetric: 0, cells: 50 };
  for (const key of SIZE_KEYS) {
    let ok = true;
    for (const female of [false, true]) for (let f = 0; f < 5; f++) for (let m = 0; m < 5; m++) {
      const v = sizes(f, m, female)[key];
      if (f < 4 && sizes(f + 1, m, female)[key] < v) ok = false;
      if (m < 4 && sizes(f, m + 1, female)[key] < v) ok = false;
    }
    checks.monotone[key] = ok;
  }
  // left / right: the outline and class map of every cell mirror exactly below the head (light makes the tones differ)
  for (let cy = 0; cy < ROWS; cy++) for (let cx = 0; cx < COLS; cx++) {
    let same = true;
    for (let y = 34; y < CH && same; y++) for (let x = 0; x < CW; x++) {
      const a = clsA[(cy * CH + y) * AW + cx * CW + x], b = clsA[(cy * CH + y) * AW + cx * CW + (CW - 1 - x)];
      if ((a === K.INK) !== (b === K.INK) || (a === 0) !== (b === 0)) { same = false; break; }
    }
    if (same) checks.symmetric++;
  }
  const table = {};
  for (const female of [false, true]) for (const key of SIZE_KEYS) table[(female ? 'F ' : 'M ') + key] = [0, 1, 2, 3, 4].map((m) => [0, 1, 2, 3, 4].map((f) => sizes(f, m, female)[key]));
  fs.writeFileSync(path.join(OUT, 'parts.json'), JSON.stringify({ rows: Y, order: ORDER, joined: [...JOINED], partIds, table, cells: info, poses: POSES.map((p) => ({ name: p.name, cell: p.cell, pose: p.pose })), frame: { w: FW, h: FH, ox: OX, oy: OY }, checks }, null, 1));
  console.log(`parts: 50 bodies, ${Object.keys(OUTFIT_RULES).length} outfits, ${n} pose frames -> ${path.relative(ROOT, OUT).replace(/\\/g, '/')}`);
  console.log('monotone:', JSON.stringify(checks.monotone), ' mirrored outline:', checks.symmetric, '/ 50');
}

/* ---------- outfits: copied from tools/art_hd/characters.mjs (the shipped rules), fed with the PARTS classes ---------- */
const clampSh = (v) => Math.max(0, Math.min(4, v));
const OUTFIT_RULES = {
  scrapper: { t: ramp5(['#ffc36b', '#ffa033', '#c4681a']), b: ramp5(['#7a5a3c', '#5a3d28', '#3e2a1c']), f: ramp5(['#6b5a4a', '#4a3b30', '#33271f']) },
  bruiser: { t: ramp5(['#8ae6ff', '#3fd2ff', '#1f8fb8']), b: ramp5(['#2f4f8a', '#243b6b', '#182a4e']), f: ramp5(['#ffffff', '#dfe9f5', '#9fb3cc']) },
  paladin: { t: ramp5(['#e4ffa0', '#c6ff3d', '#7fa81f']), b: ramp5(['#6b8a2a', '#4d6620', '#344716']), f: ramp5(['#b4bfcc', '#7a8799', '#4d5766']) },
  cablemancer: { t: ramp5(['#4a3380', '#2e1f55', '#1a1033']), b: ramp5(['#3a2870', '#241747', '#150c2b']), f: ramp5(['#4a3380', '#241747', '#150c2b']) },
};
function outfits(clsA, toneA, AW) {
  const T = K.SHIRT, B = K.SHORTS, F = K.SHOE, X = K.SOLE_X, W = CW, H = CH;
  const TAPE = ramp5(['#f3e6b0', '#e8d9a0', '#bfae78']), SILVER = ramp5(['#e6ecf2', '#b4bfcc', '#7a8799']), BROWN = ramp5(['#a8723a', '#7a4d24', '#4f3016']), GOLD = ramp5(['#fff0a0', '#ffd447', '#c28a14']);
  const WHITE = hx('#ffffff'), VIOLET = hx('#a77bff'), VIOLET2 = hx('#724eb2'), GLOW = hx('#e4d4ff');
  const res = {};
  for (const [id, P] of Object.entries(OUTFIT_RULES)) {
    const out = new Map();
    for (let cy = 0; cy < ROWS; cy++) for (let cx = 0; cx < COLS; cx++) {
      const ox = cx * W, oy = cy * H, g = (x, y) => (x < 0 || y < 0 || x >= W || y >= H ? 0 : clsA[(oy + y) * AW + ox + x]);
      const rowRange = (y, c) => { let l = -1, r = -1; for (let x = 0; x < W; x++) if (g(x, y) === c) { if (l < 0) l = x; r = x; } return l < 0 ? null : [l, r]; };
      let ty0 = 999, ty1 = 0, by0 = 999, by1 = 0, fy0 = 999;
      for (let y = 0; y < H; y++) { if (rowRange(y, T)) { ty0 = Math.min(ty0, y); ty1 = y; } if (rowRange(y, B)) { by0 = Math.min(by0, y); by1 = y; } if (rowRange(y, F)) fy0 = Math.min(fy0, y); }
      const tr0 = rowRange(ty0, T), mid = Math.round((tr0[0] + tr0[1]) / 2), span = ty1 - ty0;
      const tr = (y) => rowRange(y, T), br = (y) => rowRange(y, B);
      const hw = (tr(ty0)[1] - tr(ty0)[0]) / 2;
      const put = (x, y, v) => out.set((oy + y) * AW + ox + x, v);
      for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
        const k = g(x, y), o = (oy + y) * AW + ox + x; if (k !== T && k !== B && k !== F && !(k === X && y >= 116)) continue;
        const s = toneA[o]; let v;
        if (k === T) {
          const r = tr(y), dl = x - r[0], dr = r[1] - x, u = x - mid, vv = y - ty0, tt = vv / span;
          v = P.t[s];
          if (id === 'scrapper') {
            const dx = (tt * 2 - 1) * (hw - 3);
            if (tt > 0.08 && tt < 0.8) { const a = Math.min(Math.abs(u - dx), Math.abs(u + dx)); if (a <= 1.5) v = a < 0.9 ? TAPE[clampSh(s)] : TAPE[clampSh(s + 1)]; }
            if (y >= ty1 - 1) v = TAPE[clampSh(s)]; else if (y === ty1 - 2) v = TAPE[clampSh(s + 2)];
            if (dl === 2 && vv % 4 < 2) v = TAPE[3];
          } else if (id === 'bruiser') {
            if ((dl >= 4 && dl <= 6) || (dr >= 4 && dr <= 6)) v = WHITE; else if (dl === 7 || dr === 7) v = hx('#9fb3cc');
            if ((vv <= 1 && Math.abs(u) <= 8) || (vv >= 2 && vv <= 3 && Math.abs(u) <= 5) || (vv === 4 && Math.abs(u) <= 2)) v = WHITE;
            if (vv === 5 && Math.abs(u) <= 3 && Math.abs(u) >= 1) v = hx('#1f8fb8');
          } else if (id === 'paladin') {
            if (dl >= 4 && dr >= 4 && vv >= 2 && y <= ty1 - 4) {
              v = SILVER[s];
              const q = (vv - 2) % 10;
              if (q === 0 || q === 1) v = SILVER[clampSh(s + 2)]; else if (q === 2) v = SILVER[clampSh(s - 1)];
              if (Math.abs(u) <= 1) v = SILVER[clampSh(s + 2)];
              if (q === 5 && (Math.abs(u) === 8 || Math.abs(u) === Math.max(12, Math.round(hw) - 8))) v = WHITE;
              if (q === 6 && (Math.abs(u) === 8 || Math.abs(u) === Math.max(12, Math.round(hw) - 8))) v = SILVER[4];
            } else if (vv <= 3 && dl >= 2) v = P.t[clampSh(s - 1)];
          } else {
            if (Math.abs(u) <= 1 || dl === 4 || dl === 5 || dr === 4 || dr === 5) v = dl <= 5 || dr <= 5 ? VIOLET2 : VIOLET;
            if (vv <= 1 && Math.abs(u) <= 6) v = GLOW;
            if (vv >= 12 && vv <= 16 && Math.abs(u) <= 4 && (Math.abs(u) === 4 || vv === 14 || vv === 12 || vv === 16) && Math.abs(u) > 1) v = GLOW;
          }
        } else if (k === B) {
          const r = br(y), dl = x - r[0], dr = r[1] - x, u = x - mid;
          v = P.b[s];
          if (id === 'scrapper' && y >= by1 - 1) v = TAPE[clampSh(s)];
          if (id === 'bruiser' && (dl === 2 || dl === 3 || dr === 2 || dr === 3)) v = WHITE;
          if (id === 'paladin' && y <= by0 + 3) v = Math.abs(u) <= 3 ? GOLD[y === by0 ? 1 : 2] : BROWN[clampSh(y === by0 ? 1 : y <= by0 + 1 ? 2 : 3)];
          if (id === 'cablemancer' && (dl === 2 || dl === 3 || dr === 2 || dr === 3)) v = VIOLET2;
          if (id === 'cablemancer' && y === by0) v = VIOLET;
        } else if (k === F) {
          v = P.f[s];
          if (id === 'scrapper' && (y === fy0 + 4 || y === fy0 + 5)) v = TAPE[clampSh(s)];
          if (id === 'paladin' && y <= fy0 + 1) v = hx('#c6ff3d');
          if (id === 'cablemancer' && y === fy0 + 2) v = VIOLET2;
          if (id === 'bruiser' && y === fy0 + 3 && x % 3 === 0) v = hx('#3fd2ff');
        } else v = P.f[3];
        put(x, y, v);
      }
    }
    res[id] = png(AW, ROWS * CH, (x, y) => { const v = out.get(y * AW + x); return v === undefined ? [0, 0, 0, 0] : [(v >> 16) & 255, (v >> 8) & 255, v & 255, 255]; });
  }
  return res;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
