// PUMPLEX lifter animation prototype: a barbell OVERHEAD PRESS seen from the front.
// Route B of docs/moodboard/animation-pipeline.md (cut-out rig + RotSprite), on the app's
// real index atlas (assets/body/index/). ES module, no packages, no DOM: the page
// (index.html) and the export script (make.mjs) share it, like tools/art/lifter_looks_draw.mjs.
//
// How a frame is made:
//  1. The body cell is read as INDEX codes (group + palette column), not colours. The outfit
//     cell (same grid) is laid on top, so whatever covers the arm moves with it.
//  2. Each arm is found by a flood fill over skin, plus the ink that only borders it. The arm is
//     lifted off the body and the torso gets a new 1 px ink edge where the arm was.
//  3. The arm is cut at the elbow into two parts (upper arm, forearm + hand). Both get a few
//     repeated rows (limb length) so the bar clears the head at lockout.
//  4. A key pose is just a bar height. Two-bone IK with a fixed grip width gives the shoulder and
//     elbow angles; each part is turned with RotSprite (Scale2x x3, nearest-neighbour rotation,
//     sample back down): hard pixels, no blending, no new colours. Parts that point up are flipped
//     vertically first, so the light stays on the left.
//  5. Clean up: a fresh 1 px ink outline round the moved arm, and the forearm's contour where it
//     crosses the upper arm.
//  6. Colours come last: skin and hair ramps per look, so every skin, hair colour, hair style and
//     beard is free. The head, hair, beard, torso, legs and outfit never move in a press.
import { CW, CH, PAD, INK, cell, STYLE, FACE, skinRamp, hairRamp, pal } from "../../../tools/art/lifter_looks_draw.mjs";

export const FW = 208, FH = 184;          // frame size (index px; 1 art px = 2 index px)
export const OX = 52, OY = 52;            // where the 104x128 body cell sits in the frame
export const OPTS = { cap: true };          // generated shoulder cap (F10): set OPTS.cap = false to turn it off
const SHRUG = 2;                          // shoulders rise this many rows near lockout
const CAP_R = 1.0;                        // the shoulder cap is a disc of this many half arm widths round the shoulder pivot
export const SEAM = 90;                         // the forearm contour crosses the upper arm only on a fold this sharp (degrees)

// ---------- codes ----------
// 0 empty · 1..512 body (1 + g<<8 | c) · 0x1000000|rgb plain colour (outfit, bar, plates)
const B = (g, c) => 1 + ((g << 8) | c);
const K_INK = B(0, 0);
const RGB = (hex) => 0x1000000 | parseInt(hex.slice(1), 16);
const isSkin = (code) => code > 256 && code <= 512;
const BAR = { ink: K_INK, hi: RGB("#c9b8e8"), base: RGB("#8672a5"), sh: RGB("#4b2a7a") };
const PLATE = { hi: RGB("#724eb2"), base: RGB("#2a1148"), sh: RGB("#1f0d36"), rim: RGB("#a77bff"), pink: RGB("#ff5fb0") };

// ---------- RotSprite ----------
function scale2x(src, w, h) {
  const out = new Int32Array(w * h * 4), W = w * 2;
  const at = (x, y) => src[Math.min(h - 1, Math.max(0, y)) * w + Math.min(w - 1, Math.max(0, x))];
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const E = at(x, y), Bq = at(x, y - 1), D = at(x - 1, y), F = at(x + 1, y), H = at(x, y + 1);
    let e0 = E, e1 = E, e2 = E, e3 = E;
    if (Bq !== H && D !== F) { e0 = D === Bq ? D : E; e1 = Bq === F ? F : E; e2 = D === H ? D : E; e3 = H === F ? F : E; }
    out[(2 * y) * W + 2 * x] = e0; out[(2 * y) * W + 2 * x + 1] = e1;
    out[(2 * y + 1) * W + 2 * x] = e2; out[(2 * y + 1) * W + 2 * x + 1] = e3;
  }
  return out;
}
// part: {w, h, px: Int32Array, pvx, pvy}. Returns [[dx, dy, code]] around the pivot.
function rotSprite(part, deg, flip) {
  let { w, h, px, pvx, pvy } = part;
  if (flip) { const f = new Int32Array(w * h); for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) f[(h - 1 - y) * w + x] = px[y * w + x]; px = f; pvy = h - 1 - pvy; }
  let g = px, gw = w, gh = h;
  for (let i = 0; i < 3; i++) { g = scale2x(g, gw, gh); gw *= 2; gh *= 2; }
  const a = deg * Math.PI / 180, ca = Math.cos(a), sa = Math.sin(a);
  const R = Math.ceil(Math.hypot(Math.max(pvx, w - pvx), Math.max(pvy, h - pvy))) + 1, out = [];
  for (let dy = -R; dy <= R; dy++) for (let dx = -R; dx <= R; dx++) {
    const sx = dx * ca + dy * sa, sy = -dx * sa + dy * ca;          // inverse rotation
    const X = Math.floor((pvx + 0.5 + sx) * 8), Y = Math.floor((pvy + 0.5 + sy) * 8);
    if (X < 0 || Y < 0 || X >= gw || Y >= gh) continue;
    const c = g[Y * gw + X]; if (c) out.push([dx, dy, c]);
  }
  return out;
}

