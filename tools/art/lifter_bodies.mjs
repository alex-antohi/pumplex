/* PUMPLEX lifter bodies: all 50 bodies (5 fat x 5 muscle x 2 sexes) made by rules from the 8 anchor bodies.
 *
 *   node tools/art/lifter_bodies.mjs
 *
 * Data: lifter_parts.mjs (arm and leg sets, the 8 anchors in parametric form). Heads: lifter_heads.mjs.
 * Writes assets/body/parts/: body.png (50 bald cells, 5 x 10 of 104 x 128, index colours: red = group, green = column),
 * beard.png (the beard masks, same layout and encoding as assets/body/index/beard.png), palette.png (index palette + the
 * two fixed head colours, lips and blush, as new columns of row 0) and checks.json. Prints the check tables; exit code 1
 * when a "must" check fails.
 *
 * The rules (u = fat / 4, v = muscle / 4; the 4 anchors of the sex: 00 fat 0 muscle 0, 04, 40, 44):
 *   blend(q) = (1-u)(1-v) q00 + (1-u) v q04 + u (1-v) q40 + u v q44, whole px, half up (done in integers /16).
 *   nearest anchor = the heavy one when fat >= 2, the strong one when muscle >= 2.
 *   torso rows 32-67 and shorts rows 68-83: the left edge of each row = blend of the anchors' edges; one-row nicks removed;
 *     shaded with the draft's torso / shorts rules on that edge list.
 *   details (pec / abs / belly / bust lines): the nearest anchor's polylines, each drawn only when the body's level reaches the tag
 *     of the detail (lifter_parts.mjs DETAIL_LEVEL: pec muscle >= 2, abs >= 3, abs edge >= 4, chest fold + male navel fat >= 2,
 *     belly line fat >= 3, female bust / cleavage / navel always), each point's x mapped by the ratio of the half widths
 *     of this torso and the anchor's torso in that row, pulled in to 2 px from the shirt's edge; drawn as single-pixel steps.
 *   arms: part widths (upper, fore, hand) = blend of the anchors' set widths; base set = nearest anchor's; rows resized (first 2 and
 *     last 2 chars of a row's content kept, interior resampled, leading dots kept, drawn details 5-9 kept whole); the inner
 *     edges of fore and hand keep their offset from the upper arm's inner edge. armX = blend of the anchors' armX (stored in ANCHORS), rounded like every blend.
 *   legs: thigh, shin, shoe widths = blend; base set = nearest anchor's; resized like arms (the lace row is rebuilt);
 *     legX = 52 - thigh width.
 *   gap rule: in rows 34-83 the gap between the arm's inner edge and the torso / shorts edge is 0 or >= 2 px; a 1 px gap is closed
 *     by moving that row's edge 1 px outward (the cloth is then shaded again).
 *   head, neck, beard: lifter_heads.mjs. Parts are put together as docs/moodboard/body-comp/drawn/drawn.mjs does at rest.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { png, decode } from '../moodboard/png.mjs';
import { ARMS, LEGS, ANCHORS, COL, PIVOT_ROWS, LINE, LITE, DETAIL_LEVEL } from './lifter_parts.mjs';
import { headGrid, headPixels, beardGrid, neckFor, sourceRaw, extent, width as rowWidth, red, green, LIP_COL, BLUSH_COL, LIP_HEX, BLUSH_HEX } from './lifter_heads.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '..', '..');
const OUT = path.join(ROOT, 'assets/body/parts');
const CW = 104, CH = 128, AW = 5 * CW, AH = 10 * CH;
const T0 = Date.now();
const MIN_SLIT = 5;                                   // a slit between arm and cloth shorter than this many rows is closed

/* ---------------------------------------------------------------- small helpers */
const stepAt = (steps, r) => { let v = steps[0][1]; for (const [from, x] of steps) if (r >= from) v = x; return v; };
const edgesOf = (steps, r0, r1) => { const e = []; for (let r = r0; r <= r1; r++) e.push(stepAt(steps, r)); return e; };
const parseRows = (s) => s.split('\n').filter((l) => l.length).map((l) => l.split(''));
const sexKey = (sex, a, b) => sex + a + b;                         // 'M04' = male, fat 0, muscle 4
const nearestKey = (sex, f, m) => sexKey(sex, f >= 2 ? 4 : 0, m >= 2 ? 4 : 0);
/* blend of a number per anchor, whole px, half up (integers: weights are n / 16) */
function blend(sex, f, m, q) {
  const N = (4 - f) * (4 - m) * q(sexKey(sex, 0, 0)) + (4 - f) * m * q(sexKey(sex, 0, 4)) + f * (4 - m) * q(sexKey(sex, 4, 0)) + f * m * q(sexKey(sex, 4, 4));
  return Math.floor((N + 8) / 16);
}
const blendF = (sex, f, m, q) => ((4 - f) * (4 - m) * q(sexKey(sex, 0, 0)) + (4 - f) * m * q(sexKey(sex, 0, 4)) + f * (4 - m) * q(sexKey(sex, 4, 0)) + f * m * q(sexKey(sex, 4, 4))) / 16;

/* ---------------------------------------------------------------- the sets as grids */
const SETS = { arm: {}, leg: {} };
for (const [k, s] of Object.entries(ARMS)) SETS.arm[k] = Object.fromEntries(Object.entries(s).map(([p, g]) => [p, { dx: g.dx, y0: g.y0, rows: parseRows(g.rows) }]));
for (const [k, s] of Object.entries(LEGS)) SETS.leg[k] = Object.fromEntries(Object.entries(s).map(([p, g]) => [p, { dx: g.dx, y0: g.y0, rows: parseRows(g.rows) }]));
const setWidth = (set, part) => set[part].rows[0].length;
for (const grp of Object.values(SETS)) for (const [k, s] of Object.entries(grp)) for (const [p, g] of Object.entries(s)) if (g.rows.some((r) => r.length !== g.rows[0].length)) throw new Error(`uneven grid ${k}.${p}`);

