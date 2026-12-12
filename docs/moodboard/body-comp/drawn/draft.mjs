/* PUMPLEX drawn bodies: the drafting step (mockup, docs/moodboard/body-comp/DRAWN.md).
 *
 *   node docs/moodboard/body-comp/drawn/draft.mjs      -> writes drawn/sprites.mjs
 *
 * This file holds the pixel art as it was drawn:
 *   - arms, hands, legs and shoes: written row by row below (left side, light from the top left);
 *   - torso (shirt) and shorts: a silhouette per body (left edge per row), the shirt's three light bands
 *     (light / mid / shadow, the same split as today's atlas), and hand-placed detail pixels
 *     (pec line, breastbone, abs, belly fold, navel, under-bust line) listed per body as coordinates.
 * It writes everything out as plain pixel grids in sprites.mjs. From then on sprites.mjs is the source:
 * edit the grids there by hand (do not run this again after hand edits, it would overwrite them).
 *
 * Pixel letters (same as the index atlas columns, see assets/body/lifter/palette.png row 0):
 *   .  empty           #  ink (col 0)
 *   0-4 skin, 0 = darkest .. 4 = lightest (group 1, the skin row of the palette)
 *   shirt  x w u m h   (light .. dark: cols 24 23 21 13 8)
 *   shorts t p j i f   (cols 20 16 10 9 6)
 *   shoe   q l g e c   (cols 17 12 7 5 3)
 *   sole stripe A y o  (cols 26 25 15)
 * "5*row" means the row 5 times.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));

/* ---------------------------------------------------------------- arms (left arm; col 0 = outer side) */
const ARMS = {
  /* thin arm (M 0,0 and F 0,0) */
  S: {
    upper: { dx: 0, y0: 33, rows: `
..#######
.#4443210
#44332210
20*#43322110
#32226560
5*.#4322110` },
    fore: { dx: 1, y0: 59, rows: `
#3222110
7*#4322110
4*#3322110
6*.#322110` },
    hand: { dx: 0, y0: 75, rows: `
..#32210.
.#4332100
#44322100
#43326880
#43226980
#33226870
#32226760
#32626110
#33222110
.#322110.
..#####..` },
  },
  /* soft, heavy arm (M 4,0 and F 4,0): round, no deltoid step, wide forearm */
  SOFT: {
    upper: { dx: 0, y0: 33, rows: `
...##########
..#4444433210
.#44443332210
.#44333322210
4*#443333222110
10*#433332222110
4*#333222222110
#332222221110
#322222211110
.#32222221110
.#32222256610
3*.#3222222210.` },
    fore: { dx: 0, y0: 59, rows: `
.#3222222110
7*#43332222110
4*#33322222110
3*.#3322221110
3*.#3222221110` },
    hand: { dx: 1, y0: 75, rows: `
#322222110.
#4332221100
#4433221100
#4332226880
#4322226980
#3322226870
#3222226760
#3262262110
#3322222110
.#32222110.
..#######..` },
  },
  /* strong arm (F 0,4): deltoid, bicep, forearm bulge, fist */
  L: {
    upper: { dx: 0, y0: 33, rows: `
....############
..##444444333221
.#44444333322210
.#44333332222110
#443333222222110
5*#433322222222110
#433222222221110
#332222222211110
#326662222222110
.#26666222222110
.#43322222222110
.#43332222222110
4*.#43333222222110
.#43332222221110
.#33322222211110
.#33222222111110
.#32222211111100
.#32222226556610
.#3222222222210.
3*..#322222222210.` },
    fore: { dx: 1, y0: 59, rows: `
.#322222222110
.#433222222110
#4433222222110
#4433322222110
3*#4333222221110
#3332222211110
.#332222221110
2*.#432222221110
2*..#43222221110
3*..#4322222110.
2*..#3222222110.` },
    hand: { dx: 1, y0: 75, rows: `
..#322222110.
.#43322221100
#443332221100
#433322226880
#433222226980
#332222226870
#332222226760
#326226226110
#332222221110
.#3222221110.
..#########..` },
  },
  /* big arm (M 0,4, M 4,4 and F 4,4): big deltoid with a groove, round bicep, heavy forearm */
  XL: {
    upper: { dx: 0, y0: 33, rows: `
.....###############
...##444444433332210
..#44444433333222110
.#444433333322222110
#4443333332222222110
4*#4433332222222222110
#4333222222222221110
#3332222222222211110
#3322222222221111110
#3266662222222221110
#2666666222222221110
.#326622222222211110
.#443322222222221110
4*.#443333222222221110
.#433332222222211110
.#333222222222111110
.#332222222111111100
.#322222222226556610
.#322222222222111110
4*..#322222222222210..` },
    fore: { dx: 1, y0: 59, rows: `
.#322222222222110
.#443322222222110
#4443332222222110
3*#4433332222221110
2*#3333222222211110
.#333222222211110
2*.#433222222211110
2*..#43322222211110
3*..#4332222221110.
2*..#3322222221110.` },
    hand: { dx: 2, y0: 75, rows: `
.#332222221110.
#44332222211100
#44433222221100
#43332222268880
#43322222269980
#33222222268870
#33222222267760
#32622622621110
#33222222221110
.#322222221110.
..###########..` },
  },
};