// ---------- rig: cut one body into static body + two arm parts ----------
const RIGS = new Map();
export function rig(bodyCell, outfit = null, outfitKey = "") {
  const key = bodyCell.join(",") + "|" + outfitKey;
  if (RIGS.has(key)) return RIGS.get(key);
  const C = cell(bodyCell), [ccx, ccy] = bodyCell;
  const base = new Int32Array(CW * CH);
  for (let k = 0; k < CW * CH; k++) if (C.bg[k] >= 0) base[k] = B(C.bg[k], C.bc[k]);
  if (outfit) for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    const i = ((ccy * CH + y) * outfit.width + ccx * CW + x) * 4;
    if (outfit.data[i + 3]) base[y * CW + x] = 0x1000000 | (outfit.data[i] << 16) | (outfit.data[i + 1] << 8) | outfit.data[i + 2];
  }
  const g = (x, y) => (x < 0 || y < 0 || x >= CW || y >= CH) ? -1 : C.bg[y * CW + x];   // body group (skin = 1)
  const opaque = (x, y) => x >= 0 && y >= 0 && x < CW && y < CH && base[y * CW + x] !== 0;
  const ink = (x, y) => opaque(x, y) && base[y * CW + x] === K_INK;
  const span = (y) => { let l = -1, r = -1; for (let x = 0; x < CW; x++) if (opaque(x, y)) { if (l < 0) l = x; r = x; } return [l, r]; };
  let top = 0; while (top < CH && span(top)[0] < 0) top++;
  const headW = span(top + 5)[1] - span(top + 5)[0];
  let S = top + 8; while (S < CH - 1 && span(S)[1] - span(S)[0] < headW + 5) S++;
  // the shorts' hem: the hands end about here, the legs (skin too) start under it
  let hem = S + 6; const mx = Math.round(C.cx) - 4; while (hem < CH - 2 && g(mx, hem + 1) !== 1) hem++;

  const arms = {};
  const removed = new Uint8Array(CW * CH);
  for (const side of ["L", "R"]) {
    const dir = side === "L" ? 1 : -1, y0 = S + 8, [l, r] = span(y0);
    let x = side === "L" ? l : r; while (ink(x, y0)) x += dir;
    let cap = x; while (g(cap, y0) === 1) cap += dir;                  // first non-skin pixel inward: the torso
    const inside = (px) => side === "L" ? px < cap : px > cap;
    const mask = new Uint8Array(CW * CH);
    const flood = (sx, sy, ok) => { const stack = [[sx, sy]];
      while (stack.length) {
        const [px, py] = stack.pop(); if (px < 0 || py < 0 || px >= CW || py >= CH) continue;
        const k = py * CW + px; if (mask[k] || py < S || !inside(px) || g(px, py) !== 1 || !ok(px, py)) continue;
        mask[k] = 1; stack.push([px + 1, py], [px - 1, py], [px, py + 1], [px, py - 1]);
      } };
    flood(x, y0, (px, py) => py <= hem);
    // the hand may hang past the hem, beside the thigh (both skin): below the hem take only what
    // lies outside the leg's outer edge, measured further down where no hand reaches
    let feet = CH - 1; while (feet > 0 && span(feet)[0] < 0) feet--;
    const yk = Math.round(hem + (feet - hem) * 0.45), [kl, kr] = span(yk);
    let legEdge = side === "L" ? kl : kr; while (ink(legEdge, yk)) legEdge += dir;
    const outside = (px) => side === "L" ? px < legEdge : px > legEdge;
    for (let xx = 0; xx < CW; xx++) if (mask[hem * CW + xx] && outside(xx)) flood(xx, hem + 1, (px, py) => py > hem && py < yk && outside(px));
    // F1: trim the tail. The hem flood can take a strip of the thigh with it; delete mask rows (from the
    // bottom) that are narrower than 60% of the median arm row width.
    { const rowW = (yy) => { let n = 0; for (let xx = 0; xx < CW; xx++) if (mask[yy * CW + xx]) n++; return n; };
      const ws = []; for (let yy = S; yy < CH; yy++) { const n = rowW(yy); if (n) ws.push(n); }
      const med = ws.slice().sort((p, q) => p - q)[ws.length >> 1], minW = Math.max(2, med * 0.6);
      let yb = CH - 1; while (yb > S && rowW(yb) === 0) yb--;
      while (yb > S && rowW(yb) < minW) { for (let xx = 0; xx < CW; xx++) mask[yb * CW + xx] = 0; yb--; } }
    // F2: pick up arm skin left beside the torso. Walk from the mask toward the torso over skin; a run that
    // ends within 5 px is arm (added), a run of 6 or more is torso/neck/thigh (row left alone).
    let skipped = 0;
    for (let yy = S; yy < CH; yy++) {
      let xe = -1; for (let xx = 0; xx < CW; xx++) if (mask[yy * CW + xx]) { if (side === "L") xe = xx; else if (xe < 0) xe = xx; }
      if (xe < 0) continue;                                   // xe: the mask pixel nearest the torso in this row
      let n = 0; for (let j = 1; j <= 6; j++) { if (g(xe + dir * j, yy) !== 1) break; n++; }
      if (n < 6) for (let j = 1; j <= n; j++) mask[yy * CW + xe + dir * j] = 1; else skipped++;
    }
    // ink that touches the arm and borders nothing else opaque goes with the arm
    const inkMask = new Uint8Array(CW * CH);
    for (let py = S - 2; py < CH; py++) for (let px = 0; px < CW; px++) {
      if (!ink(px, py) || !inside(px)) continue;
      let touches = false;
      for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) { const nx = px + dx, ny = py + dy; if (nx >= 0 && ny >= 0 && nx < CW && ny < CH && mask[ny * CW + nx]) touches = true; }
      if (!touches) continue;
      const own = [[1, 0], [-1, 0], [0, 1], [0, -1]].every(([dx, dy]) => { const nx = px + dx, ny = py + dy; return !opaque(nx, ny) || ink(nx, ny) || mask[ny * CW + nx]; });
      if (own) inkMask[py * CW + px] = 1;
    }
    // geometry
    let aTop = CH, aBot = -1, minX = CW, maxX = -1;
    for (let k = 0; k < CW * CH; k++) if (mask[k]) { const yy = (k / CW) | 0, xx = k % CW; aTop = Math.min(aTop, yy); aBot = Math.max(aBot, yy); minX = Math.min(minX, xx); maxX = Math.max(maxX, xx); }
    const rowMid = (yy) => { let a = CW, b = -1; for (let xx = 0; xx < CW; xx++) if (mask[yy * CW + xx]) { a = Math.min(a, xx); b = Math.max(b, xx); } return b < 0 ? null : (a + b) / 2; };
    const width = (() => { const yy = Math.round((aTop + aBot) / 2); let n = 0; for (let xx = 0; xx < CW; xx++) if (mask[yy * CW + xx]) n++; return n; })();
    const hw = Math.max(3, Math.floor(width / 2));
    const P = { x: Math.round(rowMid(aTop + hw) ?? (minX + maxX) / 2), y: aTop + hw };
    const E = { y: Math.round(P.y + (aBot - P.y) * 0.48) }; E.x = Math.round(rowMid(E.y) ?? P.x);
    let Gy = aBot - Math.max(4, Math.round(hw * 0.8));
    if (side === "R") { const q = arms.L; P.y = q.P.y; P.x = Math.round(rowMid(P.y) ?? P.x);   // F3: the right arm uses the left arm's rows
      E.y = q.E.y; E.x = Math.round(rowMid(E.y) ?? P.x); Gy = q.Gy; }
    const gHalf = aBot - Gy;          // half the hand: used by the pose rule
    // a part: arm pixels (with the outfit over them) in rows y1..y2, pivot at pv. Rows ya..yb are resampled
    // to `len` rows (limb length): longer than the span stretches evenly, shorter drops rows evenly.
    const part = (y1, y2, pv, ya, yb, len) => {
      const x0 = minX - 1, w = maxX - minX + 3, rows = [], n = yb - ya + 1;
      for (let yy = y1; yy < ya; yy++) rows.push(yy);
      for (let j = 0; j < len; j++) rows.push(ya + Math.min(n - 1, Math.floor((j + 0.5) * n / len)));
      for (let yy = yb + 1; yy <= y2; yy++) rows.push(yy);
      const h = rows.length, px = new Int32Array(w * h);
      rows.forEach((yy, j) => { for (let xx = 0; xx < w; xx++) { const k = yy * CW + x0 + xx; if (x0 + xx >= 0 && x0 + xx < CW && mask[k]) px[j * w + xx] = base[k]; } });
      const pvRow = pv.y - y1;                               // the pivot is always above the span
      return { w, h, px, pvx: pv.x - x0, pvy: pvRow };
    };
    arms[side] = { mask, inkMask, aTop, aBot, hw, P, E, Gy, gHalf, part, width, skipped };
    for (let k = 0; k < CW * CH; k++) if (mask[k] || inkMask[k]) removed[k] = 1;
  }
  // static body: arms lifted off, a new ink edge where the torso is now exposed
  const still = base.slice();
  for (let k = 0; k < CW * CH; k++) if (removed[k]) still[k] = 0;
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    const k = y * CW + x; if (!removed[k] || still[k]) continue;
    if ([[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => { const nx = x + dx, ny = y + dy; return nx >= 0 && ny >= 0 && nx < CW && ny < CH && still[ny * CW + nx] && still[ny * CW + nx] !== K_INK && !removed[ny * CW + nx]; })) still[k] = K_INK;
  }

  // limb length: the bar must clear the head (and tall hair) at lockout. Bar heights come from the face.
  const A = arms.L, rackY = Math.max(S + 2, C.chin + 3), lockY = top - 6;
  const vt = C.vy - 3;                                      // top row of the visor (4 rows in all 50 cells)
  const Lu0 = A.E.y - A.P.y, Lf0 = A.Gy - A.E.y;
  const grip = Math.min(A.P.x + OX - 40, A.width + 2);
  const need = Math.hypot(grip, A.P.y - SHRUG - lockY) / 0.985;
  const extra = Math.max(0, Math.round(need - Lu0 - Lf0)), repU = Math.ceil(extra / 2), repF = extra - repU;
  for (const side of ["L", "R"]) {
    const a = arms[side], ups = new Map();
    a.upper = (len) => { if (!ups.has(len)) ups.set(len, a.part(a.aTop, a.E.y + a.hw, a.P, a.P.y + 1, a.E.y, len)); return ups.get(len); };
    const wr = a.Gy - a.gHalf;                              // wrist row: the hand under it keeps its size
    a.fore = a.part(a.E.y - a.hw, a.aBot, a.E, a.E.y + 1, wr, wr - a.E.y + repF);
    a.Lu0 = Lu0; a.repU = repU; a.Lf = Lf0 + repF;
    { const f = a.fore, gr = f.pvy + a.Lf; let l = -1, r = -1; for (let x = 0; x < f.w; x++) if (f.px[gr * f.w + x]) { if (l < 0) l = x; r = x; }
      a.grip = [l < 0 ? f.pvx : (l + r) / 2, gr]; }                         // the grip point in the forearm part: middle of the grip row
    a.cap = a.part(a.aTop, a.P.y + a.hw, a.P, a.P.y + 1, a.P.y + a.hw, a.hw);   // top of the arm to one width under the pivot, not stretched
    { const c = a.cap, r = CAP_R * a.hw; for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++)    // W6: only a disc round the pivot, so a turn
        if (Math.hypot(x - c.pvx, y - c.pvy) > r) c.px[y * c.w + x] = 0; }                    // barely changes its outline (no flicker)
  }
  const brow = vt - 5;
  const BY = { rack: rackY, chin: Math.min(rackY - 6, C.my + 3), brow, push: Math.round((brow + lockY) / 2), lock: lockY };
  const R = { C, still, arms, S, top, grip, lockY, rackY, extra, hem, BY, vt, cache: new Map() };
  RIGS.set(key, R);
  return R;
}

