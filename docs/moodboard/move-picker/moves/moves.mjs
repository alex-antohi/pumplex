// MOCKUP: all 23 move icons, DRESSED lifter, in the style of the gear-rack tool icons
// (tools/art_hd/icons_fix2.mjs): small primitives on a grid, then a 1-px ink outline,
// 3 shades per colour, shared grey metal, light from the top left.
// One lifter model for every move: skin, brown hair, a tank top in the zone colour,
// dark brown shorts, dark shoes. Each pose is written once in 24-grid units and drawn at 24 and 32.
// Writes <id>.png (24x24), <id>-32.png (32x32) and preview.png into this folder.
// Run: node docs/moodboard/move-picker/moves/moves.mjs
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { png } from '../../../../tools/moodboard/png.mjs';
const OUT = path.dirname(fileURLToPath(import.meta.url));
const hex = (s) => [1, 3, 5].map(i => parseInt(s.slice(i, i + 2), 16));
const INK = hex('#1a0b3b');
const METAL = { W: hex('#e4e8f2'), G: hex('#a2abc2'), D: hex('#626b88') };
const WOOD = { a: hex('#d99a55'), b: hex('#a8692f'), c: hex('#6d4120') };
// zone ramps (light, mid, dark). orange, sky, violet, pink are the rack's ACC ramps.
// lime: darker than the app lime so a lime tank still shows on a lime picked tile.
// grey (CORE): a white tank would vanish on a white window, so a light lavender grey.
const ACC = {
  orange: [hex('#ffc24a'), hex('#ff8a00'), hex('#b34d00')],
  sky: [hex('#8fe3ff'), hex('#00a8e8'), hex('#005e9e')],
  violet: [hex('#b78cff'), hex('#7b2cff'), hex('#4310a8')],
  pink: [hex('#ff9fcf'), hex('#ff2e93'), hex('#a3125c')],
  lime: [hex('#d6ff5c'), hex('#86c400'), hex('#4a7a00')],
  grey: [hex('#ffffff'), hex('#d4d0e2'), hex('#938eab')],
};
const MET = [METAL.W, METAL.G, METAL.D];
const SKIN = [hex('#ffe0c2'), hex('#f0aa7a'), hex('#b0694a')];
const SKIN_FAR = [hex('#e39a6c'), hex('#c47a55'), hex('#8a4a33')];
const HAIR = hex('#5a3420');
const PLATE = [hex('#7c86a6'), hex('#4a5270'), hex('#2c3150')];
const PAD = [hex('#5a4a86'), hex('#3d2f66'), hex('#2a1f4a')];
const SHORTS = [hex('#7a5a42'), hex('#523828'), hex('#33221a')];
const MAT = [hex('#8a7cc0'), hex('#5d4f95'), hex('#3d3070')];

