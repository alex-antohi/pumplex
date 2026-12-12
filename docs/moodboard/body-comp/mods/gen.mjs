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
import { png, decode } from '../../../../tools/moodboard/png.mjs';
import { ARMS, LEGS, ANCHORS, COL, PIVOT_ROWS, LINE, LITE, DETAIL_LEVEL } from '../../../../tools/art/lifter_parts.mjs';
import { headGrid, headPixels, beardGrid, neckFor, sourceRaw, extent, width as rowWidth, red, green, LIP_COL, BLUSH_COL, LIP_HEX, BLUSH_HEX } from '../../../../tools/art/lifter_heads.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '..', '..', '..', '..');
const CW = 104, CH = 128, AW = 5 * CW, AH = 10 * CH;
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
export function buildBody(sex, f, m, mods = null) {
  const A = (k) => ANCHORS[k], nk = nearestKey(sex, f, m), near = A(nk), notes = [];
  /* torso and shorts edges */
  const aT = {}, aS = {};
  for (const k of Object.keys(ANCHORS)) { aT[k] = edgesOf(ANCHORS[k].torso, 32, 67); aS[k] = edgesOf(ANCHORS[k].shorts, 68, 83); }
  const tE = removeNicks(aT[nk].map((_, i) => blend(sex, f, m, (k) => aT[k][i])));
  const sE = removeNicks(aS[nk].map((_, i) => blend(sex, f, m, (k) => aS[k][i])));
  /* MODS: torso edges taken from another body (today's), one-row nicks removed */
  if (mods && mods.torsoEdges) { for (let i = 0; i < 36; i++) tE[i] = mods.torsoEdges[i]; removeNicks(tE); }
  /* arms */
  const armSet = SETS.arm[near.arm], armW = {};
  const base = {};
  for (const p of ['upper', 'fore', 'hand']) armW[p] = blend(sex, f, m, (k) => setWidth(SETS.arm[ANCHORS[k].arm], p));
  const cover = blend(sex, f, m, (k) => ANCHORS[k].cover);
  const armX = blend(sex, f, m, (k) => ANCHORS[k].armX);
  const shift = new Array(CH).fill(0);                              // MODS: per-row sideways shift of the arm parts (0 in the plain generator)
  const armBx = (Y) => armX + shift[Y];          // blended like every other measure: the shoulders step evenly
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
  const repairNicks = () => {
    const limbs = [...['upper', 'fore', 'hand'].map((p) => [arm[p], armBx]), ...['thigh', 'shin', 'shoe'].map((p) => [leg[p], () => legX])];
    const lead = (row) => { let d = 0; while (d < row.length && row[d] === '.') d++; return d; };
    const leftAt = (Y) => {
      let best = 999;
      for (const [a, bx] of limbs) { const i = Y - a.y0; if (i >= 0 && i < a.rows.length) best = Math.min(best, bx(Y) + a.dx + lead(a.rows[i])); }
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
          const row = part.rows[i], d = lead(row), x = bx(Y) + part.dx + d; if (x !== mm) continue;
          const delta = Math.abs(mm - a); let s = row.join('');
          if (mm > a) { if (d < delta) continue; s = '.'.repeat(d - delta) + '#' + s[d + 1].repeat(delta) + s.slice(d + 1); }
          else s = '.'.repeat(d + delta) + '#' + s.slice(d + 1 + delta);
          part.rows[i] = s.split(''); changed++; limbNicks++;
        }
      }
      if (!changed) break;
    }
  };
  repairNicks();
  /* the arm's inner edge per row, and the outer edge */
  const armInner = (r) => { const armX = armBx(r); let best = -1; for (const p of ['upper', 'fore', 'hand']) { const a = arm[p], i = r - a.y0; if (i < 0 || i >= a.rows.length) continue; const row = a.rows[i]; for (let c = row.length - 1; c >= 0; c--) if (row[c] !== '.') { best = Math.max(best, armX + a.dx + c); break; } } return best; };
  /* MODS: arm position. Per row the arm's inner edge goes to the target (today's), but never into the torso (gap 0 at least);
     the shift changes by at most 1 px from row to row and has no one-row nicks. Rows from mods.armFrom to mods.armTo only. */
  if (mods && mods.armInner) {
    const first = 33, last = mods.armTo ?? 67, T = new Array(CH).fill(0);
    for (let r = first; r <= last; r++) {
      const base = armInner(r), want = mods.armInner[Math.max(34, r)] ;
      if (base < 0 || want == null) continue;
      const E = tE[Math.min(r, 67) - 32];
      T[r] = Math.min(want, E - 1) - base;
    }
    for (let pass = 0; pass < 3; pass++) {
      for (let r = 1; r < CH; r++) T[r] = Math.max(T[r - 1] - 1, Math.min(T[r - 1] + 1, T[r]));
      for (let r = CH - 2; r >= 0; r--) T[r] = Math.max(T[r + 1] - 1, Math.min(T[r + 1] + 1, T[r]));
      removeNicks(T);
    }
    for (let r = 0; r < CH; r++) shift[r] = T[r];
    repairNicks();                                                  // the shifted arms may have one-row nicks on the outline
  }
  let outer = 999;
  for (const p of ['upper', 'fore', 'hand']) { const a = arm[p]; a.rows.forEach((row, ri) => { const c = row.findIndex((ch) => ch !== '.'); if (c >= 0) outer = Math.min(outer, armBx(a.y0 + ri) + a.dx + c); }); }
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
  return { sex, f, m, nk, near, tE, sE, tg, sg, arm, armX, shift, leg, legX, cover, outer, gapFixes, pulled, armInner, limbNicks, gapRuns, slitsClosed };
}

/* ---------------------------------------------------------------- put the parts together (drawn.mjs at rest) */
export function render(b) {
  const parts = [];
  parts.push({ kind: 'torso', g: b.tg.rows, x0: b.tg.x, y0: 32, order: ORDER.torso });
  parts.push({ kind: 'shorts', g: b.sg.rows, x0: b.sg.x, y0: 68, order: ORDER.shorts });
  for (const side of ['L', 'R']) {
    const add = (set, baseX, kind, sh) => {
      const s = set[kind]; let g = s.rows; const w = g[0].length; let x0 = baseX + s.dx;
      if (side === 'R') { g = mirrorKeepLight(g); x0 = 103 - (x0 + w - 1); }
      parts.push({ kind, side, g, x0, y0: s.y0, order: ORDER[kind], sh: sh ? (side === 'R' ? sh.map((v) => -v) : sh) : null });
    };
    for (const k of ['thigh', 'shin', 'shoe']) add(b.leg, b.legX, k);
    for (const k of ['upper', 'fore', 'hand']) add(b.arm, b.armX, k, b.shift);
  }
  const W = CW, H = CH, owner = new Int16Array(W * H).fill(-1), codeA = new Int32Array(W * H).fill(-1);
  const list = parts.map((p, i) => [p, i]).sort((a, c) => a[0].order - c[0].order);
  for (const [p, pi] of list) {
    p.g.forEach((row, gy) => row.forEach((ch, gx) => {
      if (ch === '.') return; const Y = p.y0 + gy, X = p.x0 + gx + (p.sh ? p.sh[Y] : 0); if (X < 0 || Y < 0 || X >= W || Y >= H) return;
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
export function cellChecks(r) {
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


export { CW, CH, INK, red, green, extent, rowWidth, headGrid, ANCHORS };