// ---------- poses ----------
// Two-bone IK for the left arm (the right one mirrors): angles measured from straight down,
// positive = outward. Elbow bends outward.
function ik(Lu, Lf, hx, hy) {
  let d = Math.hypot(hx, hy); const dn = Math.min(d, Lu + Lf - 0.01);
  const base = Math.atan2(-hx, hy);                                         // direction of the hand from straight down (outward +)
  const cosA = (Lu * Lu + dn * dn - Lf * Lf) / (2 * Lu * dn);
  const A = Math.acos(Math.max(-1, Math.min(1, cosA)));
  const tu = base - A;                                                      // shoulder: the elbow swings out and down of the hand line
  const ex = -Lu * Math.sin(tu), ey = Lu * Math.cos(tu);
  const tf = Math.atan2(-(hx - ex), hy - ey);
  return { tu: tu * 180 / Math.PI, tf: tf * 180 / Math.PI };
}

// W1 light without a flip. Every source arm is lit on its left edge. A part keeps ONE orientation all rep
// (upper arm and cap as cut, forearm always flipped, because it always points up), so its outline and outfit
// never jump. Where the turn puts the lit edge away from the light (upper left), the skin tones slide over to
// the mirrored tone pattern in quarter steps: same ramp columns, no new colours, no sudden swap.
// w = 0: as drawn; w = 1: the light pattern mirrored across the arm.
const LIGHT_BAND = 0.45;
function lightMix(side, deg, flip) {
  const r = (side === "L" ? 1 : -1) * (flip ? deg - 180 : deg) * Math.PI / 180;
  const s = (Math.cos(r) + Math.sin(r)) / Math.SQRT2;                       // lit edge (after the turn) toward the light: +1 .. -1
  // (a vertical flip keeps the left edge on the left, so the flipped forearm's lit edge is still its left edge)
  return Math.round(4 * Math.max(0, Math.min(1, (LIGHT_BAND - s) / (2 * LIGHT_BAND)))) / 4;
}
const MIXED = new WeakMap();
function relight(part, w) {
  if (!w) return part;
  let m = MIXED.get(part); if (!m) MIXED.set(part, m = new Map());
  if (m.has(w)) return m.get(w);
  const { w: W, h, px } = part, out = px.slice();
  for (let y = 0; y < h; y++) {
    let l = -1, r = -1; for (let x = 0; x < W; x++) if (isSkin(px[y * W + x])) { if (l < 0) l = x; r = x; }
    if (l < 0) continue;
    for (let x = l; x <= r; x++) {
      const a = px[y * W + x], b = px[y * W + l + r - x]; if (!isSkin(a) || !isSkin(b)) continue;
      const ca = (a - 1) & 255, cb = (b - 1) & 255;
      out[y * W + x] = B(1, Math.round(ca + w * (cb - ca)));
    }
  }
  const p = { ...part, px: out }; m.set(w, p); return p;
}
// where a point of a part (px, py in part coords) lands, relative to the pivot, once the part is flipped and turned as rotPart does
function gripOffset(part, [px, py], side, deg) {
  const sgn = side === "L" ? 1 : -1, a = sgn * (deg - 180) * Math.PI / 180;          // the forearm is always flipped
  const sx = px - part.pvx, sy = (part.h - 1 - py) - (part.h - 1 - part.pvy);
  return [sx * Math.cos(a) - sy * Math.sin(a), sx * Math.sin(a) + sy * Math.cos(a)];
}
const rotPart = (R, side, part, name, deg, flip, w = lightMix(side, deg, flip)) => {
  const sgn = side === "L" ? 1 : -1, phi = flip ? deg - 180 : deg;
  const key = side + name + Math.round(phi * 2) + "w" + w;
  if (!R.cache.has(key)) R.cache.set(key, rotSprite(relight(part, w), sgn * phi, flip));
  return R.cache.get(key);
};

