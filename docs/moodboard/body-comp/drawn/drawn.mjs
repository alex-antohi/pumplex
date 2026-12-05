/* PUMPLEX drawn bodies: put the drawn parts together (mockup, docs/moodboard/body-comp/DRAWN.md).
 *
 *   node docs/moodboard/body-comp/drawn/drawn.mjs
 *
 * Reads the pixel grids in sprites.mjs (drawn by hand, see draft.mjs) and the head and neck from
 * heads.mjs (rules on the male head cells of assets/body/lifter/body.png: female narrower, more muscle wider, fat 4 + muscle 0
 * a thicker neck; head_layers.mjs repairs the hair and face layers to fit). Writes into drawn/out/ (nothing in assets/, lib/, test/ or tools/ is touched):
 *   body.png      520 x 1280 index atlas, same format as assets/body/lifter/body.png, only the 10 drawn cells filled
 *   exploded.png  each drawn body with its parts pulled apart (index colours), one 208 x 176 frame per body
 *   pose_base.png / pose_arms.png  pose frames (160 x 176), arms on their own layer so hair can go between
 *   drawn.json    bodies, pivots, poses, frame sizes and self checks
 *
 * Posing: every moving part is turned about its pivot with nearest-neighbour sampling, then cleaned up:
 *   1. relight: if the part's lit side (the left of its grid) now faces away from the top-left light,
 *      the tones of each grid row are reversed (same shape, light on the other side);
 *   2. holes: an empty pixel with 3 or 4 neighbours from the same turned part is filled;
 *   3. strays: a turned pixel with at most 1 neighbour from its own part, on the edge, is removed;
 *   4. outline: any body pixel that touches empty space becomes ink (today's selective outline:
 *      ink on the silhouette only, dark skin or cloth tones where parts overlap);
 *   5. a 1 px slit left between two parts (a hand's bottom corner next to the thigh) is closed with ink.
 * At rest steps 1-3 do nothing and step 4 only inks what the grids already leave open.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { png, decode } from '../../../../tools/moodboard/png.mjs';
import { ARMS, LEGS, BODIES, PIVOT_ROWS } from './sprites.mjs';
import { headPixelsFor, LIP_COL, BLUSH_COL, LIP_HEX, BLUSH_HEX } from './heads.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '..', '..', '..', '..');
const OUT = path.join(HERE, 'out');
const CW = 104, CH = 128;

/* letters -> palette column (fixed row 0) or skin column (group 1) */
const COL = { '#': 0, x: 24, w: 23, u: 21, m: 13, h: 8, t: 20, p: 16, j: 10, i: 9, f: 6, q: 17, l: 12, g: 7, e: 5, c: 3, A: 26, y: 25, o: 15 };
/* 0-4 = skin tones; 5-9 = the same skin tones 0-4 used as a drawn detail (deltoid groove, elbow crease, thumb, knuckles):
   a detail mirrors with the shape on the right side and keeps its place when a turned part is relit */
const code = (ch) => (ch >= '0' && ch <= '4' ? (1 << 8) | +ch : ch >= '5' && ch <= '9' ? (1 << 8) | (+ch - 5) : COL[ch]);
const INK = 0;
{ // every letter must be a real palette colour
  const pal = decode(fs.readFileSync(path.join(ROOT, 'assets/body/lifter/palette.png')));
  for (const [k, c] of Object.entries(COL)) if (!pal.data[c * 4 + 3]) throw new Error(`letter ${k}: palette column ${c} is empty`);
}

const grid = (s) => s.split('\n').filter((l) => l.length).map((l) => l.split(''));
const isTone = (ch) => ch !== '.' && ch !== '#' && !(ch >= '5' && ch <= '9');
/* the right side: mirror the shape, keep the light on the left (tones in the same order along each row) */
function mirrorKeepLight(g) {
  return g.map((row) => {
    const tones = row.filter(isTone), m = [...row].reverse();
    let k = 0;
    return m.map((ch) => (isTone(ch) ? tones[k++] : ch));
  });
}
/* relight: same shape, tones of each row reversed */
const relit = (g) => g.map((row) => { const t = row.filter(isTone).reverse(); let k = 0; return row.map((ch) => (isTone(ch) ? t[k++] : ch)); });

/* ---------- the head and neck (bald), so hair and beards fit: rules and data in heads.mjs ---------- */
const headPixels = headPixelsFor;   // (body key) -> [x, y, code] of the head, neck and the neck's skin in the collar

