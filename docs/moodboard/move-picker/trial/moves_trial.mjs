// TRIAL: 6 move icons (row, deadlift, pulldown, fly, curl, squat) in the style of the gear-rack
// tool icons (tools/art_hd/icons_fix2.mjs): small primitives on a grid, then a 1-px ink outline,
// 3 shades of one accent, shared grey metal, light from the top left.
// Each pose is written once in 24-grid units and drawn at 24x24 and at 32x32.
// Mockup only: writes into this folder. Run: node docs/moodboard/move-picker/trial/moves_trial.mjs
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { png } from '../../../../tools/moodboard/png.mjs';
const OUT = path.dirname(fileURLToPath(import.meta.url));
const hex = (s) => [1, 3, 5].map(i => parseInt(s.slice(i, i + 2), 16));
const INK = hex('#1a0b3b');
const METAL = { W: hex('#e4e8f2'), G: hex('#a2abc2'), D: hex('#626b88') };
const WOOD = { a: hex('#d99a55'), b: hex('#a8692f'), c: hex('#6d4120') };
const ACC = {
  orange: [hex('#ffc24a'), hex('#ff8a00'), hex('#b34d00')],
  sky: [hex('#8fe3ff'), hex('#00a8e8'), hex('#005e9e')],
  violet: [hex('#b78cff'), hex('#7b2cff'), hex('#4310a8')],
  pink: [hex('#ff9fcf'), hex('#ff2e93'), hex('#a3125c')],
};
const MET = [METAL.W, METAL.G, METAL.D];
// new for the lifter: a warm light skin ramp, a darker one for the far limbs, hair, dark plates
const SKIN = [hex('#ffe0c2'), hex('#f0aa7a'), hex('#b0694a')];
const SKIN_FAR = [hex('#e39a6c'), hex('#c47a55'), hex('#8a4a33')];
const HAIR = hex('#5a3420');
const PLATE = [hex('#7c86a6'), hex('#4a5270'), hex('#2c3150')];
const PAD = [hex('#5a4a86'), hex('#3d2f66'), hex('#2a1f4a')];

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


// ---------- body styles ----------
// ONE COLOUR: a figurine in the zone ramp, like the rack's BODY WEIGHT icon.
// DRESSED: skin, hair, a tank top in the zone colour, brown shorts, dark shoes.
const SHORTS = [hex('#8a6648'), hex('#5e4130'), hex('#3a2618')];
const darker = (c) => c.map(v => Math.round(v * 0.68));
const STYLE = {
  one: Z => ({ body: Z, far: [Z[1], Z[2], darker(Z[2])], top: Z, shorts: null, shoe: Z, hair: null }),
  dressed: Z => ({ body: SKIN, far: SKIN_FAR, top: Z, shorts: SHORTS, shoe: PLATE, hair: HAIR }),
};

// ---------- the 6 poses (24-grid units; pixel i covers [i, i+1)) ----------
const POSE = {};

// ROW: standing bent-over barbell row, side view facing right. Flat back, knees soft,
// elbow pulled up above the back, plate at the belly.
POSE.row = { zone: 'violet', draw: (c, B) => {
  c.limb([[4.6, 12.4], [7.6, 16.6], [5.8, 21.2]], 3.4, B.body);
  c.box(4.2, 20.6, 9.8, 22.9, B.shoe);
  if (B.shorts) c.cap(3.6, 11.6, 6.4, 12.6, 4.6, B.shorts);
  c.cap(4.4, 11.2, 15.4, 9.6, 4.8, B.top);
  c.head(19.2, 9, 'r');
  // pulling arm: elbow up well above the back, forearm down to the bar under the chest
  c.limb([[14, 10.2], [8.2, 4.2]], 2.8, B.body);
  c.limb([[8.2, 4.2], [10.2, 14.4]], 2.6, B.body);
  c.plate(10.8, 16.6, 3.8);
} };