// The key poses (the strip and the checks); the rep itself is TIMING below.
export const KEYS = [
  { id: "rack", label: "rack: bar on the shoulders" },
  { id: "chin", label: "drive: bar passes the chin" },
  { id: "brow", label: "sticking point: bar at the brow" },
  { id: "push", label: "press out: forearms upright" },
  { id: "lock", label: "lockout: bar over the head" },
  { id: "dip", label: "dip: knees give 1 px" },
];
// One rep at 10 fps, one entry per run of ticks: [id, ticks, opts]. id is a key, or "a>b" for an in-between
// at opts.f of the way from key a's bar row to key b's (rounded per body). opts.lag: plates 1 px late.
// Bar rows on the default body [2,2] (rack 37, chin 28, brow 10, lock -2): up 37 37 37 | dip 37 37 | 33 28 10 4 0
// -2 | -2 -2 -2, down 0 4 10 28 33 | dip 37. Steps up 4 5 [18] 6 4 2, down 2 4 6 [18] 5 4: slow-fast-slow both
// ways; [18] is the one tick that jumps past the face (the bar may never cover the visor or the mouth).
export const FPS = 10;
export const TIMING = [
  ["rack", 3], ["dip", 2],
  ["rack>chin", 1, { f: 0.22 }], ["rack>chin", 1, { f: 0.55 }], ["chin", 1], ["brow", 1], ["brow>lock", 1, { f: 0.42 }], ["brow>lock", 1, { f: 0.75 }],
  ["lock", 1, { lag: true }], ["lock", 3],
  ["lock>brow", 1, { f: 0.25 }], ["lock>brow", 1, { f: 0.58 }], ["brow", 1], ["chin", 1], ["chin>rack", 1, { f: 0.45 }], ["chin>rack", 1, { f: 0.78 }], ["dip", 1],
];
export const barRow = (R, id, f = 0) => {
  if (!id.includes(">")) return R.BY[id === "dip" ? "rack" : id];
  const [a, b] = id.split(">"); return Math.round(R.BY[a] + f * (R.BY[b] - R.BY[a]));
};
export const tickLabel = (id) => KEYS.find((k) => k.id === id)?.label ?? `in-between: ${id.replace(">", " to ")}`;