class Cv {
  constructor(n, accent, B) { this.B = B; this.n = n; this.k = n / 24; this.p = Array.from({ length: n }, () => Array(n).fill(null)); this.acc = accent; }
  col(c) {
    if (Array.isArray(c)) return c;
    if (c === 'h') return this.acc[0]; if (c === 'm') return this.acc[1]; if (c === 'l') return this.acc[2];
    if (c === 'k') return INK; if (c === 'w') return [255, 255, 255];
    return METAL[c] || WOOD[c];
  }
  set(x, y, c) { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < this.n && y < this.n) this.p[y][x] = c === null ? null : this.col(c); }
  get(x, y) { return this.p[y]?.[x] ?? null; }
  // ---- shape fill. test(u, v) is asked in 24-grid units at each pixel centre.
  // Shading by edges: pixels with an empty top/left neighbour (inside the shape) are light,
  // with an empty bottom/right neighbour dark, the rest mid. ink: draw a 1-px ink line where
  // the shape meets something already painted, so overlapping parts stay readable.
  shape(test, cs, ink = true) {
    const n = this.n, k = this.k, M = Array.from({ length: n }, (_, y) => Array.from({ length: n }, (_, x) => test((x + 0.5) / k, (y + 0.5) / k)));
    const ins = (x, y) => x >= 0 && y >= 0 && x < n && y < n && M[y][x];
    if (ink) for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) if (!M[y][x] && this.p[y][x] && this.p[y][x] !== INK) {
      if (ins(x + 1, y) || ins(x - 1, y) || ins(x, y + 1) || ins(x, y - 1)) this.p[y][x] = INK;
    }
    for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) if (M[y][x]) {
      const tl = !ins(x - 1, y) || !ins(x, y - 1), br = !ins(x + 1, y) || !ins(x, y + 1);
      this.p[y][x] = this.col(tl && !br ? cs[0] : br && !tl ? cs[2] : cs[1]);
    }
  }
  // capsule (thick limb) from a to b, thickness th, in 24-grid units
  cap(x0, y0, x1, y1, th, cs, ink = true) {
    const r = th / 2;
    this.shape((u, v) => {
      const dx = x1 - x0, dy = y1 - y0, L = dx * dx + dy * dy;
      const t = L ? Math.max(0, Math.min(1, ((u - x0) * dx + (v - y0) * dy) / L)) : 0;
      return Math.hypot(u - x0 - t * dx, v - y0 - t * dy) <= r;
    }, cs, ink);
  }
  // chain of capsules through points
  limb(pts, th, cs, ink = true) {
    const r = th / 2;
    this.shape((u, v) => {
      for (let i = 0; i < pts.length - 1; i++) {
        const [x0, y0] = pts[i], [x1, y1] = pts[i + 1], dx = x1 - x0, dy = y1 - y0, L = dx * dx + dy * dy;
        const t = L ? Math.max(0, Math.min(1, ((u - x0) * dx + (v - y0) * dy) / L)) : 0;
        if (Math.hypot(u - x0 - t * dx, v - y0 - t * dy) <= r) return true;
      }
      return false;
    }, cs, ink);
  }
  box(x0, y0, x1, y1, cs, ink = true) { this.shape((u, v) => u >= x0 && u <= x1 && v >= y0 && v <= y1, cs, ink); }
  poly(pts, cs, ink = true) {
    this.shape((x, y) => { let s = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [xi, yi] = pts[i], [xj, yj] = pts[j]; if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) s = !s; } return s; }, cs, ink);
  }
  // round disc with directional light (like icons_fix2 disc), 24-grid units
  disc(cx, cy, r, cs, ink = true) {
    const k = this.k;
    this.shape((u, v) => Math.hypot(u - cx, v - cy) <= r, [null, null, null], ink);
    for (let y = 0; y < this.n; y++) for (let x = 0; x < this.n; x++) {
      const u = (x + 0.5) / k, v = (y + 0.5) / k, dx = (u - cx) / r, dy = (v - cy) / r;
      if (dx * dx + dy * dy > 1) continue;
      const l = -dx * 0.6 - dy * 0.8;
      this.p[y][x] = this.col(l > 0.38 ? cs[0] : l < -0.3 ? cs[2] : cs[1]);
    }
  }
  // a head: skin disc with hair on one side. face: 'r' (side view facing right), 'f' (front), 'b' (back)
  head(cx, cy, face, r = 2.65) {
    this.disc(cx, cy, r, this.B.body);
    if (!this.B.hair) return;
    const k = this.k;
    for (let y = 0; y < this.n; y++) for (let x = 0; x < this.n; x++) {
      const u = (x + 0.5) / k, v = (y + 0.5) / k;
      if (Math.hypot(u - cx, v - cy) > r) continue;
      const hair = face === 'r' ? (v < cy - 0.9 || (u < cx - 0.6 && v < cy + 1.2))
        : face === 'b' ? v < cy + 1.0
        : face === 'u' ? (u > cx + 0.9 || (v > cy + 0.6 && u > cx - 1.2))
        : v < cy - 1.1;
      if (hair) this.p[y][x] = this.B.hair;
    }
  }
  // dumbbell lying flat (handle across the picture): two dark heads and a metal handle
  dbH(cx, cy, w = 7, h = 4) {
    this.box(cx - w / 2 + 1.6, cy - 0.6, cx + w / 2 - 1.6, cy + 0.6, MET);
    this.box(cx - w / 2, cy - h / 2, cx - w / 2 + 1.9, cy + h / 2, PLATE);
    this.box(cx + w / 2 - 1.9, cy - h / 2, cx + w / 2, cy + h / 2, PLATE);
  }
  // dumbbell standing up (handle runs top to bottom)
  dbV(cx, cy, h = 7, w = 4) {
    this.box(cx - 0.6, cy - h / 2 + 1.6, cx + 0.6, cy + h / 2 - 1.6, MET);
    this.box(cx - w / 2, cy - h / 2, cx + w / 2, cy - h / 2 + 1.9, PLATE);
    this.box(cx - w / 2, cy + h / 2 - 1.9, cx + w / 2, cy + h / 2, PLATE);
  }
  // barbell plate seen from the side: dark disc, light rim, metal hub
  plate(cx, cy, r) {
    this.disc(cx, cy, r, PLATE);
    this.disc(cx, cy, Math.max(1.1, r * 0.28), MET, false);
  }
  outline() {
    const q = this.p.map(r => r.slice());
    for (let y = 0; y < this.n; y++) for (let x = 0; x < this.n; x++) if (!this.p[y][x]) {
      for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (this.p[y + b]?.[x + a]) { q[y][x] = INK; break; }
    }
    this.p = q;
  }
}