/* ---------------------------------------------------------------- resizing a part (arm, leg) to a new width */
const isDetail = (ch) => ch >= '5' && ch <= '9';
function resampleContent(content, newLen) {
  const c = content.length;
  if (newLen === c) return content;
  const first = content.slice(0, 2), last = content.slice(c - 2), interior = content.slice(2, c - 2);
  const tones = [], dets = [];
  for (const ch of interior) { if (isDetail(ch)) dets.push({ before: tones.length, ch }); else tones.push(ch); }
  let nT = newLen - 4 - dets.length;
  if (nT < 0) { dets.length = 0; nT = newLen - 4; }
  const out = [];
  for (let i = 0; i < nT; i++) out.push(tones.length ? tones[Math.min(tones.length - 1, Math.floor((i + 0.5) * tones.length / nT))] : first[1]);
  let k = 0;
  for (const d of dets) { const p = tones.length ? Math.round(d.before * nT / tones.length) : 0; out.splice(Math.min(out.length, p + k), 0, d.ch); k++; }
  return first + out.join('') + last;
}
/* the shoe's lace row (l g l g ... e g e g ... e e) is rebuilt, not resampled */
function laceRow(content, newLen) {
  const m = content.length, S = content.slice(2, m - 2);
  if (content.slice(0, 2) !== '#c' || content.slice(m - 2) !== 'cc') return null;
  let p = 0; while (p < S.length && S[p] === (p % 2 === 0 ? 'l' : 'g')) p++;
  const R = S.slice(p); let a = 0; while (a < R.length && R[a] === (a % 2 === 0 ? 'e' : 'g')) a++;
  if (p < 3 || a < 3 || /[^e]/.test(R.slice(a))) return null;
  const mi = m - 4, ni = newLen - 4;
  let p2 = Math.round(p * ni / mi), a2 = Math.round(a * ni / mi);
  if (p2 + a2 > ni - 1) a2 = Math.max(0, ni - 1 - p2);
  let out = '';
  for (let i = 0; i < p2; i++) out += i % 2 === 0 ? 'l' : 'g';
  for (let i = 0; i < a2; i++) out += i % 2 === 0 ? 'e' : 'g';
  return '#c' + out + 'e'.repeat(ni - p2 - a2) + 'cc';
}
function resizeRows(rows, newW, isShoe) {
  const W = rows[0].length, delta = newW - W;
  return rows.map((row) => {
    const s = row.join('');
    let d = 0; while (d < W && s[d] === '.') d++;
    let t = 0; while (t < W - d && s[W - 1 - t] === '.') t++;
    const content = s.slice(d, W - t), c = content.length;
    let newLen = c + delta, lead = d, tr = t;
    if (c <= 4) newLen = c;
    else if (newLen < 4) newLen = 4;
    lead = newW - tr - newLen; if (lead < 0) { lead = 0; tr = newW - newLen; }

    if (lead > d) { lead = d; tr = newW - lead - newLen; }
    const body = (isShoe && laceRow(content, newLen)) || resampleContent(content, newLen);
    return ('.'.repeat(lead) + body + '.'.repeat(tr)).split('');
  });
}

/* ---------------------------------------------------------------- cloth grids from per-row edges (the rules of draft.mjs) */
function torsoGrid(edges) {
  const x0min = Math.min(...edges), W = 104 - 2 * x0min, rows = [];
  for (let r = 32; r <= 67; r++) {
    const x0 = edges[r - 32], w = 104 - 2 * x0, lw = Math.round(w * 0.2), dm = Math.round(w * 0.28), mu = w - 2 - lw - dm;
    let s;
    if (r === 32) s = '..' + '#'.repeat(w - 4) + '..';
    else if (r === 33) s = '.' + 'h'.repeat(w - 2) + '.';
    else if (r <= 35) s = 'u' + 'x'.repeat(lw) + 'w'.repeat(mu) + 'u'.repeat(dm) + 'm';
    else if (r === 67) s = 'h' + 'u'.repeat(lw) + 'm'.repeat(mu) + 'h'.repeat(dm) + 'h';
    else s = 'm' + 'w'.repeat(lw) + 'u'.repeat(mu) + 'm'.repeat(dm) + 'h';
    const pad = '.'.repeat(x0 - x0min);
    rows.push((pad + s + pad).split(''));
  }
  return { x: x0min, y0: 32, W, rows };
}
function shortsGrid(edges) {
  const x0min = Math.min(...edges), W = 104 - 2 * x0min, rows = [];
  for (let r = 68; r <= 83; r++) {
    const x0 = edges[r - 68], w = 104 - 2 * x0, lw = Math.round(w * 0.2), dm = Math.round(w * 0.3), mu = w - 2 - lw - dm;
    let s;
    if (r === 68) s = 'j' + 't'.repeat(lw) + 'p'.repeat(mu) + 'j'.repeat(dm) + 'i';
    else if (r === 83) s = 'f' + 'j'.repeat(lw) + 'i'.repeat(mu) + 'f'.repeat(dm) + 'f';
    else s = 'i' + 'p'.repeat(lw) + 'j'.repeat(mu) + 'i'.repeat(dm) + 'f';
    const pad = '.'.repeat(x0 - x0min), row = (pad + s + pad).split('');
    if (r >= 70) row[51 - x0min] = LINE[row[51 - x0min]];                           // seam
    if (r >= 81) for (const x of [50, 51, 52, 53]) if (r === 83 || x === 51 || x === 52) row[x - x0min] = 'f';   // split between the legs
    rows.push(row);
  }
  return { x: x0min, y0: 68, W, rows };
}
function plot(g, pts, fn) {
  const set = (x, y) => {
    for (const X of [x, 103 - x]) { const c = X - g.x, r = y - g.y0; if (r < 0 || r >= g.rows.length || c < 0 || c >= g.W) continue; const ch = g.rows[r][c]; if (ch !== '.' && ch !== '#') g.rows[r][c] = fn(ch); }
  };
  for (let i = 0; i < pts.length; i++) {
    const [x1, y1] = pts[i], [x2, y2] = pts[i + 1] || pts[i];
    const n = Math.max(Math.abs(x2 - x1), Math.abs(y2 - y1), 1);
    for (let k = 0; k <= n; k++) set(Math.round(x1 + (x2 - x1) * k / n), Math.round(y1 + (y2 - y1) * k / n));
  }
}
const removeNicks = (e) => { for (let i = 1; i < e.length - 1; i++) if (e[i - 1] === e[i + 1] && e[i] !== e[i - 1]) e[i] = e[i - 1]; return e; };