// W2 upper-arm length. The hand is fixed (grip, bar row); the forearm may lean at most TILT degrees. For each bar
// row that gives a band of upper-arm lengths; one length per body (Lc) is kept wherever the band allows it, so
// the drawn length only changes where it must (by 1 px a tick), and grows to full reach for the lockout.
const TILT = 8;
function band(R, a, by) {
  const Y = by - (a.P.y - shrug(R, by));
  let lo = Infinity, hi = -Infinity;
  for (let i = -4; i <= 4; i++) { const th = TILT * i / 4 * Math.PI / 180, L = Math.hypot(R.grip + a.Lf * Math.sin(th), Y + a.Lf * Math.cos(th)); lo = Math.min(lo, L); hi = Math.max(hi, L); }
  return [lo, hi, Math.hypot(R.grip, Y)];
}
const shrug = (R, by) => Math.round(SHRUG * Math.max(0, Math.min(1, ((R.rackY - by) / (R.rackY - R.lockY) - 0.5) * 2)));   // shoulders rise 2 px near lockout
function cruise(R) {
  if (R.Lc) return R.Lc;
  const a = R.arms.L; let mLo = 0, mHi = Infinity;
  for (let by = R.BY.rack; by >= R.BY.push; by--) { if (by < R.BY.chin && by > R.BY.brow) continue;   // rows the bar never stops on
    const [lo, hi] = band(R, a, by); mLo = Math.max(mLo, lo); mHi = Math.min(mHi, hi); }
  const LuMax = a.Lu0 + a.repU;
  R.Lc = Math.min(LuMax, Math.round(mLo <= mHi ? Math.max(mLo, Math.min(mHi, a.Lu0)) : (mLo + mHi) / 2));
  return R.Lc;
}
const clampLen = (R, a, by) => { const [lo, hi] = band(R, a, by); return Math.max(lo, Math.min(hi, cruise(R))); };
function upperLen(R, a, by) {
  const [, , D] = band(R, a, by), LuMax = a.Lu0 + a.repU;
  let L = clampLen(R, a, by);
  if (by < R.BY.brow) {                                                    // brow to lockout: grow evenly to full reach (bar steps 6 4 2 -> u^1.6 gives even length steps)
    const u = (R.BY.brow - by) / (R.BY.brow - R.BY.lock), L0 = clampLen(R, a, R.BY.brow), D1 = band(R, a, R.BY.lock)[2];
    L = Math.max(L, L0 + Math.pow(u, 1.6) * (Math.min(LuMax, D1 - a.Lf) - L0));
  }
  let Lu = Math.round(L);
  if (Lu + a.Lf < D) Lu = Math.ceil(D - a.Lf);                           // reach: the arm straightens for the lockout
  return Math.max(1, Math.min(LuMax, Lu));
}
// The rows the rep visits, rack to lockout, get their lengths together: neighbours differ by at most 2 px (4 on the
// tick that jumps past the face). Narrow grips cannot keep both the length and an upright forearm, so there the
// forearm leans a little more instead of the upper arm jumping. The reach at the lockout is never given up.
function lengthTable(R) {
  if (R.LuTable) return R.LuTable;
  const a = R.arms.L, LuMax = a.Lu0 + a.repU;
  const rows = [...new Set(TIMING.map(([id, , o = {}]) => barRow(R, id, o.f)))].sort((p, q) => q - p);
  const x = rows.map((by) => upperLen(R, a, by));
  const need = rows.map((by) => Math.min(LuMax, Math.ceil(band(R, a, by)[2] - a.Lf)));
  const lim = (i) => (rows[i] >= R.BY.chin && rows[i + 1] <= R.BY.brow) ? 4 : 2;   // step allowed between rows i and i+1
  for (let pass = 0; pass < 20; pass++) {
    let moved = false;
    for (let i = 1; i < x.length; i++) { const v = Math.max(need[i], Math.min(x[i], x[i - 1] + lim(i - 1)), x[i - 1] - lim(i - 1)); if (v !== x[i]) { x[i] = v; moved = true; } }
    for (let i = x.length - 2; i >= 0; i--) { const v = Math.max(need[i], Math.min(x[i], x[i + 1] + lim(i)), x[i + 1] - lim(i)); if (v !== x[i]) { x[i] = v; moved = true; } }
    if (!moved) break;
  }
  R.LuTable = new Map(rows.map((by, i) => [by, Math.min(LuMax, x[i])]));
  // the light mix of the upper arm and the cap, per side, over the same rows: a quarter step at most between
  // neighbouring rows (half a step past the face), so the light pattern slides over gently
  R.WTable = new Map(rows.map((by) => [by, {}]));
  for (const side of ["L", "R"]) for (const [name, k] of [["upper", 1], ["cap", 0.5]]) {
    const w = rows.map((by, i) => { const Py = a.P.y - shrug(R, by); return lightMix(side, k * ik(R.LuTable.get(by), a.Lf, -R.grip, by - Py).tu, false); });
    for (let pass = 0; pass < 20; pass++) { let moved = false;
      for (const [i, j] of [...w.keys()].slice(1).map((i) => [i, i - 1]).concat([...w.keys()].slice(0, -1).reverse().map((i) => [i, i + 1]))) {
        const l = lim(Math.min(i, j)) / 8, v = Math.max(w[j] - l, Math.min(w[j] + l, w[i])); if (v !== w[i]) { w[i] = v; moved = true; } }
      if (!moved) break; }
    rows.forEach((by, i) => { R.WTable.get(by)[side + name] = w[i]; });
  }
  return R.LuTable;
}