// ---------- the lifter kit ----------
// 24-grid units; pixel i covers [i, i+1). Standing lifter: head r 2.65 (1/4 of height), torso ~1/3, legs ~40%.
// Shoes are cream with a dark sole, small, so they never read as metal weights.
const B = { body: SKIN, far: SKIN_FAR, shorts: SHORTS, hair: HAIR };
const ARM = 2.6, LEG = 3.2;
const SHOE = [hex('#fffaf0'), hex('#f0e4c8'), hex('#bfae86')];
const SOLE = [hex('#5a4a44'), hex('#3a2a28'), hex('#2a1a1a')];
const shoeS = (c, x, y, dir) => {   // side view; x = ankle
  const x0 = dir > 0 ? x - 1.2 : x - 2.4, x1 = dir > 0 ? x + 2.4 : x + 1.2;
  c.box(x0, y, x1, y + 1.9, SHOE); c.box(x0, y + 1.3, x1, y + 1.9, SOLE, false);
};
const shoeR = (c, x, y = 21) => shoeS(c, x, y, 1);
const shoeL = (c, x, y = 21) => shoeS(c, x, y, -1);
const shoeF = (c, x, y = 21) => { c.box(x - 1.7, y, x + 1.7, y + 1.9, SHOE); c.box(x - 1.7, y + 1.3, x + 1.7, y + 1.9, SOLE, false); };
const mat = (c) => c.box(0.6, 21.4, 23.4, 22.9, MAT);
const bench = (c, x0, x1, y = 13.4, legs = true) => {
  if (legs) { c.box(x0 + 2.4, y + 2, x0 + 3.6, 22.9, MET); c.box(x1 - 3.6, y + 2, x1 - 2.4, 22.9, MET); }
  c.box(x0, y, x1, y + 2.2, PAD);
};
// front view: skin shoulder band, zone tank to the waist, dark shorts under it
const torsoFront = (c, T, cx, y0 = 6.4, y1 = 13, hw = 4.1) => {
  c.poly([[cx - hw, y0], [cx + hw, y0], [cx + hw - 0.5, y1], [cx - hw + 0.5, y1]], B.body);
  c.poly([[cx - hw + 0.5, y0 + 0.7], [cx + hw - 0.5, y0 + 0.7], [cx + hw - 0.4, y1], [cx - hw + 0.4, y1]], T, false);
  c.box(cx - hw + 0.5, y1 - 0.3, cx + hw - 0.5, y1 + 1.7, B.shorts);
};
const legsFront = (c, cx, hipY = 13.4, footY = 21) => {
  for (const s of [-1, 1]) { c.limb([[cx + s * 2, hipY], [cx + s * 2.2, footY + 0.3]], LEG, B.body); shoeF(c, cx + s * 2.2, footY); }
};

const POSE = {};
const ZONE = {};
const def = (id, zone, draw) => { POSE[id] = draw; ZONE[id] = zone; };

