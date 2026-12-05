/* PUMPLEX drawn bodies: the geometry of the parts themselves (before they cover each other), for ANALYSIS-2.md.
 *   node docs/moodboard/body-comp/drawn/analyze_parts.mjs [KEY]     KEY also prints that body's rows
 * Left side, cell px (2 = 1 art px). T = torso or shorts left edge, Ao / Ai = arm outer and inner edge, L = leg outer edge.
 * cover = how many px the arm lies over the torso (Ai - T + 1; negative = a gap between them).
 */
import { bodyParts } from './drawn.mjs';
import { BODIES } from './sprites.mjs';

const edge = (p, y) => { const r = p.g[y - p.y0]; if (!r) return null; let a = -1, b = -1; r.forEach((ch, i) => { if (ch !== '.') { if (a < 0) a = i; b = i; } }); return a < 0 ? null : [p.x0 + a, p.x0 + b]; };
const P = (s, n = 4) => String(s ?? '').padStart(n);

export function partsGeometry(key) {
  const { parts } = bodyParts(key), by = (id) => parts.find((p) => p.id === id);
  const T = (y) => edge(y < 68 ? by('torso') : by('shorts'), y);
  const arm = (y) => { for (const id of ['handL', 'foreL', 'upperL']) { const e = edge(by(id), y); if (e) return e; } return null; };
  const leg = (y) => { for (const id of ['shoeL', 'shinL', 'thighL']) { const e = edge(by(id), y); if (e) return e; } return null; };
  const tw = (y) => 104 - 2 * T(y)[0], aw = (y) => { const a = arm(y); return a ? a[1] - a[0] + 1 : 0; }, lw = (y) => 104 - 2 * leg(y)[0];
  let waist = 999, waistY = 0, hip = 0, chest = 0; for (let y = 36; y <= 50; y++) chest = Math.max(chest, tw(y));
  for (let y = 50; y <= 67; y++) if (tw(y) < waist) { waist = tw(y); waistY = y; }
  for (let y = 68; y <= 83; y++) hip = Math.max(hip, tw(y));
  const cover = (y) => { const a = arm(y), t = T(y); return a && t ? a[1] - t[0] + 1 : null; };
  const shoulders = 104 - 2 * Math.min(...[36, 38, 40, 42, 44].map((y) => arm(y)[0]));
  let armBottom = 0; for (let y = 60; y < 100; y++) if (arm(y)) armBottom = y;
  /* the left outline of the whole figure, rows 33-124, and its jumps (>= 3 px from one row to the next) */
  const outline = []; for (let y = 33; y <= 124; y++) { const c = [T(y), arm(y), leg(y)].filter(Boolean).map((e) => e[0]); outline.push([y, Math.min(...c)]); }
  const jumps = []; for (let i = 1; i < outline.length; i++) { const d = outline[i][1] - outline[i - 1][1]; if (Math.abs(d) >= 3) jumps.push([outline[i][0], d]); }
  /* torso and shorts edge steps: rows where the edge moves, with the size */
  const tsteps = []; for (let y = 33; y <= 83; y++) { const d = T(y)[0] - T(y - 1 < 32 ? 32 : y - 1)[0]; if (d && y > 33) tsteps.push([y, d]); }
  return { key, top: tw(34), chest, waist, waistY, w67: tw(67), s68: tw(68), hip, hem: tw(83), leg84: lw(84), leg90: lw(90), leg105: lw(105), shoe: lw(120), shelf: (lw(84) - tw(83)) / 2,
    shoulders, armW: [40, 50, 58, 64, 73, 80].map(aw), coverTorso: [40, 50, 60, 66].map(cover), coverShorts: [70, 80].map(cover), armBottom, jumps, tsteps,
    T, arm, leg };
}

if (process.argv[1] && process.argv[1].replace(/\\/g, '/').endsWith('analyze_parts.mjs')) {
  const want = process.argv[2];
  console.log('body | torso: top chest waist(row) w67 | shorts: 68 hip hem | legs: 84 90 105 shoe | thigh past hem, a side | shoulders | arm w at 40 50 58 64 73 80 | arm over torso at 40 50 60 66, over shorts at 70 80 | shld:hip waist:hip waist:chest hip:chest');
  for (const key of Object.keys(BODIES)) {
    const g = partsGeometry(key);
    console.log(`${key} | ${P(g.top)} ${P(g.chest)} ${P(g.waist)}(${g.waistY}) ${P(g.w67)} | ${P(g.s68)} ${P(g.hip)} ${P(g.hem)} | ${P(g.leg84)} ${P(g.leg90)} ${P(g.leg105)} ${P(g.shoe)} | ${P(g.shelf)} | ${P(g.shoulders)} | ${g.armW.map((v) => P(v, 3)).join('')} | ${g.coverTorso.map((v) => P(v, 3)).join('')} , ${g.coverShorts.map((v) => P(v, 3)).join('')} | ${(g.shoulders / g.hip).toFixed(2)} ${(g.waist / g.hip).toFixed(2)} ${(g.waist / g.chest).toFixed(2)} ${(g.hip / g.chest).toFixed(2)}`);
  }
  console.log('\noutline jumps (row, px; + = inward) and torso / shorts edge steps (row, px; + = narrower)');
  for (const key of Object.keys(BODIES)) { const g = partsGeometry(key); console.log(key, 'jumps', JSON.stringify(g.jumps), '| torso steps', JSON.stringify(g.tsteps), '| arm ends row', g.armBottom); }
  if (want) { const g = partsGeometry(want); for (let y = 32; y <= 124; y++) { const t = y <= 83 ? g.T(y) : null, a = g.arm(y), l = y >= 84 ? g.leg(y) : null; console.log(P(y), 'T', P(t ? t[0] : ''), 'Ao', P(a ? a[0] : ''), 'Ai', P(a ? a[1] : ''), 'cover', P(a && t ? a[1] - t[0] + 1 : ''), 'L', P(l ? l[0] : '')); } }
}