/* ---------- a body as a list of parts ---------- */
const ORDER = { thigh: 1, shin: 1.1, shoe: 1.2, shorts: 2, torso: 3, head: 4, cap: 4.5, upper: 5, fore: 6, hand: 7 };
const PARENT = { fore: 'upper', hand: 'fore', shin: 'thigh', shoe: 'shin' };
export function bodyParts(key) {
  const b = BODIES[key], parts = [];
  parts.push({ id: 'torso', kind: 'torso', g: grid(b.torso.rows), x0: b.torso.x, y0: b.torso.y0, px: 51.5, py: 32, order: ORDER.torso });
  parts.push({ id: 'shorts', kind: 'shorts', g: grid(b.shorts.rows), x0: b.shorts.x, y0: b.shorts.y0, px: 51.5, py: 68, order: ORDER.shorts });
  for (const side of ['L', 'R']) {
    const add = (set, baseX, kind) => {
      const s = set[kind]; let g = grid(s.rows); const w = g[0].length;
      let x0 = baseX + s.dx;
      if (side === 'R') { g = mirrorKeepLight(g); x0 = 103 - (x0 + w - 1); }
      const p = { id: kind + side, kind, side, g, x0, y0: s.y0, px: x0 + (w - 1) / 2, py: PIVOT_ROWS[kind], order: ORDER[kind] };
      if (kind === 'shoe') { const shin = parts.find((q) => q.id === 'shin' + side); p.px = shin.px; }   // the ankle sits over the shin
      parts.push(p);
      return p;
    };
    const arm = ARMS[b.arm], leg = LEGS[b.leg];
    for (const k of ['thigh', 'shin', 'shoe']) add(leg, b.legX, k);
    const up = add(arm, b.armX, 'upper'); add(arm, b.armX, 'fore'); add(arm, b.armX, 'hand');
    // shoulder cap: the top of the upper arm down to the deltoid line (row 45), fixed to the torso, behind the arm
    parts.push({ id: 'cap' + side, kind: 'cap', side, g: up.g.slice(0, 46 - up.y0).map((r) => [...r]), x0: up.x0, y0: up.y0, px: up.px, py: up.py, order: ORDER.cap, fixed: true });
  }
  for (const p of parts) if (PARENT[p.kind]) p.parent = parts.find((q) => q.id === PARENT[p.kind] + p.side);
  return { b, parts };
}

/* ---------- pose: world angle and pivot of each part ---------- */
function place(parts, pose = {}) {
  for (const p of parts) {          // parents come before children in the list
    const own = (pose[p.id] || 0) * Math.PI / 180;
    if (p.parent) {
      const q = p.parent, dx = p.px - q.px, dy = p.py - q.py, a = q.wa;
      p.wpx = q.wpx + dx * Math.cos(a) - dy * Math.sin(a); p.wpy = q.wpy + dx * Math.sin(a) + dy * Math.cos(a); p.wa = a + own;
    } else { p.wpx = p.px; p.wpy = p.py; p.wa = p.fixed ? 0 : own; }
  }
}
const LIGHT = [-0.6, -0.8];
function faceLit(a) { return -Math.cos(a) * LIGHT[0] + -Math.sin(a) * LIGHT[1] > -0.15; }   // the grid's left side, turned by a, faces the light?