/* ---------------------------------------------------------------- mirroring and colour codes */
const isTone = (ch) => ch !== '.' && ch !== '#' && !isDetail(ch);
function mirrorKeepLight(g) {
  return g.map((row) => { const tones = row.filter(isTone), m = [...row].reverse(); let k = 0; return m.map((ch) => (isTone(ch) ? tones[k++] : ch)); });
}
const code = (ch) => (ch >= '0' && ch <= '4' ? (1 << 8) | +ch : isDetail(ch) ? (1 << 8) | (+ch - 5) : COL[ch]);
const INK = 0;
const ORDER = { thigh: 1, shin: 1.1, shoe: 1.2, shorts: 2, torso: 3, head: 4, upper: 5, fore: 6, hand: 7 };

/* ---------------------------------------------------------------- one body */
function buildBody(sex, f, m) {
  const A = (k) => ANCHORS[k], nk = nearestKey(sex, f, m), near = A(nk), notes = [];
  /* torso and shorts edges */
  const aT = {}, aS = {};
  for (const k of Object.keys(ANCHORS)) { aT[k] = edgesOf(ANCHORS[k].torso, 32, 67); aS[k] = edgesOf(ANCHORS[k].shorts, 68, 83); }
  const tE = removeNicks(aT[nk].map((_, i) => blend(sex, f, m, (k) => aT[k][i])));
  const sE = removeNicks(aS[nk].map((_, i) => blend(sex, f, m, (k) => aS[k][i])));
  /* arms */
  const armSet = SETS.arm[near.arm], armW = {};
  const base = {};
  for (const p of ['upper', 'fore', 'hand']) armW[p] = blend(sex, f, m, (k) => setWidth(SETS.arm[ANCHORS[k].arm], p));
  const cover = blend(sex, f, m, (k) => ANCHORS[k].cover);
  const armX = blend(sex, f, m, (k) => ANCHORS[k].armX);          // blended like every other measure: the shoulders step evenly
  const arm = {};
  for (const p of ['upper', 'fore', 'hand']) {
    const s = armSet[p], w0 = s.rows[0].length, w1 = armW[p];
    const rows = w1 === w0 ? s.rows.map((r) => r.slice()) : resizeRows(s.rows, w1, false);
    const inner0 = (s.dx + w0 - 1) - (armSet.upper.dx + setWidth(armSet, 'upper') - 1);
    const dx = p === 'upper' ? s.dx : inner0 + (armSet.upper.dx + armW.upper - 1) - (w1 - 1);
    arm[p] = { dx, y0: s.y0, rows, w: w1, resized: w1 !== w0 };
  }
  /* legs */
  const legSet = SETS.leg[near.leg], legW = {};
  for (const p of ['thigh', 'shin', 'shoe']) legW[p] = blend(sex, f, m, (k) => setWidth(SETS.leg[ANCHORS[k].leg], p));
  const legX = 52 - legW.thigh, leg = {};
  for (const p of ['thigh', 'shin', 'shoe']) {
    const s = legSet[p], w0 = s.rows[0].length, w1 = legW[p];
    const rows = w1 === w0 ? s.rows.map((r) => r.slice()) : resizeRows(s.rows, w1, p === 'shoe');
    const inner0 = (s.dx + w0 - 1) - (legSet.thigh.dx + setWidth(legSet, 'thigh') - 1);
    const dx = p === 'thigh' ? s.dx : inner0 + (legSet.thigh.dx + legW.thigh - 1) - (w1 - 1);
    leg[p] = { dx, y0: s.y0, rows, w: w1, resized: w1 !== w0 };
  }
  /* one-row nicks on the outer outline where parts meet (a resized fore arm against the upper arm): the part's row grows or loses
     the outer pixels, so the row takes the value of its two equal neighbours (inner edges stay) */
  let limbNicks = 0;
  {
    const limbs = [...['upper', 'fore', 'hand'].map((p) => [arm[p], armX]), ...['thigh', 'shin', 'shoe'].map((p) => [leg[p], legX])];
    const lead = (row) => { let d = 0; while (d < row.length && row[d] === '.') d++; return d; };
    const leftAt = (Y) => {
      let best = 999;
      for (const [a, bx] of limbs) { const i = Y - a.y0; if (i >= 0 && i < a.rows.length) best = Math.min(best, bx + a.dx + lead(a.rows[i])); }
      if (Y >= 32 && Y <= 67) best = Math.min(best, tE[Y - 32]); else if (Y >= 68 && Y <= 83) best = Math.min(best, sE[Y - 68]);
      return best;
    };
    for (let pass = 0; pass < 4; pass++) {
      let changed = 0;
      for (let Y = 35; Y < 119; Y++) {
        const a = leftAt(Y - 1), c = leftAt(Y + 1), mm = leftAt(Y);
        if (a !== c || mm === a || mm > 900 || a > 900) continue;
        for (const [part, bx] of limbs) {
          const i = Y - part.y0; if (i < 0 || i >= part.rows.length) continue;
          const row = part.rows[i], d = lead(row), x = bx + part.dx + d; if (x !== mm) continue;
          const delta = Math.abs(mm - a); let s = row.join('');
          if (mm > a) { if (d < delta) continue; s = '.'.repeat(d - delta) + '#' + s[d + 1].repeat(delta) + s.slice(d + 1); }
          else s = '.'.repeat(d + delta) + '#' + s.slice(d + 1 + delta);
          part.rows[i] = s.split(''); changed++; limbNicks++;
        }
      }
      if (!changed) break;
    }
  }
  /* the arm's inner edge per row, and the outer edge */
  const armInner = (r) => { let best = -1; for (const p of ['upper', 'fore', 'hand']) { const a = arm[p], i = r - a.y0; if (i < 0 || i >= a.rows.length) continue; const row = a.rows[i]; for (let c = row.length - 1; c >= 0; c--) if (row[c] !== '.') { best = Math.max(best, armX + a.dx + c); break; } } return best; };
  let outer = 999;
  for (const p of ['upper', 'fore', 'hand']) { const a = arm[p]; for (const row of a.rows) { const c = row.findIndex((ch) => ch !== '.'); if (c >= 0) outer = Math.min(outer, armX + a.dx + c); } }
  /* the gap rule */
  let gapFixes = 0;
  for (let r = 34; r <= 83; r++) {
    const inner = armInner(r); if (inner < 0) continue;
    const E = r <= 67 ? tE : sE, i = r <= 67 ? r - 32 : r - 68;
    if (E[i] - inner - 1 === 1) { E[i]--; gapFixes++; }
  }
  /* a short slit (2 px or more wide, fewer than MIN_SLIT rows) between the arm and the shirt or shorts reads as a dark pinhole: closed */
  const gapAt = (r) => { const inner = armInner(r); if (inner < 0) return 0; const E = r <= 67 ? tE : sE, i = r <= 67 ? r - 32 : r - 68; return E[i] - inner - 1; };
  const gapRuns = [];
  for (let r = 34; r <= 83; r++) if (gapAt(r) >= 2) { const last = gapRuns[gapRuns.length - 1]; if (last && last.to === r - 1) last.to = r; else gapRuns.push({ from: r, to: r }); }
  let slitsClosed = 0;
  for (const run of gapRuns) if (run.to - run.from + 1 < MIN_SLIT) {
    for (let r = run.from; r <= run.to; r++) { const inner = armInner(r), E = r <= 67 ? tE : sE, i = r <= 67 ? r - 32 : r - 68; E[i] = inner + 1; slitsClosed++; }
  }
  const tg = torsoGrid(tE), sg = shortsGrid(sE);
  /* details of the nearest anchor, mapped onto this torso */
  const aEdge = aT[nk];
  let pulled = 0;
  for (const [kind, pts, tag] of near.details) {
    const [axis, need] = DETAIL_LEVEL[tag]; if ((axis === 'm' ? m : f) < need) continue;      // a detail appears only when the body reaches its level
    const mp = pts.map(([x, y]) => {
      if (x === 51) return [51, y];
      const hwA = 52 - aEdge[y - 32], hwT = 52 - tE[y - 32];
      let nx = Math.round(51.5 - (51.5 - x) * (hwT / hwA));
      if (nx < tE[y - 32] + 2) { nx = tE[y - 32] + 2; pulled++; }
      return [Math.min(nx, 51), y];
    });
    plot(tg, mp, (ch) => (kind === 'line' ? LINE : LITE)[ch] || ch);
  }
  return { sex, f, m, nk, near, tE, sE, tg, sg, arm, armX, leg, legX, cover, outer, gapFixes, pulled, armInner, limbNicks, gapRuns, slitsClosed };
}