/* ---------------------------------------------------------------- legs (left leg; col 0 = outer side, last col = the middle line) */
const LEGS = {
  L16: {
    thigh: { dx: 0, y0: 84, rows: `
#144443333222110
5*#133332222111100
2*#133322222111100
#012222221111100
#003333222111000
2*#013332222111000` },
    shin: { dx: 1, y0: 95, rows: `
.#3332222111100
5*#13333222111110
2*#13332222111110
3*.#3322221111110
.#1222221111000` },
    shoe: { dx: -3, y0: 107, rows: `
....#cccccccccccccc
...#eqqllllllggeeee
2*...#cllggggggeeeecc
...#clglglgegegeecc
3*...#cllggggggeeeecc
2*..#ccllggggggeeeecc
.#ccllgggggggeeeecc
.#ccllggggggggeeecc
#ccllgggggggggeeecc
#cAAAAyyyyyyyoooooc
#cccAAAyyyyyyyooooc
2*#cccccccccccccccccc
.#ccccccccccccccccc
..#################` },
  },
  L22: {
    thigh: { dx: 0, y0: 84, rows: `
#144444433333322222110
#133333222222221111100
2*#133333322222222111100
#133333222222221111100
#133332222222221111100
#133322222222221111100
#122222222222221111100
#012222222222211111000
#003333222222211111000
2*#013333222222111111000` },
    shin: { dx: 1, y0: 95, rows: `
.#3333222222211111100
#13333322222211111100
4*#14333322222211111110
#13332222222111111110
4*.#3322222221111111110
.#1222222211111111000` },
    shoe: { dx: -3, y0: 107, rows: `
....#cccccccccccccccccccc
...#eqqqllllllllgggggeeee
2*...#cllllggggggggeeeeeecc
...#clglglglegegegeeeeecc
3*...#cllllggggggggeeeeeecc
2*..#ccllllggggggggeeeeeecc
.#ccllllgggggggggeeeeeecc
.#ccllllggggggggggeeeeecc
#ccllllggggggggggeeeeeecc
#cAAAAAyyyyyyyyyyoooooooc
#cccAAAAyyyyyyyyyoooooooc
2*#cccccccccccccccccccccccc
.#ccccccccccccccccccccccc
..#######################` },
  },
  L28: {
    thigh: { dx: 0, y0: 84, rows: `
#144444444333333332222221110
4*#133333322222222221111111000
2*#133333222222222211111111000
#133332222222222111111110000
#012222222222222111111111000
#003333332222222211111100000
2*#013333322222222111111110000` },
    shin: { dx: 1, y0: 95, rows: `
.#3333322222222111111111000
#13333332222222211111111100
3*#14333332222222211111111100
2*#13333332222222211111111100
4*.#3333222222221111111111100
.#1222222221111111111110000` },
    shoe: { dx: -3, y0: 107, rows: `
....#cccccccccccccccccccccccccc
...#eqqqqllllllllllggggggggeeee
2*...#cllllllggggggggggeeeeeeeecc
...#clglglglglegegegegeeeeeeecc
3*...#cllllllggggggggggeeeeeeeecc
2*..#ccllllllggggggggggeeeeeeeecc
.#ccllllllgggggggggggeeeeeeeecc
.#ccllllllggggggggggggeeeeeeecc
#ccllllllgggggggggggggeeeeeeecc
#cAAAAAAAyyyyyyyyyyyooooooooooc
#cccAAAAAAyyyyyyyyyyyoooooooooc
2*#cccccccccccccccccccccccccccccc
.#ccccccccccccccccccccccccccccc
..#############################` },
  },
};
/* the big leg (M 4,4 and F 4,4) is written as runs: char x count */
const RL = (s) => s.split(/\s+/).filter(Boolean).map((t) => { const m = t.match(/^(.)x(\d+)$/); return m ? m[1].repeat(+m[2]) : t; }).join('');
const L34 = {
  thigh: { dx: 0, y0: 84, rows: [
    RL('#1 4x9 3x10 2x7 1x4 0x2'),
    ...Array(3).fill(RL('#1 3x7 2x13 1x9 0x3')),
    ...Array(3).fill(RL('#1 3x6 2x14 1x9 0x3')),
    RL('#1 3x4 2x16 1x9 0x3'),
    RL('#0 1 2x17 1x10 0x4'),
    RL('# 0x2 3x8 2x10 1x8 0x5'),
    ...Array(2).fill(RL('#0 1 3x7 2x10 1x10 0x4')),
  ] },
  shin: { dx: 1, y0: 95, rows: [
    RL('. # 3x7 2x10 1x9 0x5'),
    RL('#1 3x8 2x10 1x10 0x3'),
    ...Array(4).fill(RL('#1 4 3x7 2x10 1x11 0x2')),
    RL('#1 3x7 2x10 1x12 0x2'),
    ...Array(4).fill(RL('. # 3x6 2x10 1x13 0x2')),
    RL('. # 1 2x10 1x14 0x6'),
  ] },
  shoe: { dx: -3, y0: 107, rows: [
    RL('.x4 # cx32'),
    RL('.x3 # e qx5 lx11 gx9 ex7'),
    ...Array(2).fill(RL('.x3 # c lx7 gx12 ex11 cx2')),
    RL('.x3 # c ' + 'lg'.repeat(5) + ' ' + 'eg'.repeat(5) + ' ex10 cx2'),
    ...Array(3).fill(RL('.x3 # c lx7 gx12 ex11 cx2')),
    ...Array(2).fill(RL('.x2 # cx2 lx7 gx12 ex11 cx2')),
    RL('. # cx2 lx7 gx13 ex11 cx2'),
    RL('. # cx2 lx7 gx14 ex10 cx2'),
    RL('# cx2 lx7 gx15 ex10 cx2'),
    RL('# c Ax9 yx13 ox12 c'),
    RL('# cx3 Ax8 yx13 ox11 c'),
    ...Array(2).fill(RL('# cx36')),
    RL('. # cx35'),
    RL('.x2 #x35'),
  ] },
};
LEGS.L34 = L34;