// ===== CHEST (pink) =====
def('bench', 'pink', (c, T) => {
  bench(c, 2.4, 21.4);
  c.box(4, 10.2, 8.8, 13.4, B.shorts);
  c.limb([[5.6, 11.6], [2.6, 12.6], [2.4, 19.8]], LEG, B.body); shoeL(c, 3.6, 21);
  c.cap(8.4, 11.6, 16.4, 11.6, 3.8, T);
  c.head(19.4, 11, 'u');
  c.cap(14.4, 10.8, 14.4, 3.8, ARM, B.body);
  c.box(10.4, 2.4, 18.4, 3.6, MET);
  c.plate(14.4, 3, 2.7);
});
// FLY: the BENCH scene (same bench, same lying body), but two dumbbells held up apart in a wide V,
// elbows softly bent outward. Far arm in the far skin tone, tucked behind the torso at the shoulder.
def('fly', 'pink', (c, T) => {
  bench(c, 2.4, 21.4);
  c.limb([[14, 11], [11.2, 8.2], [9.4, 4.4]], ARM, B.far);
  c.box(4, 10.2, 8.8, 13.4, B.shorts);
  c.limb([[5.6, 11.6], [2.6, 12.6], [2.4, 19.8]], LEG, B.body); shoeL(c, 3.6, 21);
  c.cap(8.4, 11.6, 16.4, 11.6, 3.8, T);
  c.head(19.4, 11, 'u');
  c.limb([[15, 10.8], [18, 8.2], [19.8, 4.4]], ARM, B.body);
  c.dbH(9.4, 3.4, 6, 3.4); c.dbH(19.8, 3.4, 6, 3.4);
});
def('push-up', 'pink', (c, T) => {
  mat(c);
  c.limb([[3.6, 18.4], [10, 13.6]], LEG, B.body); shoeS(c, 3.2, 18.9, -1);
  c.cap(7.8, 14.8, 10.6, 12.8, 4.2, B.shorts);
  c.cap(11, 12.6, 16.8, 9.8, 4.6, T);
  c.head(20, 7, 'r');
  c.cap(17, 10.6, 17, 20, ARM, B.body);
  c.box(15.8, 19.6, 19, 21.2, B.body);
});
// DIP: front view, top position. The two parallel bars seen end-on (round bar ends on posts) beside the hips,
// arms straight down onto them, knees bent with the feet tucked behind, white space down to the floor.
def('dip', 'pink', (c, T) => {
  const cx = 11.5;
  for (const x of [5.2, 17.8]) { c.box(x - 0.7, 12.8, x + 0.7, 22.9, MET); c.box(x - 1.8, 21.9, x + 1.8, 22.9, MET); c.disc(x, 12.6, 1.6, MET); }
  shoeF(c, 9.4, 16.8); shoeF(c, 13.6, 16.8);
  for (const s of [-1, 1]) c.limb([[cx + s * 1.6, 14.4], [cx + s * 2, 16.4]], LEG, B.body);
  torsoFront(c, T, cx, 6.4, 12.6, 3.7);
  c.limb([[cx - 4.0, 7.4], [5.4, 12.2]], ARM, B.body); c.limb([[cx + 4.0, 7.4], [17.6, 12.2]], ARM, B.body);
  c.disc(5.2, 11.9, 1.3, B.body); c.disc(17.8, 11.9, 1.3, B.body);
  c.head(cx, 3.4, 'f');
});
def('pullover', 'pink', (c, T) => {
  bench(c, 1, 17.6);
  c.box(2.4, 10.2, 6.8, 13.4, B.shorts);
  c.limb([[3.6, 11.6], [1.6, 12.6], [1.6, 19.8]], LEG, B.body); shoeL(c, 2.8, 21);
  c.cap(6.4, 11.6, 13.6, 11.6, 3.8, T);
  c.head(16, 11, 'u');
  c.limb([[12.4, 10.4], [16.6, 8.8], [21, 11.6]], ARM, B.body);
  c.dbV(21, 13.6, 6.8, 3.8);
});