/* ---------------------------------------------------------------- put the parts together (drawn.mjs at rest) */
function render(b) {
  const parts = [];
  parts.push({ kind: 'torso', g: b.tg.rows, x0: b.tg.x, y0: 32, order: ORDER.torso });
  parts.push({ kind: 'shorts', g: b.sg.rows, x0: b.sg.x, y0: 68, order: ORDER.shorts });
  for (const side of ['L', 'R']) {
    const add = (set, baseX, kind) => {
      const s = set[kind]; let g = s.rows; const w = g[0].length; let x0 = baseX + s.dx;
      if (side === 'R') { g = mirrorKeepLight(g); x0 = 103 - (x0 + w - 1); }
      parts.push({ kind, side, g, x0, y0: s.y0, order: ORDER[kind] });
    };
    for (const k of ['thigh', 'shin', 'shoe']) add(b.leg, b.legX, k);
    for (const k of ['upper', 'fore', 'hand']) add(b.arm, b.armX, k);
  }
  const W = CW, H = CH, owner = new Int16Array(W * H).fill(-1), codeA = new Int32Array(W * H).fill(-1);
  const list = parts.map((p, i) => [p, i]).sort((a, c) => a[0].order - c[0].order);
  for (const [p, pi] of list) {
    p.g.forEach((row, gy) => row.forEach((ch, gx) => {
      if (ch === '.') return; const X = p.x0 + gx, Y = p.y0 + gy; if (X < 0 || Y < 0 || X >= W || Y >= H) return;
      const k = Y * W + X; owner[k] = pi; codeA[k] = code(ch);
    }));
  }
  const headAt = parts.length, front = new Set(list.filter(([p]) => p.order > ORDER.head).map(([, i]) => i));
  for (const [x, y, cd] of headPixels(b.sex, b.f, b.m)) { const k = y * W + x; if (owner[k] >= 0 && front.has(owner[k])) continue; owner[k] = headAt; codeA[k] = cd; }
  const N4 = [[1, 0], [-1, 0], [0, 1], [0, -1]], at = (X, Y) => (X < 0 || Y < 0 || X >= W || Y >= H ? -1 : owner[Y * W + X]);
  const ink = [];
  for (let Y = 0; Y < H; Y++) for (let X = 0; X < W; X++) {
    const k = Y * W + X; if (owner[k] < 0 || owner[k] === headAt || codeA[k] === INK) continue;
    if (N4.some(([a, d]) => at(X + a, Y + d) < 0)) ink.push(k);
  }
  for (const k of ink) codeA[k] = INK;
  const slits = [];
  for (let Y = 34; Y < H; Y++) for (let X = 1; X < W - 1; X++) {
    const k = Y * W + X; if (owner[k] >= 0 || owner[k - 1] < 0 || owner[k + 1] < 0) continue;
    owner[k] = owner[k - 1]; codeA[k] = INK; slits.push([X, Y]);
  }
  return { parts, owner, code: codeA, headAt, inked: ink.length, slits };
}