// A key pose (for the strip and the checks).
export function pose(R, keyId0, lag = false) {
  const dip = keyId0 === "dip";
  return poseAt(R, barRow(R, keyId0), { dip, lag });
}
// Every tick of one rep: [{id, P}].
export function ticks(R) {
  return TIMING.flatMap(([id, n, o = {}]) => { const P = poseAt(R, barRow(R, id, o.f), { dip: id === "dip", lag: !!o.lag }); return Array.from({ length: n }, () => ({ id, P })); });
}

// A pose at bar row `by` (cell coords): the arms layer (frame coords, codes) and the bar.
export function poseAt(R, by, { dip = false, lag = false } = {}) {
  const key = `${by}|${dip}|${lag}|${OPTS.cap}`;
  if (R.poses?.has(key)) return R.poses.get(key);
  const out = new Map(), hands = [], layers = [], sh = shrug(R, by);
  for (const side of ["L", "R"]) {
    const a = R.arms[side], sgn = side === "L" ? 1 : -1, Py = a.P.y - sh;
    const Lu = lengthTable(R).get(by) ?? upperLen(R, R.arms.L, by), hyr = by - Py;                     // the left arm's numbers for both: mirrored by construction
    const { tu, tf } = ik(Lu, a.Lf, -R.grip, hyr);
    const hx = a.P.x - sgn * R.grip, hy = by;                               // the hand is exact: the grip never slides
    const [gx, gy] = gripOffset(a.fore, a.grip, side, tf);                  // W4: the forearm is placed so its grip point lands on the hand
    const ex = hx - Math.round(gx), ey = hy - Math.round(gy);
    hands.push([hx + OX, hy + OY]);
    const wt = R.WTable?.get(by) || {}, wU = wt[side + "upper"] ?? lightMix(side, tu, false);
    let up = rotPart(R, side, a.upper(Lu), "upper" + Lu, tu, false, wU);
    if (OPTS.cap) up = up.concat(rotPart(R, side, a.cap, "cap", tu * 0.5, false, wt[side + "cap"] ?? lightMix(side, tu * 0.5, false)));   // F10: a round ball at the shoulder, drawn after the upper arm
    const fo = rotPart(R, side, a.fore, "fore", tf, true);
    layers.push({ gripAt: [ex + gx - hx, ey + gy - hy], Lu, sh, w: wU, nUp: up.length, nFo: fo.length, foTop: ey + OY + Math.min(...fo.map((q) => q[1])), up: up.map(([dx, dy, c]) => [a.P.x + dx + OX, a.P.y + dy - sh + OY, c]), fo: fo.map(([dx, dy, c]) => [ex + dx + OX, ey + dy + OY, c]), elbow: [ex + OX, ey + OY], hw: a.hw, tu, tf, bend: Math.abs(((tf - tu + 540) % 360) - 180) });
  }
  // arms layer: upper arms, then forearms; forearm contour drawn across the upper arm away from the elbow
  const id = (x, y) => y * FW + x, part = new Map();
  for (const L of layers) for (const [x, y, c] of L.up) { out.set(id(x, y), c); part.set(id(x, y), 1); }
  for (const L of layers) for (const [x, y, c] of L.fo) { out.set(id(x, y), c); part.set(id(x, y), 2); }
  const ink = new Map();
  for (const L of layers) if (L.bend >= SEAM) for (const [x, y] of L.fo) for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
    const n = id(x + dx, y + dy);
    if (part.get(n) === 1 && Math.hypot(x + dx - L.elbow[0], y + dy - L.elbow[1]) > L.hw + 1.5) ink.set(n, K_INK);
  }
  // F7: no stray single pixels in the contour
  for (const [k] of [...out]) { const x = k % FW, y = (k / FW) | 0;
    if (![[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => out.has(id(x + dx, y + dy)))) out.delete(k); }
  // W7: RotSprite leaves 1-2 px spurs and crumbs on the ragged arm edge that come and go between nearby angles
  // (boiling). Trim spur tips (one arm neighbour) twice, then drop crumbs of 6 px or less cut off from the arm.
  const N4 = [1, -1, FW, -FW];
  for (let pass = 0; pass < 2; pass++) for (const [k] of [...out]) if (N4.filter((d) => out.has(k + d)).length <= 1) out.delete(k);
  { const seen = new Set();
    for (const [k] of out) { if (seen.has(k)) continue; const comp = [k], st = [k]; seen.add(k);
      while (st.length) { const q = st.pop(); for (const d of N4) if (out.has(q + d) && !seen.has(q + d)) { seen.add(q + d); st.push(q + d); comp.push(q + d); } }
      if (comp.length <= 6) for (const q of comp) out.delete(q); } }
  // outer outline round the whole moved arm
  for (const [k] of out) { const x = k % FW, y = (k / FW) | 0;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const n = id(x + dx, y + dy); if (!out.has(n)) ink.set(n, K_INK); } }
  for (const [k, c] of ink) out.set(k, c);
  // W7: a skin or outfit pixel boxed in by ink on all four sides (left over where the seam crosses the elbow) turns to ink
  for (const [k, c] of [...out]) if (c !== K_INK && !N4.some((d) => out.has(k + d) && out.get(k + d) !== K_INK)) out.set(k, K_INK);
  const barY = Math.round((hands[0][1] + hands[1][1]) / 2);
  const P = { dip, strain: by <= R.BY.brow && by >= R.BY.push, arms: out, barY, hands, lag, angles: layers.map((L) => [Math.round(L.tu), Math.round(L.tf)]),
    dbg: layers.map((L) => ({ gripAt: L.gripAt, foTop: L.foTop, Lu: L.Lu, sh: L.sh, w: L.w, flipU: false, nUp: L.nUp, nFo: L.nFo, elbow: L.elbow, tu: L.tu, tf: L.tf, bend: L.bend })) };
  (R.poses ||= new Map()).set(key, P);
  return P;
}

