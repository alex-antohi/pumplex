/* PUMPLEX drawn bodies: numbers for ANALYSIS-2.md. Reads an index atlas (drawn/out/body.png format), measures the
 * 8 drawn cells and prints one block per body plus the steps between the corners. All numbers are atlas px (2 = 1 art px).
 *
 *   node docs/moodboard/body-comp/drawn/analyze.mjs [atlas.png] [--json out.json] [--png out.png] [--profile KEY]
 *
 * --png writes a colour render (light skin, 8 bodies in a 4 x 2 sheet, 1x) to look at.
 * --profile KEY prints the row by row edges of one body (KEY = M00 M04 M40 M44 F00 F04 F40 F44).
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { png, decode } from '../../../../tools/moodboard/png.mjs';
import { cellClasses, measureCell, CW, CH, EMPTY, INK, SKIN, SHIRT, SHORTS, SHOE, FACE } from '../measure.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url)), ROOT = path.resolve(HERE, '..', '..', '..', '..');
const args = process.argv.slice(2), opt = (k) => { const i = args.indexOf(k); return i < 0 ? null : args[i + 1]; };
const file = args[0] && !args[0].startsWith('--') ? args[0] : path.join(HERE, 'out/body.png');
export const CELLS = { M00: [0, 0], M04: [0, 4], M40: [4, 0], M44: [4, 4], F00: [0, 5], F04: [0, 9], F40: [4, 5], F44: [4, 9] };

export function measure(im, cx, cy) {
  const c = cellClasses(im.data, im.w, cx, cy), m = measureCell(c);
  const g = (x, y) => (x < 0 || y < 0 || x >= CW || y >= CH ? 0 : c[y * CW + x]);
  const any = (y) => { let l = -1, r = -1; for (let x = 0; x < CW; x++) if (g(x, y)) { if (l < 0) l = x; r = x; } return l < 0 ? null : [l, r]; };
  const cls = (y, k) => { let l = -1, r = -1; for (let x = 0; x < CW; x++) if (g(x, y) === k) { if (l < 0) l = x; r = x; } return l < 0 ? null : [l, r]; };
  const w = (r) => (r ? r[1] - r[0] + 1 : 0);
  /* torso edge per row = shirt or shorts range plus its ink; the arm = everything left of it */
  const torso = (y) => { const a = cls(y, SHIRT), b = cls(y, SHORTS); return a && b ? [Math.min(a[0], b[0]), Math.max(a[1], b[1])] : a || b; };
  const o = { rows: m.rows };
  // head
  let headW = 0, headTop = -1, headRows = [];
  for (let y = 0; y <= 33; y++) { const r = any(y); if (!r) continue; if (headTop < 0) headTop = y; headRows.push([y, r[0], r[1]]); }
  // the neck: the narrowest rows right above the shirt; the head ends where the width drops to the neck
  const neckW = Math.min(...headRows.filter(([y]) => y >= 26 && y <= 31).map(([, l, r]) => r - l + 1));
  let chinY = headTop; for (const [y, l, r] of headRows) if (r - l + 1 > neckW + 2 && y < 32) chinY = y;
  for (const [y, l, r] of headRows) if (y <= chinY) headW = Math.max(headW, r - l + 1);
  o.head = { w: headW, top: headTop, chin: chinY, h: chinY - headTop + 1, neckW, neckRows: 31 - chinY, mid: (() => { const rr = headRows.find(([y]) => y === headTop + 8); return (rr[1] + rr[2]) / 2; })() };
  // silhouette
  const sil = []; for (let y = 0; y < CH; y++) sil.push(any(y));
  o.sil = sil;
  o.shoulders = Math.max(...[36, 38, 40, 42, 44].map((y) => w(any(y))));
  o.shoulderTop = w(any(34));
  const shirtW = (y) => w(cls(y, SHIRT));
  let chest = 0, chestY = 0, waist = 999, waistY = 0;
  for (let y = 36; y <= 50; y++) if (shirtW(y) > chest) { chest = shirtW(y); chestY = y; }
  for (let y = 52; y <= 67; y++) { const v = shirtW(y); if (v && v < waist) { waist = v; waistY = y; } }
  let belly = 0; for (let y = 52; y <= 67; y++) belly = Math.max(belly, shirtW(y));
  let hip = 0, hipY = 0; for (let y = 68; y <= 83; y++) { const v = w(cls(y, SHORTS)); if (v > hip) { hip = v; hipY = y; } }
  o.torso = { chest, chestY, waist, waistY, belly, shortsTop: w(cls(69, SHORTS)), hip, hipY, hem: w(cls(82, SHORTS)) };
  // legs: runs of non-empty in a row below the shorts
  const runs = (y, pred) => { const out = []; let a = -1; for (let x = 0; x <= CW; x++) { if (pred(g(x, y))) { if (a < 0) a = x; } else if (a >= 0) { out.push([a, x - 1]); a = -1; } } return out; };
  const legRuns = (y) => runs(y, (k) => k !== EMPTY);
  const leg = (y) => { const r = legRuns(y); const t = torso(y); return r; };
  const lr = (y) => { const r = legRuns(y).filter(([a, b]) => b - a >= 3); return r; };
  const legAt = (y) => { const r = lr(y); if (r.length === 1) return { one: r[0][1] - r[0][0] + 1, total: r[0][1] - r[0][0] + 1, gap: 0, n: 1 }; const mid = r.filter(([a, b]) => a > 20 && b < 84); const use = mid.length >= 2 ? [mid[0], mid[mid.length - 1]] : [r[0], r[r.length - 1]]; return { one: use[0][1] - use[0][0] + 1, total: use[1][1] - use[0][0] + 1, gap: use[1][0] - use[0][1] - 1, n: r.length }; };
  o.legs = { thigh: legAt(88), knee: legAt(94), calf: legAt(99), ankle: legAt(105), shoe: legAt(118), sole: legAt(123) };
  // arms (left): skin left of the torso
  const A = m.arms.L, B = m.arms.R;
  const rowAt = (a, y) => a && a.rows.find((r) => r.y === y);
  const aw = (y) => { const r = rowAt(A, y); return r ? r.w : 0; };
  o.arm = A ? {
    y0: A.y0, y1: A.y1, upper: A.upper, fore: A.fore, hand: A.hand,
    delt: Math.max(aw(38), aw(40), aw(42)), bicep: Math.max(aw(48), aw(50), aw(52)), elbow: Math.min(aw(57), aw(58), aw(59)),
    foreMax: Math.max(aw(61), aw(63), aw(65)), wrist: Math.min(aw(72), aw(73), aw(74)), handMax: Math.max(aw(77), aw(79), aw(81)),
    dip: A.dip, innerStep: A.innerStep, nicks: A.nicks + (B ? B.nicks : 0), fused: A.fused || (B && B.fused),
    lrSame: !!B && A.upper === B.upper && A.hand === B.hand, gapMax: Math.max(...A.rows.map((r) => r.gap)), gapRows: A.rows.filter((r) => r.gap > 0).length,
    outerMin: Math.min(...A.rows.map((r) => r.outer)), handBottom: A.y1,
  } : null;
  // arm silhouette including ink: leftmost body px per row in the arm rows, and the first torso px
  o.armOuter = []; for (let y = 33; y <= 90; y++) { const r = any(y), t = torso(y); o.armOuter.push([y, r ? r[0] : -1, t ? t[0] : -1]); }
  // hand and thigh: skin px of the hand that touch thigh skin with no ink between (4-neighbours), below the shorts
  let touch = 0; if (A) for (let y = 84; y <= A.y1 + 1; y++) for (let x = 0; x < 52; x++) if (g(x, y) === SKIN && g(x + 1, y) === SKIN) { const ra = rowAt(A, y); if (ra && x === ra.inner) touch++; }
  o.handThighTouch = touch;
  o.handBelowShorts = A ? A.y1 - 83 : 0;
  // symmetry about x = 51.5
  let asym = 0; for (let y = 0; y < CH; y++) for (let x = 0; x < 52; x++) if ((g(x, y) !== EMPTY) !== (g(CW - 1 - x, y) !== EMPTY)) asym++;
  o.asymPx = asym;
  let asymBody = 0; for (let y = 34; y < CH; y++) for (let x = 0; x < 52; x++) if ((g(x, y) !== EMPTY) !== (g(CW - 1 - x, y) !== EMPTY)) asymBody++;
  o.asymBodyPx = asymBody;
  // outline steps on the left silhouette: rows where the edge moves by >= 3 px in one row (a shelf), and 1-row nicks
  const shelves = [], nick = [];
  for (let y = 35; y < 124; y++) { const a = sil[y - 1], b = sil[y], d = sil[y + 1]; if (!a || !b) continue; if (Math.abs(b[0] - a[0]) >= 3) shelves.push([y, b[0] - a[0]]); if (d && a[0] === d[0] && b[0] !== a[0]) nick.push(y); }
  o.shelves = shelves; o.nickRows = nick;
  // ink inside: ink px with no empty 4-neighbour (double lines), rows 34+
  let innerInk = 0; for (let y = 34; y < CH; y++) for (let x = 0; x < CW; x++) if (g(x, y) === INK && g(x - 1, y) && g(x + 1, y) && g(x, y - 1) && g(x, y + 1)) innerInk++;
  o.innerInk = innerInk;
  // odd runs: the art is 2x, so edges that move by 1 atlas px are half art px. Count rows whose left edge is odd vs even.
  o.ratio = { headShoulder: +(headW / o.shoulders).toFixed(2), shoulderHip: +(o.shoulders / hip).toFixed(2), waistChest: +(waist / chest).toFixed(2), waistHip: +(waist / hip).toFixed(2), chestHip: +(chest / hip).toFixed(2), neckHead: +(neckW / headW).toFixed(2) };
  o.classes = c;
  return o;
}