// DEADLIFT: side view facing right, the start: hips back, back flat at about 35 degrees,
// arms straight down, the plate standing on the floor at the shins.
POSE.deadlift = { zone: 'violet', draw: (c, B) => {
  c.limb([[5.6, 13.6], [10.2, 15.6], [10.8, 21.2]], 3.4, B.body);
  c.box(9, 20.6, 15, 22.9, B.shoe);
  if (B.shorts) c.cap(4.6, 12.8, 7.4, 14.2, 4.8, B.shorts);
  c.cap(5.4, 12.6, 12.6, 6.8, 5, B.top);
  c.head(16.2, 4.4, 'r');
  c.cap(12.4, 8, 14.2, 17.8, 2.8, B.body);
  c.plate(15, 18.8, 4.1);
} };

// PULLDOWN: back view, seated, wide bar on a cable overhead, arms in a Y.
POSE.pulldown = { zone: 'violet', draw: (c, B) => {
  c.box(11.4, 1, 12.6, 3.5, MET, false);
  c.box(1.2, 3, 22.8, 4.6, MET);
  c.limb([[8.2, 11], [5, 8], [4, 4]], 3, B.body);
  c.limb([[15.8, 11], [19, 8], [20, 4]], 3, B.body);
  c.poly([[6.6, 9.6], [17.4, 9.6], [15, 17.8], [9, 17.8]], B.body);
  c.poly([[8.6, 9.8], [15.4, 9.8], [15, 17.8], [9, 17.8]], B.top, false);
  c.box(11.6, 11.4, 12.4, 16.6, 'l', false);
  if (B.shorts) c.box(8.6, 16.8, 15.4, 18.4, B.shorts);
  c.head(12, 7.6, 'b');
  c.box(10.8, 19.5, 13.2, 22.9, MET); c.box(6.5, 21.4, 17.5, 22.9, MET);
  c.box(5, 17.8, 19, 19.8, PAD);
} };

// FLY: side view from a little above, lying on a flat bench, head right. The far arm opens
// up and back, the near arm opens down past the bench: arms spread wide, a dumbbell in each hand.
POSE.fly = { zone: 'pink', draw: (c, B) => {
  c.limb([[14.4, 10.6], [13.4, 7], [14, 4.6]], 2.8, B.far);
  c.dbH(14, 3.4, 7.4, 3.8);
  c.box(7.6, 15.4, 8.8, 22.9, MET); c.box(18.4, 15.4, 19.6, 22.9, MET);
  c.box(2.4, 13.4, 21.4, 15.6, PAD);
  c.limb([[5.6, 11.6], [2.6, 12.6], [2.4, 21]], 3, B.body);
  c.box(1, 20.6, 5.6, 22.9, B.shoe);
  if (B.shorts) c.box(4, 10.4, 8.8, 13.4, B.shorts);
  c.cap(8.4, 11.6, 16.4, 11.6, 3.8, B.top);
  c.head(19.4, 11, 'u');
  c.limb([[14.6, 11.4], [15.6, 15.4], [14.6, 18.4]], 2.8, B.body);
  c.dbH(14.6, 19.6, 7.4, 3.8);
} };

// CURL: front view, standing; one arm curled with the dumbbell at the shoulder,
// the other arm down with its dumbbell.
POSE.curl = { zone: 'sky', draw: (c, B) => {
  c.limb([[9.6, 15], [9.2, 21]], 3.2, B.body);
  c.limb([[13.4, 15], [13.8, 21]], 3.2, B.body);
  c.box(7.3, 20.6, 11, 22.9, B.shoe); c.box(12, 20.6, 15.7, 22.9, B.shoe);
  c.poly([[7.4, 7], [15.6, 7], [14.8, 13.4], [8.2, 13.4]], B.body);
  c.poly([[8.8, 7.4], [14.2, 7.4], [14.8, 13.4], [8.2, 13.4]], B.top, false);
  if (B.shorts) c.box(8, 13, 15, 16.2, B.shorts); else c.box(8.2, 13, 14.8, 15.4, B.body);
  c.limb([[6.2, 8.2], [5.8, 12.2], [5.6, 15.6]], 3, B.body);
  c.dbH(5.6, 17, 7.4, 3.8);
  c.limb([[16.8, 8.2], [17.4, 13], [19.6, 8]], 3.2, B.body);
  c.dbH(19.6, 6.4, 7.4, 4);
  c.head(11.5, 3.8, 'f');
} };