// ---------- the bar ----------
function drawBar(put, hands, by, lag) {
  const xl = hands[0][0], xr = hands[1][0], x0 = xl - 36, x1 = xr + 36, py = by + (lag ? 1 : 0);
  for (let x = x0; x <= x1; x++) { put(x, by - 2, BAR.ink); put(x, by - 1, BAR.hi); put(x, by, BAR.base); put(x, by + 1, BAR.base); put(x, by + 2, BAR.sh); put(x, by + 3, BAR.ink); }
  for (let y = by - 2; y <= by + 3; y++) { put(x0 - 1, y, BAR.ink); put(x1 + 1, y, BAR.ink); }
  const box = (xa, w, h, fill) => {                                  // a plate seen edge-on
    const ya = py - (h >> 1);
    for (let y = ya; y < ya + h; y++) for (let x = xa; x < xa + w; x++) {
      const edge = x === xa || x === xa + w - 1 || y === ya || y === ya + h - 1;
      put(x, y, edge ? BAR.ink : fill(x - xa, y - ya, w, h));
    }
  };
  const plate = (u, v, w, h) => v === 1 ? PLATE.rim : u === 1 ? PLATE.hi : u === w - 2 ? PLATE.sh : v === h - 2 ? PLATE.sh : PLATE.base;
  const collar = (u, v, w, h) => u === 1 ? BAR.hi : u === w - 2 ? BAR.sh : BAR.base;
  for (const [xa, s] of [[xl - 14, -1], [xr + 14, 1]]) {
    box(s < 0 ? xa - 3 : xa, 4, 11, collar);                            // collar
    box(s < 0 ? xa - 12 : xa + 3, 10, 42, plate);                        // big plate
    box(s < 0 ? xa - 18 : xa + 12, 7, 30, plate);                        // small plate
  }
}