/* ---------------------------------------------------------------- checks of one cell (drawn.mjs checks) */
function cellChecks(r) {
  const W = CW, H = CH, res = { gaps1: 0, mirror: true, headMirror: true, edge: false, nicks: 0 };
  const op = (X, Y) => X >= 0 && X < W && Y >= 0 && Y < H && r.owner[Y * W + X] >= 0;
  for (let Y = 0; Y < 32; Y++) for (let X = 0; X < W; X++) if (op(X, Y) !== op(W - 1 - X, Y)) res.headMirror = false;
  for (let Y = 34; Y < H; Y++) {
    for (let X = 1; X < W - 1; X++) if (!op(X, Y) && op(X - 1, Y) && op(X + 1, Y)) res.gaps1++;
    for (let X = 0; X < W; X++) {
      if (op(X, Y) !== op(W - 1 - X, Y)) res.mirror = false;
      const ink = op(X, Y) && r.code[Y * W + X] === INK, ink2 = op(W - 1 - X, Y) && r.code[Y * W + W - 1 - X] === INK;
      if (ink !== ink2) res.mirror = false;
    }
    if (op(0, Y) && r.code[Y * W] !== INK) res.edge = true;
    if (op(W - 1, Y) && r.code[Y * W + W - 1] !== INK) res.edge = true;
  }
  for (let Y = 35; Y < H - 1; Y++) {
    const left = (y) => { for (let X = 0; X < W; X++) if (op(X, y)) return X; return -1; };
    const a = left(Y - 1), mm = left(Y), c = left(Y + 1);
    if (a >= 0 && mm >= 0 && c >= 0 && a === c && Math.abs(mm - a) >= 1 && Y < 120) res.nicks++;
  }
  return res;
}

/* ---------------------------------------------------------------- build all 50 */
const cellPos = (sex, f, m) => [f, sex === 'F' ? 5 + m : m];
const SEXES = ['M', 'F'], ALL = [];
for (const sex of SEXES) for (let m = 0; m < 5; m++) for (let f = 0; f < 5; f++) ALL.push([sex, f, m]);
const nameOf = (sex, f, m) => `${sex}${f}${m}`;
const R = {};                                        // name -> { b, r, head, ck, meas }
const atlas = new Int32Array(AW * AH).fill(-1);
const beardImg = new Uint32Array(AW * AH);
const neckCells = [];
for (const [sex, f, m] of ALL) {
  const b = buildBody(sex, f, m), r = render(b), head = headGrid(sex, f, m), ck = cellChecks(r);
  const [cx, cy] = cellPos(sex, f, m);
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) atlas[(cy * CH + y) * AW + cx * CW + x] = r.code[y * CW + x];
  const bg = beardGrid(sex, f, m, head);
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) if (bg[y][x] !== -1) beardImg[(cy * CH + y) * AW + cx * CW + x] = bg[y][x];
  const nk = neckFor(f, m); if (nk.on) neckCells.push(nameOf(sex, f, m));
  /* measures */
  const rowExt = (y) => { let l = -1, rr = -1; for (let x = 0; x < CW; x++) if (r.owner[y * CW + x] >= 0) { if (l < 0) l = x; rr = x; } return l < 0 ? 0 : rr - l + 1; };
  const mx = (a, c, fn) => { let v = -1e9; for (let y = a; y <= c; y++) v = Math.max(v, fn(y)); return v; };
  const mn = (a, c, fn) => { let v = 1e9; for (let y = a; y <= c; y++) v = Math.min(v, fn(y)); return v; };
  const tw = (y) => 104 - 2 * b.tE[y - 32], sw = (y) => 104 - 2 * b.sE[y - 68];
  const meas = {
    shoulders: mx(36, 44, rowExt), chest: mx(36, 50, tw), waist: mn(50, 67, tw), hip: mx(68, 83, sw),
    upper: b.arm.upper.w, fore: b.arm.fore.w, hand: b.arm.hand.w, thigh: b.leg.thigh.w,
    head: mx(4, 16, (y) => rowWidth(head[y])), neck: rowWidth(head[30]),
  };
  R[nameOf(sex, f, m)] = { sex, f, m, b, r, head, ck, meas, cell: [cx, cy] };
}

/* ---------------------------------------------------------------- palette and files */
const idxPal = decode(fs.readFileSync(path.join(ROOT, 'assets/body/index/palette.png')));
const hex = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
for (const c of [LIP_COL, BLUSH_COL]) if (c < idxPal.w && idxPal.data[c * 4 + 3]) throw new Error(`palette column ${c} is not free`);
const PW = Math.max(idxPal.w, LIP_COL + 1, BLUSH_COL + 1);
const palPixel = (x, y) => {
  if (x < idxPal.w) { const i = (y * idxPal.w + x) * 4; return [idxPal.data[i], idxPal.data[i + 1], idxPal.data[i + 2], idxPal.data[i + 3]]; }
  if (y === 0 && x === LIP_COL) return [...hex(LIP_HEX), 255];
  if (y === 0 && x === BLUSH_COL) return [...hex(BLUSH_HEX), 255];
  return [0, 0, 0, 0];
};
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, 'palette.png'), png(PW, idxPal.h, palPixel));
fs.writeFileSync(path.join(OUT, 'body.png'), png(AW, AH, (x, y) => { const c = atlas[y * AW + x]; return c < 0 ? [0, 0, 0, 0] : [c >> 8, c & 255, 0, 255]; }));
fs.writeFileSync(path.join(OUT, 'beard.png'), png(AW, AH, (x, y) => { const v = beardImg[y * AW + x]; return [v >>> 24, (v >>> 16) & 255, (v >>> 8) & 255, v & 255]; }));