// ===== ARMS (sky) =====
def('curl', 'sky', (c, T) => {
  const cx = 10.6;
  legsFront(c, cx); torsoFront(c, T, cx); c.head(cx, 3.6, 'f');
  c.limb([[cx - 4.6, 7.6], [cx - 4.8, 11.8], [cx - 4.8, 15.6]], ARM, B.body);
  c.dbV(cx - 4.8, 17.2, 5.4, 3.2);
  c.limb([[cx + 4.6, 7.6], [cx + 5.2, 12], [cx + 3.8, 8.6]], ARM, B.body);
  c.dbV(cx + 4.0, 6.6, 5, 3.2);
});
def('wrist-curl', 'sky', (c, T) => {
  c.box(3.6, 16.6, 4.8, 22.9, MET); c.box(9.6, 16.6, 10.8, 22.9, MET);
  c.box(1.6, 14.8, 12, 16.8, PAD);
  c.limb([[6.6, 13.4], [14.2, 13.4], [14.6, 20.6]], LEG, B.body); shoeR(c, 14.6, 21);
  c.cap(5.8, 12.8, 8.4, 13, 4, B.shorts);
  c.cap(7.4, 11.6, 10.2, 7.4, 5.4, T);
  c.head(12.2, 4.2, 'r');
  c.limb([[10.2, 8.6], [11, 11.4], [16, 11.2]], 2.4, B.body);
  c.dbV(17.4, 9.4, 5, 2.8);
});
// EXTENSION: side view facing right; upper arm vertical behind the head, forearm folded down behind, dumbbell behind the back.
def('extension', 'sky', (c, T) => {
  c.limb([[12, 14.4], [12.2, 17.8], [12, 21.2]], LEG, B.body); shoeR(c, 12, 21);
  c.cap(12, 12.6, 12, 14.8, 5.2, B.shorts);
  c.limb([[11.4, 7.8], [8.8, 3.4], [6.4, 7.4]], 2.4, B.far);
  c.dbV(5.4, 9.4, 5, 3.2);
  c.cap(12, 8.6, 12, 13.2, 5.6, T);
  c.head(13.2, 4.4, 'r');
  c.limb([[9.8, 8.6], [9, 1.6]], ARM, B.body);
  c.limb([[9, 2.2], [7.2, 6]], 2.4, B.body);
  c.dbV(6.8, 8.6, 5, 3.2);
});
def('pushdown', 'sky', (c, T) => {
  c.box(20.2, 1, 22.6, 22.9, MET);
  c.disc(18.4, 2.8, 1.8, MET);
  c.box(17.6, 3.6, 18.4, 13.8, METAL.D, false);
  c.limb([[10.4, 14.4], [10.8, 18], [10.6, 21.2]], LEG, B.body); shoeR(c, 10.6, 21);
  c.cap(10.2, 12.6, 10.4, 14.8, 5.2, B.shorts);
  c.cap(10.4, 8.2, 10.2, 13, 5.6, T);
  c.head(11.8, 3.8, 'r');
  c.limb([[12.8, 8.8], [13, 12.8], [16.4, 14.8]], 2.4, B.body);
  c.box(14.8, 13.8, 19.8, 15.2, MET);
});
// KICKBACK: bent over, upper arm along the back, forearm kicked back; the other hand on the knee.
def('kickback', 'sky', (c, T) => {
  c.limb([[8.2, 13], [11.4, 17], [9.8, 21.2]], LEG, B.body); shoeR(c, 9.8, 21);
  c.limb([[15.4, 11], [12.4, 15.6]], 2.4, B.far);
  c.cap(7.2, 12.2, 9.6, 13.4, 4.8, B.shorts);
  c.cap(8.6, 12, 16.2, 9.6, 5.4, T);
  c.head(19.8, 8.2, 'r');
  c.limb([[15.4, 8.6], [10.6, 7.6], [4.8, 7.8]], 2.2, B.body);
  c.dbV(3.2, 8, 5.4, 3.2);
});