/* ---------------------------------------------------------------- bodies: where the parts sit, torso and shorts shape, details */
/* torso: [fromRow, left edge x] steps (rows 32-67); shorts: the same for rows 68-83; right side = 103 - x.
   details (left side, mirrored to the right): line = a darker pixel on whatever band is under it, lite = a lighter one.
   Polylines are lists of [x, row] points, drawn as single-pixel steps. */
const BODIES = {
  M00: { cell: [0, 0], sex: 'M', fat: 0, muscle: 0, arm: 'S', armX: 28, leg: 'L16', legX: 36,
    torso: [[32, 36], [51, 37]], shorts: [[68, 37], [71, 36], [73, 35]],
    details: [] },
  M04: { cell: [0, 4], sex: 'M', fat: 0, muscle: 4, arm: 'XL', armX: 7, leg: 'L22', legX: 30,
    torso: [[32, 26], [46, 29], [48, 30], [51, 31], [54, 32], [57, 33]],
    shorts: [[68, 33], [70, 32], [72, 31], [73, 30], [74, 29]],
    details: [
      ['line', [[29, 41], [31, 43], [32, 44], [49, 44]]],
      ['lite', [[31, 42], [48, 42]]], ['lite', [[32, 43], [48, 43]]],
      ['line', [[51, 37], [51, 43]]],
      ['line', [[51, 46], [51, 59]]],                      // the line down the abs
      ['line', [[44, 48], [49, 48]]], ['line', [[44, 52], [49, 52]]], ['line', [[45, 56], [49, 56]]],
      ['line', [[38, 47], [40, 51], [41, 55], [42, 58]]],  // outer edge of the abs
      ['line', [[51, 61], [51, 61]]],
    ] },
  M40: { cell: [4, 0], sex: 'M', fat: 4, muscle: 0, arm: 'SOFT', armX: 13, leg: 'L28', legX: 24,
    torso: [[32, 25], [46, 23], [48, 22], [64, 23], [66, 24]], shorts: [[68, 24], [70, 23]],
    details: [
      ['line', [[30, 44], [32, 45], [46, 45]]],            // soft chest fold
      ['line', [[25, 54], [28, 58], [32, 61], [38, 63], [49, 63]]],  // belly
      ['lite', [[27, 55], [29, 58]]],
      ['line', [[50, 57], [51, 57]]], ['line', [[51, 58], [51, 58]]],
    ] },
  M44: { cell: [4, 4], sex: 'M', fat: 4, muscle: 4, arm: 'XL', armX: 2, leg: 'L34', legX: 18,
    torso: [[32, 21], [52, 20]], shorts: [[68, 20], [72, 19], [74, 18], [76, 17]],
    details: [
      ['line', [[24, 41], [26, 43], [27, 44], [49, 44]]],
      ['lite', [[26, 42], [48, 42]]], ['lite', [[27, 43], [48, 43]]],
      ['line', [[51, 37], [51, 43]]],
      ['line', [[24, 55], [27, 59], [31, 62], [38, 64], [49, 64]]],
      ['line', [[51, 58], [51, 59]]],
    ] },
  F00: { cell: [0, 5], sex: 'F', fat: 0, muscle: 0, arm: 'S', armX: 29, leg: 'L16', legX: 36,
    torso: [[32, 37], [49, 38]], shorts: [[68, 38], [71, 37], [73, 36], [75, 35]],
    details: [['line', [[40, 42], [42, 44], [47, 44], [49, 43]]], ['line', [[51, 39], [51, 41]]], ['line', [[51, 60], [51, 60]]]] },
  F04: { cell: [0, 9], sex: 'F', fat: 0, muscle: 4, arm: 'L', armX: 16, leg: 'L22', legX: 30,
    torso: [[32, 31], [45, 34], [47, 35], [50, 36], [61, 35], [64, 34]],
    shorts: [[68, 34], [69, 33], [70, 31], [71, 30], [72, 29], [73, 28], [74, 27], [75, 26]],
    details: [
      ['line', [[33, 41], [35, 43], [37, 44], [46, 44], [49, 43]]],
      ['lite', [[36, 42], [47, 42]]],
      ['line', [[51, 38], [51, 42]]],
      ['line', [[51, 47], [51, 58]]],
      ['line', [[45, 50], [49, 50]]], ['line', [[45, 54], [49, 54]]],
      ['line', [[51, 60], [51, 60]]],
    ] },
  F40: { cell: [4, 5], sex: 'F', fat: 4, muscle: 0, arm: 'SOFT', armX: 18, leg: 'L28', legX: 24,
    torso: [[32, 30], [48, 27], [50, 26], [66, 27]], shorts: [[68, 27], [70, 25], [72, 24], [74, 23]],
    details: [
      ['line', [[32, 42], [34, 45], [37, 46], [46, 46], [49, 45]]],
      ['lite', [[35, 44], [46, 44]]],
      ['line', [[51, 38], [51, 41]]],
      ['line', [[29, 54], [31, 58], [35, 61], [41, 63], [49, 63]]],
      ['line', [[51, 58], [51, 59]]],
    ] },
  F44: { cell: [4, 9], sex: 'F', fat: 4, muscle: 4, arm: 'XL', armX: 6, leg: 'L34', legX: 18,
    torso: [[32, 25], [58, 24]], shorts: [[68, 24], [70, 22], [72, 20], [74, 18], [76, 17]],
    details: [
      ['line', [[28, 41], [30, 44], [34, 46], [46, 46], [49, 45]]],
      ['lite', [[31, 43], [46, 43]]], ['lite', [[33, 44], [46, 44]]],
      ['line', [[51, 38], [51, 42]]],
      ['line', [[28, 55], [31, 59], [36, 62], [42, 63], [49, 63]]],
      ['line', [[51, 58], [51, 59]]],
    ] },
};