/* ---------------------------------------------------------------- the check tables */
const out = [], fails = [];
const P = (s = '') => { out.push(s); console.log(s); };
const pad = (v, n) => String(v).padStart(n);
const MEAS = ['shoulders', 'chest', 'waist', 'hip', 'upper', 'fore', 'hand', 'thigh', 'head', 'neck'];
const checks = { must: {}, report: {} };

/* a: anchors against the earlier mockup atlas */
{
  const old = decode(fs.readFileSync(path.join(ROOT, 'docs/moodboard/body-comp/drawn/out/body.png')));
  const oldPal = decode(fs.readFileSync(path.join(ROOT, 'docs/moodboard/body-comp/drawn/out/palette.png')));
  const colOf = (pal, g, c) => { const row = g === 0 ? 0 : g, i = (row * pal.w + c) * 4; return c < pal.w && pal.data[i + 3] ? pal.data[i] + ',' + pal.data[i + 1] + ',' + pal.data[i + 2] : g === 1 ? `skin${c}` : 'none'; };
  const newPal = decode(fs.readFileSync(path.join(OUT, 'palette.png')));
  const res = {};
  P('a. MUST  the 8 anchors against docs/moodboard/body-comp/drawn/out/body.png (differing px, compared through the two palettes)');
  for (const k of Object.keys(ANCHORS)) {
    const c = R[k], [cx, cy] = c.cell; let diff = 0, codeDiff = 0; const at = [];
    for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
      const i = ((cy * CH + y) * old.w + cx * CW + x) * 4, a = old.data[i + 3] ? [old.data[i], old.data[i + 1]] : null, bC = atlas[(cy * CH + y) * AW + cx * CW + x], b2 = bC < 0 ? null : [bC >> 8, bC & 255];
      if (!a && !b2) continue;
      if (!a || !b2) { diff++; if (at.length < 5) at.push([x, y]); continue; }
      if (a[0] !== b2[0] || a[1] !== b2[1]) { codeDiff++; if (colOf(oldPal, a[0], a[1]) !== colOf(newPal, b2[0], b2[1])) { diff++; if (at.length < 5) at.push([x, y]); } }
    }
    res[k] = { differing: diff, codeNumberOnly: codeDiff, at };
    if (diff) fails.push(`a: anchor ${k} differs in ${diff} px, e.g. ${JSON.stringify(at)}`);
  }
  P('   ' + Object.entries(res).map(([k, v]) => `${k} ${v.differing}${v.codeNumberOnly ? ` (+${v.codeNumberOnly} same colour, other column)` : ''}`).join('   '));
  checks.must.anchors = res;
}

/* b: structure */
{
  P('\nb. MUST  structure per cell (all 50)');
  const palRow0 = new Set(); for (let x = 0; x < newPalW(); x++) if (palPixel(x, 0)[3]) palRow0.add(x);
  function newPalW() { return PW; }
  const res = {}; let bad = 0;
  for (const [sex, f, m] of ALL) {
    const c = R[nameOf(sex, f, m)], ck = c.ck; let badCol = 0, badGroup = 0;
    for (let i = 0; i < c.r.code.length; i++) { const cd = c.r.code[i]; if (cd < 0) continue; const g = cd >> 8, col = cd & 255; if (g > 1) badGroup++; else if (g === 0 && !palRow0.has(col)) badCol++; else if (g === 1 && col > 4) badCol++; }
    const gapRule = c.r.slits.filter(([, y]) => y >= 34 && y <= 83).length;
    const rec = { mirror: ck.mirror, headMirror: ck.headMirror, edgeInk: !ck.edge, slits1px: ck.gaps1, nicks: ck.nicks, gapRuleViolations: gapRule, badColumns: badCol, badGroups: badGroup, outerEdge: c.b.outer, gapFixes: c.b.gapFixes, slitRowsClosed: c.b.slitsClosed, limbNickFixes: c.b.limbNicks };
    res[nameOf(sex, f, m)] = rec;
    const ok = rec.mirror && rec.headMirror && rec.edgeInk && !rec.slits1px && !rec.nicks && !gapRule && !badCol && !badGroup && rec.outerEdge >= 2;
    if (!ok) { bad++; fails.push(`b: ${nameOf(sex, f, m)} ${JSON.stringify(rec)}`); }
  }
  P(`   cells failing: ${bad} of 50.  Gap-rule edge moves (cells with any): ` + Object.entries(res).filter(([, v]) => v.gapFixes).map(([k, v]) => `${k}:${v.gapFixes}`).join(' ') || 'none');
  P('   short slits closed (rows, cells): ' + (Object.entries(res).filter(([, v]) => v.slitRowsClosed).map(([k, v]) => k + ':' + v.slitRowsClosed).join(' ') || 'none') + '; limb outline nicks repaired: ' + (Object.entries(res).filter(([, v]) => v.limbNickFixes).map(([k, v]) => k + ':' + v.limbNickFixes).join(' ') || 'none'));
  P('   mirror / headMirror / edgeInk true for all: ' + Object.values(res).every((v) => v.mirror && v.headMirror && v.edgeInk) + '; 1px slits total ' + Object.values(res).reduce((s, v) => s + v.slits1px, 0) + '; nicks total ' + Object.values(res).reduce((s, v) => s + v.nicks, 0) + '; gap-rule violations total ' + Object.values(res).reduce((s, v) => s + v.gapRuleViolations, 0) + '; bad columns/groups ' + Object.values(res).reduce((s, v) => s + v.badColumns + v.badGroups, 0) + '; min outer arm x ' + Math.min(...Object.values(res).map((v) => v.outerEdge)));
  checks.must.structure = res;
}