// ---------- colour ----------
// look: {skin, hair, style, facial} as in lifter-looks; v: colour version ("A")
export function render(R, P, look, v = "A") {
  const sk = skinRamp(v, look.skin), hr = hairRamp(v, look.hair), PAL = pal();
  const img = new Uint8ClampedArray(FW * FH * 4);
  const col = (code) => {
    if (code >= 0x1000000) return [(code >> 16) & 255, (code >> 8) & 255, code & 255];
    const gc = code - 1, g = gc >> 8, c = gc & 255;
    if (g === 1) return sk[c] || sk[sk.length - 1];
    if (code === K_INK) return INK;
    return [PAL.data[c * 4], PAL.data[c * 4 + 1], PAL.data[c * 4 + 2]];
  };
  const putRGB = (x, y, rgb) => { if (x < 0 || y < 0 || x >= FW || y >= FH) return; const i = (y * FW + x) * 4; img[i] = rgb[0]; img[i + 1] = rgb[1]; img[i + 2] = rgb[2]; img[i + 3] = 255; };
  const put = (x, y, code) => putRGB(x, y, col(code));
  const under = (x, y) => { const i = (y * FW + x) * 4; return [img[i], img[i + 1], img[i + 2]]; };
  const C = R.C;
  const hairMap = STYLE[look.style](C);
  const layer = (mp, behind) => { for (const [k, p] of mp) { if (!!p.behind !== behind) continue;
    const x = ((k % CW) + CW) % CW, y = Math.floor(k / CW);
    if (behind && k >= 0 && k < CW * CH && R.still[k]) continue;
    const X = x + OX, Y = y + OY;
    if (p.mix) { const a = under(X, Y), b = hr[p.mix[0]], w = p.mix[1]; putRGB(X, Y, a.map((q, j) => Math.round(q * (1 - w) + b[j] * w))); continue; }
    putRGB(X, Y, p.ink ? INK : p.col ? p.col : hr[p.t]); } };
  const barBehind = P.barY - OY + 3 < R.top;               // the whole bar is above the skull: hair goes in front of it
  if (barBehind) drawBar(put, P.hands, P.barY, P.lag);
  layer(hairMap, true);                                                       // hair behind the body
  for (let k = 0; k < CW * CH; k++) if (R.still[k]) put(k % CW + OX, ((k / CW) | 0) + OY, R.still[k]);
  layer(FACE[look.facial](C), false);
  layer(hairMap, false);
  if (!barBehind) drawBar(put, P.hands, P.barY, P.lag);
  for (const [k, c] of P.arms) put(k % FW, (k / FW) | 0, c);
  // F9: strain mouth: two pixels under the mouth corners turn them down (the mouth's own colour)
  if (P.strain) for (const x of [C.mx0 - 1, C.mx1 + 1]) putRGB(x + OX, C.my + 1 + OY, [0x2a, 0x0e, 0x1f]);
  if (P.dip) { const cut = OY + R.hem + 3; img.copyWithin(FW * 4, 0, (cut - 1) * FW * 4); img.fill(0, 0, FW * 4); }   // the body above the thigh drops 1 px
  return img;
}

// The untouched app lifter (arms down) in the same frame, for comparison.
export function renderStill(bodyCell, look, outfit = null, v = "A") {
  const C = cell(bodyCell), sk = skinRamp(v, look.skin), hr = hairRamp(v, look.hair), PAL = pal();
  const img = new Uint8ClampedArray(FW * FH * 4);
  const putRGB = (x, y, rgb) => { if (x < 0 || y < 0 || x >= FW || y >= FH) return; const i = (y * FW + x) * 4; img[i] = rgb[0]; img[i + 1] = rgb[1]; img[i + 2] = rgb[2]; img[i + 3] = 255; };
  for (let k = 0; k < CW * CH; k++) { const gg = C.bg[k]; if (gg < 0) continue; const q = C.bc[k] * 4;
    putRGB(k % CW + OX, ((k / CW) | 0) + OY, gg === 1 ? sk[C.bc[k]] : [PAL.data[q], PAL.data[q + 1], PAL.data[q + 2]]); }
  if (outfit) { const [cx, cy] = bodyCell; for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) { const i = ((cy * CH + y) * outfit.width + cx * CW + x) * 4; if (outfit.data[i + 3]) putRGB(x + OX, y + OY, [outfit.data[i], outfit.data[i + 1], outfit.data[i + 2]]); } }
  const under = (x, y) => { const i = (y * FW + x) * 4; return [img[i], img[i + 1], img[i + 2]]; };
  const hairMap = STYLE[look.style](C);
  const layer = (mp, behind) => { for (const [k, p] of mp) { if (!!p.behind !== behind) continue;
    const x = ((k % CW) + CW) % CW, y = Math.floor(k / CW);
    if (behind && k >= 0 && k < CW * CH && C.bg[k] >= 0) continue;
    if (p.mix) { const a = under(x + OX, y + OY), b = hr[p.mix[0]], w = p.mix[1]; putRGB(x + OX, y + OY, a.map((q, j) => Math.round(q * (1 - w) + b[j] * w))); continue; }
    putRGB(x + OX, y + OY, p.ink ? INK : p.col ? p.col : hr[p.t]); } };
  layer(hairMap, true); layer(FACE[look.facial](C), false); layer(hairMap, false);
  return img;
}

// All frames of one rep for one body + look: frames [{img, key, ticks, lag, label}] (one per TIMING entry), keys [{id, label, img}]
export function rep(bodyCell, look, outfit = null, outfitKey = "") {
  const R = rig(bodyCell, outfit, outfitKey), imgs = new Map();
  const draw = (P) => { if (!imgs.has(P)) imgs.set(P, render(R, P, look)); return imgs.get(P); };
  const frames = TIMING.map(([id, ticks, o = {}]) => {
    const P = poseAt(R, barRow(R, id, o.f), { dip: id === "dip", lag: !!o.lag });
    return { img: draw(P), key: id, ticks, lag: !!o.lag, label: tickLabel(id) };
  });
  return { R, frames, keys: KEYS.map((q) => ({ ...q, img: draw(pose(R, q.id)) })) };
}
