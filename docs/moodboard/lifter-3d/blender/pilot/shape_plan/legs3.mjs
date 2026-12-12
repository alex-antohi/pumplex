// scratch: round-3 leg rule (width, centre line, hip curve, stance) for the 8 pilots. node legs3.mjs
import fs from 'node:fs';
const W = JSON.parse(fs.readFileSync(new URL('./widths.json', import.meta.url)));
const SK = (id) => JSON.parse(fs.readFileSync(new URL('../../engine/skeletons/' + id + '.json', import.meta.url))).joints;
const tab = (p, y) => { if (y <= p[0][0]) return p[0][1]; for (let i = 1; i < p.length; i++) if (y <= p[i][0]) return p[i - 1][1] + (p[i][1] - p[i - 1][1]) * (y - p[i - 1][0]) / (p[i][0] - p[i - 1][0]); return p.at(-1)[1]; };
const TH = { O: [[80, 22], [96, 21.8], [104, 21.2], [112, 21]], G: [[80, -1], [88, -1], [95, 0.1], [104, 1.5], [112, 1.5]] };
const SH = { O: [[97, 21], [104, 21], [113, 21.3], [118, 20], [123, 18], [129, 18]], G: [[97, 1.5], [113, 1.5], [118, 1.7], [123, 2.0], [129, 2.0]] };
const TF2 = [[84, 1.0], [91, .90], [100, .65], [104, .45], [108, .50], [113, .55], [119, .40], [123, .25], [129, .25]];
const TF3 = [[84, 1.0], [92, .92], [100, .75], [104, .65], [110, .58], [116, .50], [123, .40], [129, .40]];
const w04 = (y) => y <= 104 ? tab(TH.O, y) - tab(TH.G, y) : tab(SH.O, y) - tab(SH.G, y);
const chord = (y) => y <= 104 ? w04(84) + (w04(104) - w04(84)) * (Math.max(y, 84) - 84) / 20 : (y <= 123 ? w04(104.001) + (w04(123) - w04(104.001)) * (y - 104) / 19 : w04(y));
const B = { M04: ['M', 0, 4], M00: ['M', 0, 0], F00: ['F', 0, 0], M40: ['M', 4, 0], F40: ['F', 4, 0], F04: ['F', 0, 4], M44: ['M', 4, 4], F44: ['F', 4, 4] };
const ROWS = [84, 90, 96, 104, 108, 113, 118, 123];
for (const id in B) {
  const [sex, fat, mus] = B[id]; const u = fat / 4, v = mus / 4; const L = id[0] + '0' + id[2];
  const Wt = W[id].parts.thighL.w, Wtl = W[L].parts.thighL.w, sl = Wtl / 23, dW = Wt - Wtl; const mW = (0.40 + 0.60 * v) * (1 - 0.5 * u);
  const j = SK(id); const cx = (y) => y <= 104 ? j.hip_L[0] + (j.knee_L[0] - j.hip_L[0]) * (y - 84) / 20 : j.knee_L[0] + (j.ankle_L[0] - j.knee_L[0]) * Math.min(1, (y - 104) / 19);
  const old = (y) => w04(y) * sl + dW * tab(TF2, y), nw = (y) => chord(y) * sl + (w04(y) - chord(y)) * sl * mW + dW * tab(TF3, y);
  let mono = true; for (let y = 85; y <= 123; y++) if (nw(y) > nw(y - 1) + 0.05) mono = false;
  const hemArt = Math.max(...W[id].parts.shorts.rows.filter(Boolean).map((r) => r[1] - r[0])) / 2; const waist = (W[id].parts.shorts.rows[1][1] - W[id].parts.shorts.rows[1][0]) / 2;
  const span = -(cx(84) - nw(84) / 2);      // outer edge of the thigh top
  console.log(id, 'sl', sl.toFixed(2), 'dW', dW, 'mW', mW.toFixed(2), '| width old', ROWS.map((y) => old(y).toFixed(1)).join(' '), '| new', ROWS.map((y) => nw(y).toFixed(1)).join(' '), '| monotone', mono,
    '| outer edge new', ROWS.map((y) => (cx(y) - nw(y) / 2).toFixed(1)).join(' '), '| inner', ROWS.map((y) => (cx(y) + nw(y) / 2).toFixed(1)).join(' '),
    '| waist half', waist, 'art hem half', hemArt, 'thigh top outer', span.toFixed(1), '| ankle x', j.ankle_L[0].toFixed(1), 'hip x', j.hip_L[0].toFixed(1), 'calf bulge over knee/ankle chord new', (nw(113) - (nw(104) + (nw(123) - nw(104)) * 9 / 19)).toFixed(2), 'old', (old(113) - (old(104) + (old(123) - old(104)) * 9 / 19)).toFixed(2));
}