/* c / d: monotonic and even */
{
  const val = (sex, f, m, k) => R[nameOf(sex, f, m)].meas[k];
  const anchorVal = (sex, k) => (key) => R[key].meas[k];
  const lines = [];
  for (const sex of SEXES) for (const k of MEAS) {
    for (let m = 0; m < 5; m++) lines.push({ sex, k, axis: 'fat', fixed: m, v: [0, 1, 2, 3, 4].map((f) => val(sex, f, m, k)), e: [0, 1, 2, 3, 4].map((f) => blendF(sex, f, m, anchorVal(sex, k))) });
    for (let f = 0; f < 5; f++) lines.push({ sex, k, axis: 'muscle', fixed: f, v: [0, 1, 2, 3, 4].map((m) => val(sex, f, m, k)), e: [0, 1, 2, 3, 4].map((m) => blendF(sex, f, m, anchorVal(sex, k))) });
  }
  const drops = [], excused = [];
  for (const L of lines) for (let i = 0; i < 4; i++) if (L.v[i + 1] < L.v[i]) {
    const rec = `${L.sex} ${L.k} along ${L.axis} (${L.axis === 'fat' ? 'muscle' : 'fat'} ${L.fixed}) step ${i}->${i + 1}: ${L.v[i]} -> ${L.v[i + 1]}`;
    if (L.e[i + 1] < L.e[i] - 1e-9) excused.push(rec + `  [anchors themselves go down: blend ${L.e[i].toFixed(1)} -> ${L.e[i + 1].toFixed(1)}]`); else { drops.push(rec); fails.push('c: ' + rec); }
  }
  P('\nc. MUST  monotonic: every measure along every fat line and muscle line never goes down, except where the anchors go down');
  P(`   lines checked ${lines.length}; drops not caused by anchors: ${drops.length}; excused (anchor caused): ${excused.length}`);
  for (const d of drops) P('   FAIL ' + d);
  for (const d of excused) P('   excused ' + d);
  checks.must.monotonic = { lines: lines.length, drops, excused };

  P('\nd. REPORT  evenness: the 4 steps along each line and (max - min); lines with spread > 2 px are flagged *');
  const flagged = [];
  for (const sex of SEXES) {
    P(`   ${sex === 'M' ? 'male' : 'female'}`);
    for (const k of MEAS) for (const axis of ['fat', 'muscle']) {
      const parts = [];
      for (const L of lines.filter((l) => l.sex === sex && l.k === k && l.axis === axis)) {
        const st = [0, 1, 2, 3].map((i) => L.v[i + 1] - L.v[i]), spread = Math.max(...st) - Math.min(...st);
        if (spread > 2) flagged.push({ sex, measure: k, axis, fixed: L.fixed, steps: st, spread });
        parts.push(`${st.map((s) => pad(s, 3)).join('')}|${pad(spread, 2)}${spread > 2 ? '*' : ' '}`);
      }
      P(`     ${k.padEnd(9)} along ${axis.padEnd(6)} (${axis === 'fat' ? 'muscle' : 'fat'} 0..4)  ${parts.join('  ')}`);
    }
  }
  P(`   flagged lines (spread > 2 px): ${flagged.length} of ${lines.length}`);
  const shoLines = lines.filter((l) => l.k === 'shoulders'), shoSpread = Math.max(...shoLines.map((L) => { const st = [0, 1, 2, 3].map((i) => L.v[i + 1] - L.v[i]); return Math.max(...st) - Math.min(...st); }));
  P(`   shoulders: ${shoLines.length} lines, worst (max step - min step) = ${shoSpread} px${shoSpread <= 2 ? '  ok' : '  TOO UNEVEN'}`);
  if (shoSpread > 2) fails.push('d: shoulders spread ' + shoSpread);
  checks.report.evenness = { flagged, total: lines.length };
}

/* e: per cell */
{
  P('\ne. REPORT  per cell (px): shoulders chest waist hip | arm upper/fore/hand | thigh | head neck | shoulders:hip | female head and shoulders minus male');
  P('   cell  base   sho  che  wai  hip |  U   F   H | thi | head neck | sh:hip | F-M head  F-M sho  cover armX legX');
  const perCell = {};
  for (const [sex, f, m] of ALL) {
    const c = R[nameOf(sex, f, m)], z = c.meas;
    let hm = '', sm = '';
    if (sex === 'F') { const mm = R[nameOf('M', f, m)].meas; hm = z.head - mm.head; sm = z.shoulders - mm.shoulders; }
    P(`   ${nameOf(sex, f, m)}  ${c.b.nk}  ${pad(z.shoulders, 4)} ${pad(z.chest, 4)} ${pad(z.waist, 4)} ${pad(z.hip, 4)} | ${pad(z.upper, 2)}  ${pad(z.fore, 2)}  ${pad(z.hand, 2)} | ${pad(z.thigh, 3)} | ${pad(z.head, 4)} ${pad(z.neck, 4)} | ${(z.shoulders / z.hip).toFixed(2)}   | ${pad(hm, 5)}    ${pad(sm, 5)}    ${c.b.cover}   ${pad(c.b.armX, 3)}  ${pad(c.b.legX, 3)}`);
    perCell[nameOf(sex, f, m)] = { base: c.b.nk, ...z, shouldersOverHip: +(z.shoulders / z.hip).toFixed(3), cover: c.b.cover, armX: c.b.armX, legX: c.b.legX, armResized: ['upper', 'fore', 'hand'].filter((p) => c.b.arm[p].resized), legResized: ['thigh', 'shin', 'shoe'].filter((p) => c.b.leg[p].resized), detailsPulledIn: c.b.pulled };
  }
  checks.report.perCell = perCell;
  /* female head at least 4 px narrower than the male head of the same cell in every row 6-29 (must) */
  let worst = 99; const badRows = [];
  for (let f = 0; f < 5; f++) for (let m = 0; m < 5; m++) {
    const hm = R[nameOf('M', f, m)].head, hf = R[nameOf('F', f, m)].head;
    for (let y = 6; y <= 29; y++) { const a = rowWidth(hm[y]), c = rowWidth(hf[y]); if (!a || !c) continue; worst = Math.min(worst, a - c); if (a - c < 4) badRows.push(`${f}${m} row ${y}: ${a} vs ${c}`); }
  }
  P(`\n   MUST  female head <= male head - 4 px in every row 6-29: smallest margin ${worst}${badRows.length ? '  FAIL ' + badRows.slice(0, 6).join('; ') : '  ok'}`);
  if (badRows.length) fails.push('e: female head margin ' + badRows.slice(0, 6).join('; '));
  checks.must.femaleHeadMargin = { smallest: worst, bad: badRows };
}