// SQUAT: side view facing right, deep squat, barbell on the shoulders with a big plate.
POSE.squat = { zone: 'orange', draw: (c, B) => {
  c.limb([[7, 16.4], [15.4, 14.6], [16.4, 21]], 3, B.far);
  c.cap(11.8, 10.2, 7.2, 15.4, 5, B.top);
  c.plate(9, 8.4, 4.4);
  c.cap(6.6, 16.6, 15, 15.4, 4.4, B.body);
  if (B.shorts) c.cap(6.4, 16.5, 8.4, 16.3, 4.8, B.shorts);
  c.cap(15, 16.4, 14.2, 21, 3, B.body);
  c.box(12.4, 20.6, 18.6, 22.9, B.shoe);
  c.head(15.8, 6, 'r');
  c.limb([[12.6, 11], [15, 12.8], [13.6, 9]], 2.8, B.body);
} };

// ---------- render: <move>.png / <move>-32.png (ONE COLOUR), <move>-dressed(-32).png ----------
const ICONS = {};
const fname = (m, st, n) => m + (st === 'dressed' ? '-dressed' : '') + (n === 32 ? '-32' : '');
for (const [m, P] of Object.entries(POSE)) for (const st of Object.keys(STYLE)) for (const n of [24, 32]) {
  const Z = ACC[P.zone], c = new Cv(n, Z, STYLE[st](Z)); P.draw(c, c.B); c.outline();
  const f = fname(m, st, n); ICONS[f] = c;
  fs.writeFileSync(path.join(OUT, f + '.png'), png(n, n, (x, y) => { const p = c.p[y][x]; return p ? [...p, 255] : [0, 0, 0, 0]; }));
}

// ---------- preview: per move a column. Rows: style x size x slot (white, lime, dark with a light rim). All 96 px. ----------
const WHITE = [255, 255, 255], LIME = hex('#C6FF3D'), DARK = hex('#0b0520'), RIM = hex('#9a8fb5'), BG = [60, 60, 60];
const names = Object.keys(POSE), GAP = 8, S = 96 + GAP;
const rows = []; for (const st of ['one', 'dressed']) for (const n of [32, 24]) for (const bg of [WHITE, LIME, DARK]) rows.push([st, n, bg]);
const stripY = GAP + rows.length * S + 8, WW = GAP + names.length * S + 4, HH = stripY + 2 * (32 + 8) + 2 * (64 + 8) + 8;
const cvs = Array.from({ length: HH }, () => Array.from({ length: WW + 600 }, () => BG));
const box = (ox, oy, w, h, bg) => { for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (cvs[oy + y]) cvs[oy + y][ox + x] = bg; };
const blit = (ox, oy, c, k, rim) => {
  for (let y = 0; y < c.n * k; y++) for (let x = 0; x < c.n * k; x++) {
    const ax = Math.floor(x / k), ay = Math.floor(y / k), p = c.p[ay][ax];
    if (p) cvs[oy + y][ox + x] = p;
    else if (rim && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => c.p[ay + b]?.[ax + a] === INK)) cvs[oy + y][ox + x] = RIM;
  }
};
names.forEach((m, i) => rows.forEach(([st, n, bg], r) => {
  const ox = GAP + i * S, oy = GAP + r * S; box(ox, oy, 96, 96, bg); blit(ox, oy, ICONS[fname(m, st, n)], 96 / n, bg === DARK);
}));
let y = stripY;
for (const k of [1, 2]) for (const st of ['one', 'dressed']) {
  let x = GAP;
  for (const m of names) for (const n of [32, 24]) { const c = ICONS[fname(m, st, n)]; box(x, y, c.n * k + 4, c.n * k + 4, WHITE); blit(x + 2, y + 2, c, k); x += 32 * k + 8; }
  y += 32 * k + 8;
}
const W2 = Math.max(WW, GAP + 12 * 72);
fs.writeFileSync(path.join(OUT, 'preview.png'), png(W2, HH, (x, yy) => [...cvs[yy][x], 255]));
console.log('wrote', Object.keys(ICONS).length, 'icons and preview.png');