/* ---------- raster ---------- */
export function render(key, pose, W, H, ox, oy, opts = {}) {
  const { b, parts } = bodyParts(key);
  place(parts, pose);                 // the list has parents before children
  const owner = new Int16Array(W * H).fill(-1), codeA = new Int32Array(W * H).fill(-1), turned = new Uint8Array(W * H);
  const list = parts.map((p, i) => [p, i]).sort((a, c) => a[0].order - c[0].order);
  const headAt = parts.length;
  let relitN = 0;
  for (const [p, pi] of list) {
    if (opts.skip && opts.skip(p)) continue;
    const turn = Math.abs(p.wa) > 1e-6 || Math.abs(p.wpx - p.px) > 1e-6 || Math.abs(p.wpy - p.py) > 1e-6;
    let g = p.g;
    if (turn && p.kind !== 'cap' && !faceLit(p.wa)) { g = relit(g); relitN++; }
    const h = g.length, w = g[0].length, c = Math.cos(-p.wa), s = Math.sin(-p.wa);
    const R = Math.hypot(w, h) + 2;
    const bx0 = Math.max(0, Math.floor(p.wpx + ox - R)), bx1 = Math.min(W - 1, Math.ceil(p.wpx + ox + R));
    const by0 = Math.max(0, Math.floor(p.wpy + oy - R)), by1 = Math.min(H - 1, Math.ceil(p.wpy + oy + R));
    for (let Y = by0; Y <= by1; Y++) for (let X = bx0; X <= bx1; X++) {
      const dx = X - ox - p.wpx, dy = Y - oy - p.wpy;
      const lx = Math.round(dx * c - dy * s + p.px), ly = Math.round(dx * s + dy * c + p.py);
      const gx = lx - p.x0, gy = ly - p.y0;
      if (gy < 0 || gy >= h || gx < 0 || gx >= w) continue;
      const ch = g[gy][gx]; if (ch === '.') continue;
      const k = Y * W + X; owner[k] = pi; codeA[k] = code(ch); turned[k] = turn ? 1 : 0;
    }
  }
  // head in front of the torso, behind the arms: draw it, then redraw the arm parts that sit in front of it
  const head = headPixels(key);
  const front = new Set(list.filter(([p]) => p.order > ORDER.head).map(([, i]) => i));
  for (const [x, y, cd] of head) { const X = x + ox, Y = y + oy; if (X < 0 || Y < 0 || X >= W || Y >= H) continue; const k = Y * W + X; if (owner[k] >= 0 && front.has(owner[k])) continue; owner[k] = headAt; codeA[k] = cd; turned[k] = 0; }
  // clean-up
  const N4 = [[1, 0], [-1, 0], [0, 1], [0, -1]];
  const at = (X, Y) => (X < 0 || Y < 0 || X >= W || Y >= H ? -1 : owner[Y * W + X]);
  let holes = 0, strays = 0;
  for (let Y = 0; Y < H; Y++) for (let X = 0; X < W; X++) {           // 2. holes in turned parts
    const k = Y * W + X; if (owner[k] >= 0) continue;
    const cnt = {}; let best = -1;
    for (const [a, d] of N4) { const o = at(X + a, Y + d); if (o >= 0 && turned[(Y + d) * W + X + a]) { cnt[o] = (cnt[o] || 0) + 1; if (cnt[o] >= 3) best = o; } }
    if (best >= 0) { const src = N4.map(([a, d]) => (Y + d) * W + X + a).find((q) => q >= 0 && q < W * H && owner[q] === best && codeA[q] !== INK) ?? N4.map(([a, d]) => (Y + d) * W + X + a).find((q) => owner[q] === best); owner[k] = best; codeA[k] = codeA[src]; turned[k] = 1; holes++; }
  }
  for (let Y = 0; Y < H; Y++) for (let X = 0; X < W; X++) {           // 3. strays
    const k = Y * W + X; if (owner[k] < 0 || !turned[k]) continue;
    let same = 0, open = false;
    for (const [a, d] of N4) { const o = at(X + a, Y + d); if (o === owner[k]) same++; if (o < 0) open = true; }
    if (same <= 1 && open) { owner[k] = -1; codeA[k] = -1; strays++; }
  }
  let inked = 0;
  const ink = [];
  for (let Y = 0; Y < H; Y++) for (let X = 0; X < W; X++) {           // 4. outline
    const k = Y * W + X; if (owner[k] < 0 || owner[k] === headAt || codeA[k] === INK) continue;
    if (N4.some(([a, d]) => at(X + a, Y + d) < 0)) ink.push(k);
  }
  for (const k of ink) { codeA[k] = INK; inked++; }
  for (let Y = 34; Y < H; Y++) for (let X = 1; X < W - 1; X++) {     // 5. a 1 px slit between two parts (hand and thigh) is closed with ink
    const k = Y * W + X; if (owner[k] >= 0 || owner[k - 1] < 0 || owner[k + 1] < 0) continue;
    owner[k] = owner[k - 1]; codeA[k] = INK; inked++;
  }
  return { b, parts, owner, code: codeA, headAt, stats: { relit: relitN, holes, strays, inked } };
}

/* ---------- checks ---------- */
function checks(r, W, H) {
  const res = { gaps1: 0, gapAt: [], mirror: true, edge: false, nicks: 0 };
  const op = (X, Y) => X >= 0 && X < W && Y >= 0 && Y < H && r.owner[Y * W + X] >= 0;
  for (let Y = 34; Y < H; Y++) {
    for (let X = 1; X < W - 1; X++) if (!op(X, Y) && op(X - 1, Y) && op(X + 1, Y)) { res.gaps1++; res.gapAt.push([X, Y]); }   // 1 px slits
    for (let X = 0; X < W; X++) {
      if (op(X, Y) !== op(W - 1 - X, Y)) res.mirror = false;
      const ink = op(X, Y) && r.code[Y * W + X] === INK, ink2 = op(W - 1 - X, Y) && r.code[Y * W + W - 1 - X] === INK;
      if (ink !== ink2) res.mirror = false;
    }
    if (op(0, Y) && r.code[Y * W] !== INK) res.edge = true;
    if (op(W - 1, Y) && r.code[Y * W + W - 1] !== INK) res.edge = true;
  }
  // one-row nicks on the outline: an outline column that steps out and back within one row
  for (let Y = 35; Y < H - 1; Y++) {
    const left = (y) => { for (let X = 0; X < W; X++) if (op(X, y)) return X; return -1; };
    const a = left(Y - 1), m = left(Y), c = left(Y + 1);
    if (a >= 0 && m >= 0 && c >= 0 && a === c && Math.abs(m - a) >= 1 && Y < 120) res.nicks++;
  }
  return res;
}