/* f: cloth colours */
{
  const SETC = { torso: new Set(['x', 'w', 'u', 'm', 'h']), shorts: new Set(['t', 'p', 'j', 'i', 'f']), shoe: new Set(['q', 'l', 'g', 'e', 'c', 'A', 'y', 'o']) };
  const allowed = Object.fromEntries(Object.entries(SETC).map(([k, s]) => [k, new Set([...s].map((ch) => COL[ch]).concat([0]))]));
  const anchorSeen = Object.fromEntries(Object.keys(SETC).map((k) => [k, new Set()]));
  let bad = 0; const examples = [];
  for (const [sex, f, m] of ALL) {
    const c = R[nameOf(sex, f, m)];
    for (let i = 0; i < c.r.code.length; i++) {
      const o = c.r.owner[i]; if (o < 0 || o === c.r.headAt) continue;
      const kind = c.r.parts[o].kind; if (!allowed[kind]) continue;
      const cd = c.r.code[i]; if (cd >> 8 !== 0 || !allowed[kind].has(cd & 255)) { bad++; if (examples.length < 5) examples.push(`${nameOf(sex, f, m)} ${kind} ${i % CW},${Math.floor(i / CW)} code ${cd}`); }
      if (Object.keys(ANCHORS).includes(nameOf(sex, f, m))) anchorSeen[kind].add(cd);
    }
  }
  P(`\nf. MUST  shirt, shorts, shoe pixels use only the fixed colours of x w u m h / t p j i f / q l g e c A y o (+ ink): bad pixels ${bad} ${examples.join('; ')}`);
  P('   columns seen on the 8 anchors: ' + Object.entries(anchorSeen).map(([k, s]) => `${k} [${[...s].sort((a, b) => a - b).join(',')}]`).join('  '));
  if (bad) fails.push('f: cloth colours ' + examples.join('; '));
  checks.must.clothColours = { bad, examples };
}

/* extras: source head self check, neck op, mouth colour */
{
  /* the male heads equal the source heads (assets/body/index/, rows 0-31; rows 30-31 of the neck-op cells excepted) in the atlas just built */
  const sc = { cells: 25, diffs: 0, at: [] };
  for (let f = 0; f < 5; f++) for (let m = 0; m < 5; m++) {
    const g = sourceRaw(f, m, 32), neck = neckCells.includes(nameOf('M', f, m));
    for (let y = 0; y < 32; y++) for (let x = 0; x < CW; x++) {
      if (neck && y >= 30) continue;
      const c = atlas[(m * CH + y) * AW + f * CW + x], o = g[y][x] === -1 ? -1 : (red(g[y][x]) << 8) | green(g[y][x]);
      if (c !== o) { sc.diffs++; if (sc.at.length < 8) sc.at.push([f, m, x, y]); }
    }
  }
  P(`\nSource check: bald rows 0-31 of the 25 male cells from assets/body/index/ against the atlas just built: ${sc.diffs} differing px ${sc.diffs ? JSON.stringify(sc.at) : '(identical)'}`);
  P(`Neck op (rows 30-33 +4 px, fat >= 3 and source neck at row 30 <= 18 px): ${neckCells.length} cells: ${neckCells.join(' ')}`);
  const mouth = {}; let fm = 0;
  for (const [sex, f, m] of ALL) { const g = R[nameOf(sex, f, m)].head; let n = 0; for (const row of g) for (const v of row) if (v !== -1 && red(v) === 0 && green(v) === 2) n++; mouth[nameOf(sex, f, m)] = n; if (sex === 'F') fm += n; }
  P(`Mouth-colour pixels (#2a0e1f, column 2) in the heads: female ${fm} in total (cells ${Object.entries(mouth).filter(([k]) => k[0] === 'F').map(([k, v]) => v).join(',')}); male ${Object.entries(mouth).filter(([k]) => k[0] === 'M').map(([, v]) => v).join(',')}`);
  /* the visor ends (pink, column 14) and a closed head outline, per cell */
  let visorBad = 0;
  for (const [sex, f, m] of ALL) { const g = R[nameOf(sex, f, m)].head; let pink = 0; for (let y = 8; y < 24; y++) for (const v of g[y]) if (v !== -1 && red(v) === 0 && green(v) === 14) pink++; if (pink < 2) visorBad++; }
  P(`Pink visor-end pixels present in every head: ${visorBad === 0}`);
  checks.report.source = sc; checks.report.neckCells = neckCells; checks.report.mouthPixels = mouth; checks.report.visorMissing = visorBad;
  if (sc.diffs) checks.report.sourceNote = 'index/ and lifter/ differ';
}

checks.fails = fails; checks.seconds = (Date.now() - T0) / 1000;
fs.writeFileSync(path.join(OUT, 'checks.json'), JSON.stringify(checks, null, 1));
P(`\n${fails.length ? 'MUST CHECKS FAILED: ' + fails.length : 'all MUST checks pass'}   (${checks.seconds.toFixed(1)} s)   -> ${path.relative(ROOT, OUT).replace(/\\/g, '/')}/`);
if (fails.length) { for (const f of fails.slice(0, 40)) console.log('  FAIL ' + f); process.exit(1); }