function main() {
  const im = decode(fs.readFileSync(file)), R = {};
  for (const [k, [cx, cy]] of Object.entries(CELLS)) R[k] = measure(im, cx, cy);
  const P = (s, n) => String(s).padStart(n);
  console.log(`atlas ${path.relative(ROOT, file).replace(/\\/g, '/')}`);
  console.log('body | head w h chin neck | shTop shld chest waist belly shTop hip hem | arm: delt bicep elbow fore wrist hand | thigh(one,total,gap) knee calf ankle shoe');
  for (const [k, o] of Object.entries(R)) {
    const t = o.torso, a = o.arm, L = o.legs, l = (q) => `${q.one}/${q.total}/${q.gap}`;
    console.log(`${k}  | ${P(o.head.w, 2)} ${P(o.head.h, 2)} y${o.head.chin} ${P(o.head.neckW, 2)} | ${P(o.shoulderTop, 3)} ${P(o.shoulders, 3)} ${P(t.chest, 3)} ${P(t.waist, 3)} ${P(t.belly, 3)} ${P(t.shortsTop, 3)} ${P(t.hip, 3)} ${P(t.hem, 3)} | ${P(a.delt, 2)} ${P(a.bicep, 2)} ${P(a.elbow, 2)} ${P(a.foreMax, 2)} ${P(a.wrist, 2)} ${P(a.handMax, 2)} | ${l(L.thigh)} ${l(L.knee)} ${l(L.calf)} ${l(L.ankle)} ${l(L.shoe)}`);
  }
  console.log('\nbody | head:shld shld:hip waist:chest waist:hip chest:hip neck:head | arm dip step nicks fused L=R gapMax gapRows outerMin handBottom | hand-thigh touch | asym head+body / body | shelves | nick rows | inner ink');
  for (const [k, o] of Object.entries(R)) {
    const r = o.ratio, a = o.arm;
    console.log(`${k}  | ${r.headShoulder} ${r.shoulderHip} ${r.waistChest} ${r.waistHip} ${r.chestHip} ${r.neckHead} | ${a.dip} ${a.innerStep} ${a.nicks} ${a.fused} ${a.lrSame} ${a.gapMax} ${a.gapRows} ${a.outerMin} ${a.handBottom} | ${o.handThighTouch} | ${o.asymPx} / ${o.asymBodyPx} | ${JSON.stringify(o.shelves)} | ${JSON.stringify(o.nickRows)} | ${o.innerInk}`);
  }
  /* steps between the corners: fat step (0 -> 4) and muscle step (0 -> 4) per sex, and female minus male per corner */
  const val = (o) => ({ head: o.head.w, neck: o.head.neckW, shld: o.shoulders, chest: o.torso.chest, waist: o.torso.waist, belly: o.torso.belly, hip: o.torso.hip, hem: o.torso.hem, bicep: o.arm.bicep, fore: o.arm.foreMax, wrist: o.arm.wrist, hand: o.arm.handMax, thigh: o.legs.thigh.one, calf: o.legs.calf.one, ankle: o.legs.ankle.one, stance: o.legs.shoe.total });
  const keys = Object.keys(val(R.M00)), line = (name, a, b) => console.log(name.padEnd(22), keys.map((q) => P((b[q] - a[q] >= 0 ? '+' : '') + (b[q] - a[q]), 6)).join(''));
  console.log('\n' + ''.padEnd(22) + keys.map((q) => P(q, 6)).join(''));
  for (const k of Object.keys(R)) console.log(k.padEnd(22), keys.map((q) => P(val(R[k])[q], 6)).join(''));
  console.log('-- steps (4 game steps each; an even step = this / 4)');
  for (const s of ['M', 'F']) {
    line(`${s} fat   @muscle 0`, val(R[s + '00']), val(R[s + '40'])); line(`${s} fat   @muscle 4`, val(R[s + '04']), val(R[s + '44']));
    line(`${s} muscle @fat 0`, val(R[s + '00']), val(R[s + '04'])); line(`${s} muscle @fat 4`, val(R[s + '40']), val(R[s + '44']));
  }
  console.log('-- female minus male');
  for (const c of ['00', '04', '40', '44']) line(`F${c} - M${c}`, val(R['M' + c]), val(R['F' + c]));
  const prof = opt('--profile');
  if (prof) { const o = R[prof], c = o.classes; console.log(`\nprofile ${prof}: y | left edge, first torso px | row (left half, . empty # ink s skin T shirt P shorts F shoe h head)`);
    for (let y = 0; y < CH; y++) { let s = ''; for (let x = 0; x < 52; x++) s += '.#sTPFh'[c[y * CW + x]]; const r = o.sil[y]; console.log(P(y, 3), P(r ? r[0] : '', 3), s); } }
  if (opt('--json')) fs.writeFileSync(opt('--json'), JSON.stringify(Object.fromEntries(Object.entries(R).map(([k, o]) => [k, { ...o, classes: undefined, sil: undefined, armOuter: undefined }])), null, 1));
  if (opt('--png')) {
    const pal = decode(fs.readFileSync(path.join(ROOT, 'assets/body/lifter/palette.png'))), S = +(opt('--scale') || 1), keys8 = Object.keys(CELLS), W = 4 * CW * S, H = 2 * CH * S;
    fs.writeFileSync(opt('--png'), png(W, H, (X, Y) => {
      const i = Math.floor(X / (CW * S)) + 4 * Math.floor(Y / (CH * S)), [cx, cy] = CELLS[keys8[i]], x = Math.floor(X / S) % CW, y = Math.floor(Y / S) % CH;
      const k = ((cy * CH + y) * im.w + cx * CW + x) * 4; if (!im.data[k + 3]) return [236, 232, 222, 255];
      const row = im.data[k] === 0 ? 0 : im.data[k] === 1 ? 1 : 9, q = (row * pal.w + im.data[k + 1]) * 4; return [pal.data[q], pal.data[q + 1], pal.data[q + 2], 255];
    }));
  }
}
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