/* ---------------------------------------------------------------- drafting helpers */
const expand = (src) => {
  const lines = Array.isArray(src) ? src : src.split('\n').map((l) => l.trim()).filter(Boolean);
  const out = [];
  for (const l of lines) { const m = l.match(/^(\d+)\*(.*)$/); if (m) for (let i = 0; i < +m[1]; i++) out.push(m[2]); else out.push(l); }
  return out;
};
const stepAt = (steps, r) => { let v = steps[0][1]; for (const [from, x] of steps) if (r >= from) v = x; return v; };
const LINE = { x: 'u', w: 'm', u: 'm', m: 'h', h: 'h', t: 'j', p: 'j', j: 'i', i: 'f', f: 'f' };
const LITE = { w: 'x', u: 'w', m: 'u', h: 'm', x: 'x' };

/* shirt rows 32-67 from the silhouette: three bands like today's atlas (light 20 %, shadow 28 %) */
function torsoGrid(b) {
  const x0min = Math.min(...b.torso.map((s) => s[1])), W = 104 - 2 * x0min, rows = [];
  for (let r = 32; r <= 67; r++) {
    const x0 = stepAt(b.torso, r), w = 104 - 2 * x0, lw = Math.round(w * 0.2), dm = Math.round(w * 0.28), mu = w - 2 - lw - dm;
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
function shortsGrid(b) {
  const x0min = Math.min(...b.shorts.map((s) => s[1])), W = 104 - 2 * x0min, rows = [];
  for (let r = 68; r <= 83; r++) {
    const x0 = stepAt(b.shorts, r), w = 104 - 2 * x0, lw = Math.round(w * 0.2), dm = Math.round(w * 0.3), mu = w - 2 - lw - dm;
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

/* ---------------------------------------------------------------- write sprites.mjs */
const fmt = (rows) => '`\n' + rows.map((r) => (Array.isArray(r) ? r.join('') : r)).join('\n') + '`';
let out = `/* PUMPLEX drawn bodies: the parts as pixel grids (mockup, docs/moodboard/body-comp/DRAWN.md).
 * Written once by draft.mjs; edit the grids here by hand.
 * Letters: . empty, # ink, 0-4 skin (0 darkest), shirt x w u m h, shorts t p j i f, shoe q l g e c, sole A y o.
 * Left side only: the right arm and leg are the same grids, mirrored in shape with the light kept on the left.
 * Rows are cell rows from y0; x of a limb part = the body's armX / legX + dx. Torso and shorts: x is the left edge.
 * Pivots (cell px): shoulder = upper middle, row 39; elbow = forearm middle, row 59; wrist = hand middle, row 76;
 * hip = thigh middle, row 85; knee = shin middle, row 95; ankle = shoe over the shin, row 107.
 */
export const PIVOT_ROWS = { upper: 39, fore: 59, hand: 76, thigh: 85, shin: 95, shoe: 107 };
`;
out += '\nexport const ARMS = {\n';
for (const [k, set] of Object.entries(ARMS)) {
  out += `  ${k}: {\n`;
  for (const [p, s] of Object.entries(set)) out += `    ${p}: { dx: ${s.dx}, y0: ${s.y0}, rows: ${fmt(expand(s.rows))} },\n`;
  out += '  },\n';
}
out += '};\n\nexport const LEGS = {\n';
for (const [k, set] of Object.entries(LEGS)) {
  out += `  ${k}: {\n`;
  for (const [p, s] of Object.entries(set)) out += `    ${p}: { dx: ${s.dx}, y0: ${s.y0}, rows: ${fmt(expand(s.rows))} },\n`;
  out += '  },\n';
}
out += '};\n\nexport const BODIES = {\n';
for (const [k, b] of Object.entries(BODIES)) {
  const t = torsoGrid(b), s = shortsGrid(b);
  for (const [kind, pts] of b.details) plot(t, pts, (ch) => (kind === 'line' ? LINE : LITE)[ch] || ch);
  out += `  ${k}: { cell: [${b.cell}], sex: '${b.sex}', fat: ${b.fat}, muscle: ${b.muscle}, arm: '${b.arm}', armX: ${b.armX}, leg: '${b.leg}', legX: ${b.legX},\n`;
  out += `    torso: { x: ${t.x}, y0: 32, rows: ${fmt(t.rows)} },\n`;
  out += `    shorts: { x: ${s.x}, y0: 68, rows: ${fmt(s.rows)} },\n  },\n`;
}
out += '};\n';
fs.writeFileSync(path.join(HERE, 'sprites.mjs'), out);

/* width check: every grid's rows the same length */
const bad = [];
for (const [k, set] of Object.entries({ ...ARMS, ...LEGS })) for (const [p, s] of Object.entries(set)) {
  const rows = expand(s.rows), w = rows[0].length;
  rows.forEach((r, i) => { if (r.length !== w) bad.push(`${k}.${p} row ${s.y0 + i}: ${r.length} (want ${w}) ${r}`); });
}
console.log(bad.length ? 'WIDTH ERRORS:\n' + bad.join('\n') : 'all grids even');