// ===== BACK (violet) =====
def('row', 'violet', (c, T) => {
  c.limb([[4.6, 12.6], [7.8, 16.6], [6.2, 21.2]], LEG, B.body); shoeR(c, 6.2, 21);
  c.cap(3.6, 11.8, 6.4, 12.8, 4.8, B.shorts);
  c.cap(5.2, 11.4, 15, 9.6, 5.4, T);
  c.head(19, 9, 'r');
  c.limb([[14, 9.4], [10.6, 6.4], [10.8, 11]], 2.2, B.body);
  c.plate(10.8, 14.4, 3.6);
});
// PULL-UP: seen from behind at the top. No frame: just the bar, head over it, hands wide on top of it,
// forearms vertical, elbows down and out (a "W"), violet back with the spine line, legs hanging with
// pointed toes, and a short floor shadow with white space under the feet.
const SHADOW = [hex('#d8d4e6'), hex('#c4bfd8'), hex('#aaa4c4')];
def('pull-up', 'violet', (c, T) => {
  const cx = 11.5;
  c.box(8, 21.8, 15, 22.8, SHADOW);
  c.box(0.8, 3.2, 22.2, 4.4, MET);
  c.limb([[3.8, 3.6], [4.2, 9.2], [8, 7.2]], ARM, B.body);
  c.limb([[19.2, 3.6], [18.8, 9.2], [15, 7.2]], ARM, B.body);
  c.poly([[cx - 3.9, 6.6], [cx + 3.9, 6.6], [cx + 2.5, 13.2], [cx - 2.5, 13.2]], B.body);
  c.poly([[cx - 2.4, 6.8], [cx + 2.4, 6.8], [cx + 2.4, 13.2], [cx - 2.4, 13.2]], T, false);
  c.box(cx - 0.4, 8.2, cx + 0.4, 12.4, 'l', false);
  c.box(cx - 2.5, 13, cx + 2.5, 15.2, B.shorts);
  for (const x of [9.8, 13.2]) {
    c.limb([[x + (x < cx ? 0.2 : -0.2), 15], [x, 17.8]], 2.6, B.body);
    c.box(x - 1.1, 17.6, x + 1.1, 19.5, SHOE); c.box(x - 1.1, 18.9, x + 1.1, 19.5, SOLE, false);
  }
  c.disc(3.8, 3.4, 1.3, B.body); c.disc(19.2, 3.4, 1.3, B.body);
  c.head(cx, 3.0, 'b', 2.5);
});
def('pulldown', 'violet', (c, T) => {
  c.box(11.4, 1, 12.6, 3.5, MET, false);
  c.box(1.2, 3, 22.8, 4.6, MET);
  c.limb([[8.2, 11], [5, 8], [4, 4]], ARM, B.body);
  c.limb([[15.8, 11], [19, 8], [20, 4]], ARM, B.body);
  c.poly([[6.6, 9.6], [17.4, 9.6], [15, 17.8], [9, 17.8]], B.body);
  c.poly([[8.6, 9.8], [15.4, 9.8], [15, 17.8], [9, 17.8]], T, false);
  c.box(11.6, 11.4, 12.4, 16.6, 'l', false);
  c.box(8.6, 16.8, 15.4, 18.4, B.shorts);
  c.head(12, 7.6, 'b');
  c.box(10.8, 19.5, 13.2, 22.9, MET); c.box(6.5, 21.4, 17.5, 22.9, MET);
  c.box(5, 17.8, 19, 19.8, PAD);
});
def('deadlift', 'violet', (c, T) => {
  c.limb([[5.6, 13.6], [10.2, 15.6], [10.8, 21.2]], LEG, B.body); shoeR(c, 10.8, 21);
  c.cap(4.6, 12.8, 7.4, 14.2, 4.8, B.shorts);
  c.cap(5.4, 12.6, 12.6, 6.8, 5, T);
  c.head(16.2, 4.4, 'r');
  c.cap(12.4, 8, 13.6, 16.4, ARM, B.body);
  c.plate(15, 18.8, 4.1);
});
// SHRUG: shoulders up at the ears, no neck, straight arms at the sides, one dumbbell outside each thigh.
def('shrug', 'violet', (c, T) => {
  const cx = 11.5;
  legsFront(c, cx);
  c.poly([[cx - 2.4, 5.6], [cx + 2.4, 5.6], [cx + 4.8, 7.6], [cx - 4.8, 7.6]], B.body);
  torsoFront(c, T, cx, 7.4, 13.2, 4.2);
  c.disc(cx - 4.2, 7.4, 1.9, B.body); c.disc(cx + 4.2, 7.4, 1.9, B.body);
  c.head(cx, 4.6, 'f');
  c.limb([[cx - 5.2, 8.2], [cx - 5.8, 11.8], [cx - 5.8, 15.4]], ARM, B.body);
  c.limb([[cx + 5.2, 8.2], [cx + 5.8, 11.8], [cx + 5.8, 15.4]], ARM, B.body);
  c.dbV(cx - 5.8, 17, 5.2, 3.2); c.dbV(cx + 5.8, 17, 5.2, 3.2);
});