/* ---------- build ---------- */
/* out/palette.png = assets palette + the fixed colours the heads need (lips, blush) in new columns of row 0 */
function writePalette() {
  const pal = decode(fs.readFileSync(path.join(ROOT, 'assets/body/lifter/palette.png')));
  const need = Math.max(LIP_COL, BLUSH_COL) + 1;
  let free = []; for (let x = 0; x < pal.w; x++) if (!pal.data[x * 4 + 3]) free.push(x);
  if (pal.w > need - 1 && !(free.includes(LIP_COL) && free.includes(BLUSH_COL))) throw new Error('LIP_COL / BLUSH_COL are not free columns of the assets palette');
  const W = Math.max(pal.w, need), hex = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
  const extra = { [LIP_COL]: hex(LIP_HEX), [BLUSH_COL]: hex(BLUSH_HEX) };
  fs.writeFileSync(path.join(OUT, 'palette.png'), png(W, pal.h, (x, y) => {
    if (x < pal.w) { const i = (y * pal.w + x) * 4; return [pal.data[i], pal.data[i + 1], pal.data[i + 2], pal.data[i + 3]]; }
    return y === 0 && extra[x] ? [...extra[x], 255] : [0, 0, 0, 0];
  }));
}

function main() {
  fs.mkdirSync(OUT, { recursive: true });
  writePalette();
  const AW = 5 * CW, AH = 10 * CH, atlas = new Int32Array(AW * AH).fill(-1), info = {};
  for (const key of Object.keys(BODIES)) {
    const r = render(key, {}, CW, CH, 0, 0), [cx, cy] = r.b.cell;
    for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) atlas[(cy * CH + y) * AW + cx * CW + x] = r.code[y * CW + x];
    const piv = {};
    for (const p of r.parts) if (p.side === 'L' && p.kind !== 'cap') piv[p.kind] = [p.px, p.py];
    const ck = checks(r, CW, CH);
    info[key] = { cell: r.b.cell, sex: r.b.sex, fat: r.b.fat, muscle: r.b.muscle, arm: r.b.arm, leg: r.b.leg, pivots: piv, inkedAtRest: r.stats.inked, checks: ck,
      parts: r.parts.filter((p) => p.side !== 'R').map((p) => ({ id: p.id, w: p.g[0].length, h: p.g.length, x0: p.x0, y0: p.y0 })) };
  }
  const enc = (arr, w) => (x, y) => { const c = arr[y * w + x]; return c < 0 ? [0, 0, 0, 0] : [c >> 8, c & 255, 0, 255]; };
  fs.writeFileSync(path.join(OUT, 'body.png'), png(AW, AH, enc(atlas, AW)));

  /* exploded: parts pulled apart, 208 x 176 frame, body cell at (52, 24) */
  const EW = 208, EH = 176, EX = 52, EY = 24, keys = Object.keys(BODIES);
  const SPREAD = { torso: [0, 0], shorts: [0, 8], upper: [-16, -2], fore: [-22, 6], hand: [-26, 14], cap: [-16, -2], thigh: [-6, 16], shin: [-10, 24], shoe: [-14, 32] };
  const ex = new Int32Array(EW * keys.length * EH).fill(-1), exInfo = {};
  keys.forEach((key, i) => {
    const { b, parts } = bodyParts(key), piv = [];
    const draw = (g, x0, y0) => g.forEach((row, gy) => row.forEach((ch, gx) => { if (ch === '.') return; const X = x0 + gx + EX, Y = y0 + gy + EY; if (X < 0 || Y < 0 || X >= EW || Y >= EH) return; ex[Y * EW * keys.length + i * EW + X] = code(ch); }));
    const off = (p) => { const [dx, dy] = SPREAD[p.kind]; return [p.side === 'R' ? -dx : dx, dy]; };
    for (const p of parts.filter((q) => q.kind !== 'cap').sort((a, c) => a.order - c.order)) {
      const [dx, dy] = off(p); draw(p.g, p.x0 + dx, p.y0 + dy);
      if (p.kind !== 'torso' && p.kind !== 'shorts') piv.push([p.px + dx + EX, p.py + dy + EY, p.kind]);
    }
    for (const [x, y, cd] of headPixels(key)) { const X = x + EX, Y = y - 10 + EY; if (Y >= 0) ex[Y * EW * keys.length + i * EW + X] = cd; }
    exInfo[key] = piv;
  });
  fs.writeFileSync(path.join(OUT, 'exploded.png'), png(EW * keys.length, EH, enc(ex, EW * keys.length)));

  /* poses: 160 x 176 frames, body cell at (28, 40); arms on their own layer */
  const FW = 160, FH = 176, OX = 28, OY = 40;
  const both = (u, f = 0) => ({ upperL: u, upperR: -u, foreL: f, foreR: -f });
  const POSES = [];
  for (const a of [0, 30, 60, 90, 120, 150, 165]) POSES.push({ name: `raise ${a}`, body: 'M04', pose: both(a), group: 'raise' });
  for (const c of [0, 30, 60, 90, 120]) POSES.push({ name: `curl ${c}`, body: 'M04', pose: both(10, -c), group: 'curl' });
  POSES.push({ name: 'flex', body: 'M04', pose: both(95, 85), group: 'more' });
  POSES.push({ name: 'raise 90', body: 'F04', pose: both(90), group: 'more' });
  POSES.push({ name: 'curl 90', body: 'F04', pose: both(10, -90), group: 'more' });
  POSES.push({ name: 'curl 90', body: 'F00', pose: both(10, -90), group: 'more' });
  POSES.push({ name: 'curl 120', body: 'M44', pose: both(10, -120), group: 'more' });
  POSES.push({ name: 'press lockout', body: 'M44', pose: both(165), group: 'more' });
  POSES.push({ name: 'raise 90', body: 'M00', pose: both(90), group: 'more' });
  POSES.push({ name: 'raise 120', body: 'F40', pose: both(120), group: 'more' });
  POSES.push({ name: 'flex', body: 'F44', pose: both(95, 85), group: 'more' });
  const n = POSES.length, base = new Int32Array(FW * n * FH).fill(-1), arms = new Int32Array(FW * n * FH).fill(-1), poseStats = [];
  POSES.forEach((P, i) => {
    const r = render(P.body, P.pose, FW, FH, OX, OY);
    for (let y = 0; y < FH; y++) for (let x = 0; x < FW; x++) {
      const k = y * FW + x, o = y * FW * n + i * FW + x; if (r.code[k] < 0) continue;
      const own = r.owner[k], p = own === r.headAt ? null : r.parts[own];
      const moving = p && ['upper', 'fore', 'hand'].includes(p.kind) && (P.pose['upper' + p.side] || P.pose['fore' + p.side]);
      (moving ? arms : base)[o] = r.code[k];
    }
    poseStats.push({ name: P.name, body: P.body, ...r.stats });
  });
  fs.writeFileSync(path.join(OUT, 'pose_base.png'), png(FW * n, FH, enc(base, FW * n)));
  fs.writeFileSync(path.join(OUT, 'pose_arms.png'), png(FW * n, FH, enc(arms, FW * n)));

  const json = { cell: { w: CW, h: CH }, bodies: info, exploded: { w: EW, h: EH, ox: EX, oy: EY, pivots: exInfo, order: keys },
    poses: POSES, frame: { w: FW, h: FH, ox: OX, oy: OY }, poseStats };
  fs.writeFileSync(path.join(OUT, 'drawn.json'), JSON.stringify(json, null, 1));
  console.log(`drawn: ${keys.length} bodies, ${n} pose frames -> ${path.relative(ROOT, OUT).replace(/\\/g, '/')}`);
  for (const [k, v] of Object.entries(info)) console.log(k.padEnd(4), `cell ${v.cell}`, `inked at rest ${String(v.inkedAtRest).padStart(4)}`, `1px slits ${v.checks.gaps1} ${JSON.stringify(v.checks.gapAt.slice(0, 4))}`, `mirror ${v.checks.mirror}`, `edge ${v.checks.edge ? 'CLIPPED' : 'ok'}`, `nicks ${v.checks.nicks}`);
  for (const s of poseStats) console.log(`  ${s.body} ${s.name.padEnd(14)} relit ${s.relit} holes ${s.holes} strays ${s.strays}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