// ===== LEGS (orange) =====
// SQUAT: barbell on the upper back, torso leaning, tank showing, hips below the knees, shins forward, feet flat.
def('squat', 'orange', (c, T) => {
  c.limb([[11.4, 11], [13.6, 13.4], [10.6, 9.8]], 2.4, B.far);
  c.limb([[7, 17.4], [14.6, 14.6], [12.8, 21.2]], LEG, B.body); shoeR(c, 12.8, 21);
  c.cap(5.8, 17.4, 8.6, 16.8, 5, B.shorts);
  c.cap(8.4, 15.6, 12.4, 10.8, 5.6, T);
  c.plate(8.4, 8.6, 3.1);
  c.head(15.2, 8.2, 'r');
});
def('lunge', 'orange', (c, T) => {
  c.limb([[10.2, 14.2], [6.4, 19.6], [3, 20]], LEG, B.far); shoeS(c, 2.8, 20.4, -1);
  c.limb([[10.4, 14.4], [15.4, 14.8], [15.4, 21.2]], LEG, B.body); shoeR(c, 15.4, 21);
  c.cap(8.6, 8.8, 8.8, 15, 2.4, B.body);
  c.cap(9.8, 13.4, 11.2, 14.8, 5, B.shorts);
  c.cap(10.8, 8, 10.6, 13.6, 5.6, T);
  c.head(12, 4.4, 'r');
  c.dbV(8.8, 17.4, 5, 3.2);
});
// HIP THRUST: top position, shoulders on the bench, torso and thighs in one flat line, shins vertical, plate on the hips.
def('hip-thrust', 'orange', (c, T) => {
  c.box(2.4, 15, 3.6, 22.9, MET);
  c.box(0.8, 13, 7.6, 15, PAD);
  c.limb([[10.4, 10.8], [17.4, 10.8], [17.6, 21.2]], LEG, B.body); shoeR(c, 17.6, 21);
  c.cap(9.4, 10.8, 12.4, 10.8, 4.8, B.shorts);
  c.cap(5.2, 10.8, 10, 10.8, 5, T);
  c.head(2.6, 9.4, 'u');
  c.plate(12.4, 7.2, 3.3);
});
def('bridge', 'orange', (c, T) => {
  mat(c);
  c.limb([[11.8, 14.6], [16.6, 14], [17.4, 19.6]], LEG, B.body); shoeR(c, 17.4, 19.5);
  c.cap(10.6, 15, 13, 14.6, 4.6, B.shorts);
  c.cap(5.8, 19, 11.2, 15.4, 4.8, T);
  c.head(3, 18.8, 'u');
  c.cap(7, 20.4, 10.8, 20.4, 2.2, B.body);
});

// ===== SHOULDERS (lime) =====
def('press', 'lime', (c, T) => {
  const cx = 11.5;
  legsFront(c, cx, 15.6);
  torsoFront(c, T, cx, 8.2, 14.2, 4);
  c.head(cx, 5.4, 'f');
  c.limb([[cx - 4.3, 9.4], [cx - 6, 2.4]], ARM, B.body); c.limb([[cx + 4.3, 9.4], [cx + 6, 2.4]], ARM, B.body);
  c.box(1, 1.2, 23, 2.4, MET);
  c.box(0.8, 0.2, 3, 4.2, PLATE); c.box(21, 0.2, 23.2, 4.2, PLATE);
});
def('raise', 'lime', (c, T) => {
  const cx = 11.5;
  legsFront(c, cx);
  torsoFront(c, T, cx); c.head(cx, 3.6, 'f');
  c.cap(7.4, 8.2, 2.6, 8.2, ARM, B.body); c.cap(15.6, 8.2, 20.4, 8.2, ARM, B.body);
  c.dbV(2.2, 8.2, 6.4, 3.4); c.dbV(20.8, 8.2, 6.4, 3.4);
});

// ===== CORE (grey) =====
def('crunch', 'grey', (c, T) => {
  mat(c);
  c.limb([[12.4, 18.8], [17, 12.4], [19.8, 20]], LEG, B.body); shoeR(c, 19.6, 19.6);
  c.cap(11, 18.6, 13.6, 18.4, 4.4, B.shorts);
  c.cap(10.6, 18.2, 5.8, 14.6, 5.4, T);
  c.limb([[6.4, 13.2], [7.4, 9.8], [4.6, 10.6]], 1.6, B.body);
  c.head(3.2, 11.4, 'r');
});
def('plank', 'grey', (c, T) => {
  mat(c);
  c.limb([[3, 19.6], [10.2, 17.8]], LEG, B.body); shoeS(c, 3.2, 19.5, -1);
  c.cap(8.8, 18, 11.4, 17.4, 4.4, B.shorts);
  c.cap(11, 17.4, 16.6, 16.2, 4.6, T);
  c.head(19.8, 15.4, 'r');
  c.limb([[16.2, 16.6], [16.2, 20.2], [20.6, 20.2]], ARM, B.body);
});

// ---------- render ----------
const IDS = ['bench', 'fly', 'push-up', 'dip', 'pullover', 'curl', 'wrist-curl', 'extension', 'pushdown', 'kickback',
  'row', 'pull-up', 'pulldown', 'deadlift', 'shrug', 'squat', 'lunge', 'hip-thrust', 'bridge', 'press', 'raise', 'crunch', 'plank'];
const ICONS = {};
for (const id of IDS) for (const n of [24, 32]) {
  const Z = ACC[ZONE[id]], c = new Cv(n, Z, { ...B, top: Z }); POSE[id](c, Z); c.outline();
  ICONS[id + (n === 32 ? '-32' : '')] = c;
  fs.writeFileSync(path.join(OUT, id + (n === 32 ? '-32' : '') + '.png'), png(n, n, (x, y) => { const p = c.p[y][x]; return p ? [...p, 255] : [0, 0, 0, 0]; }));
}
// big.png / big24.png: every icon scaled up on white, 4 per row, in id order
const bigSheet = (suffix, n, k, name) => {
  const cell = n * k + 8, W = 4 * cell, H = Math.ceil(IDS.length / 4) * cell;
  const px = (x, y) => {
    const i = Math.floor(x / cell) + 4 * Math.floor(y / cell), lx = x % cell, ly = y % cell;
    if (lx >= n * k || ly >= n * k || i >= IDS.length) return [255, 255, 255];
    if (lx === 0 || ly === 0) return [225, 225, 235];
    const p = ICONS[IDS[i] + suffix].p[Math.floor(ly / k)][Math.floor(lx / k)];
    return p || [255, 255, 255];
  };
  fs.writeFileSync(path.join(OUT, name), png(W, H, (x, y) => [...px(x, y), 255]));
};
bigSheet('-32', 32, 10, 'big.png'); bigSheet('', 24, 10, 'big24.png');
// ---------- preview: by zone, each move as 24 @4x and 32 @3x on white; then all at 2x on white and lime ----------
const WHITE = [255, 255, 255], LIME = hex('#C6FF3D'), BG = [60, 60, 60];
const GROUPS = [['bench', 'fly', 'push-up', 'dip', 'pullover'], ['curl', 'wrist-curl', 'extension', 'pushdown', 'kickback'],
  ['row', 'pull-up', 'pulldown', 'deadlift', 'shrug'], ['squat', 'lunge', 'hip-thrust', 'bridge', 'press'], ['raise', 'crunch', 'plank']];
const GAP = 8, S = 96 + 4, PS = 2 * S + 12;
const WW = Math.max(GAP + 5 * PS, GAP + 23 * 52), y2 = GAP + GROUPS.length * (S + GAP), HH = y2 + 2 * (52 + 6) + GAP;
const cvs = Array.from({ length: HH }, () => Array.from({ length: WW }, () => BG));
const box = (ox, oy, w, h, bg) => { for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (cvs[oy + y] && ox + x < WW) cvs[oy + y][ox + x] = bg; };
const blit = (ox, oy, c, k) => { for (let y = 0; y < c.n * k; y++) for (let x = 0; x < c.n * k; x++) { const p = c.p[Math.floor(y / k)][Math.floor(x / k)]; if (p && ox + x < WW) cvs[oy + y][ox + x] = p; } };
GROUPS.forEach((g, r) => g.forEach((id, i) => {
  if (!ICONS[id]) return;
  const ox = GAP + i * PS, oy = GAP + r * (S + GAP);
  box(ox, oy, 96, 96, WHITE); blit(ox, oy, ICONS[id], 4);
  box(ox + S, oy, 96, 96, WHITE); blit(ox + S, oy, ICONS[id + '-32'], 3);
}));
[WHITE, LIME].forEach((bg, r) => IDS.forEach((id, i) => {
  if (!ICONS[id]) return;
  const ox = GAP + i * 52, oy = y2 + r * 58; if (ox + 52 > WW) return;
  box(ox, oy, 52, 52, bg); blit(ox + 2, oy + 2, ICONS[id], 2);
}));
fs.writeFileSync(path.join(OUT, 'preview.png'), png(WW, HH, (x, y) => [...cvs[y][x], 255]));
console.log('wrote', IDS.filter(i => POSE[i]).length, 'moves x 2 sizes and preview.png');
