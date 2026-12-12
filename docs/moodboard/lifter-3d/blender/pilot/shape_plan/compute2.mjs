// scratch, ROUND 2 (owner notes 2026-12-11 + the 10 general body rules): the reference for the changes to pilot/shape_rule.py. node compute2.mjs
// Reads widths.json (measure.mjs) and shape_numbers.json (round 1, variant A = FLAT). Writes shape_numbers_r2.json (FLAT, k 0.45) and prints old -> new.
import fs from 'node:fs';
const HERE = new URL('.', import.meta.url);
const Wd = JSON.parse(fs.readFileSync(new URL('widths.json', HERE))), OLD = JSON.parse(fs.readFileSync(new URL('shape_numbers.json', HERE)));
const tab = (pts, y) => { if (y <= pts[0][0]) return pts[0][1]; for (let i = 1; i < pts.length; i++) if (y <= pts[i][0]) { const [y0, v0] = pts[i - 1], [y1, v1] = pts[i]; return v0 + (v1 - v0) * (y - y0) / (y1 - y0); } return pts[pts.length - 1][1]; };
const core = (id, part, y) => { const p = Wd[id].parts[part]; const r = p.rows[y - p.y0]; return r ? r[1] - r[0] - 2 : null; };
const K = 0.45;
const F04 = [[36, 13], [39, 14], [43, 14.5], [47, 15], [53, 14.5], [57, 12], [61, 10.5], [64, 10.5], [67, 10.5]], B04 = [[36, 10], [39, 10], [43, 10.5], [47, 12], [53, 12], [57, 11], [61, 8.5], [64, 8.5], [67, 9.5]];
const MF = [[36, 0], [39, 0.5], [43, 1], [47, 1.5], [53, 2], [57, 1], [61, 0], [67, 0]], MB = [[36, 0], [43, 0], [47, 1.5], [53, 2], [57, 2], [61, 0], [64, 0], [67, 0.5]];
const GF = [[34, .20], [39, .25], [43, .40], [47, .45], [52, .68], [57, .82], [60, .85], [64, .85], [67, .75]], GFf = [[34, .20], [39, .40], [43, .60], [47, .60], [52, .68], [57, .82], [60, .85], [64, .85], [67, .75]];
const GB = [[34, .30], [39, .35], [43, .35], [47, .30], [52, .28], [57, .25], [64, .25], [67, .30]];
const ZF04 = [[68, 8], [69, 9], [70, 9.5], [71, 10], [83, 10]], ZB04 = [[68, 9], [69, 10], [70, 10], [71, 11], [72, 11], [73, 12], [74, 12], [75, 13], [78, 13], [79, 12.5], [80, 12], [81, 11.5], [82, 11], [83, 10.5]];
const GFs = [[68, .72], [72, .55], [76, .32], [80, .20], [83, .20]];
const T_TH = { O: [[80, 22], [96, 21.8], [104, 21.2], [112, 21]], G: [[80, -1], [88, -1], [95, 0.1], [104, 1.5], [112, 1.5]], ZB: [[80, 10.5], [91, 10], [97, 9], [101, 8], [104, 7.4], [112, 7.2]], ZF: [[80, 9], [84, 9], [91, 9.8], [97, 9.2], [101, 8.4], [104, 9.4], [108, 9.0], [112, 8.5]] };
const T_SH = { O: [[97, 21], [104, 21], [113, 21.3], [118, 20], [123, 18], [129, 18]], G: [[97, 1.5], [113, 1.5], [118, 1.7], [123, 2.0], [129, 2.0]], ZB: [[97, 7.4], [101, 7.2], [104, 7.0], [108, 8.8], [112, 10.4], [115, 10.6], [119, 9.0], [123, 6.4], [129, 5.5]], ZF: [[97, 8.4], [101, 8.4], [104, 9.4], [107, 9.0], [109, 8.0], [114, 7.2], [120, 6.4], [123, 6.0], [129, 5.5]] };
const PROF = [[33, 2.5, 2.5], [34, 3.5, 3.5], [36, 5.5, 5.5], [39, 7.2, 7.4], [44, 7.8, 7.6], [50, 7.8, 7.8], [55, 6.8, 7.2], [59, 5.4, 5.8], [62, 6.8, 5.8], [66, 6.9, 5.6], [71, 5.6, 5.0], [75, 4.4, 4.4], [76, 4.2, 4.0], [78, 5.0, 4.2], [81, 5.0, 4.2], [84, 3.8, 3.2], [86, 2.0, 2.0]];
// ---- round 2 numbers ----
const SEX = { M: { belly: 1.0, glute: 0.85, thigh: 0.90 }, F: { belly: 0.85, glute: 1.20, thigh: 1.10 } };          // R5: where fat depth goes, by sex
const TF = [[84, 1.0], [91, .90], [100, .65], [104, .45], [108, .50], [113, .55], [119, .40], [123, .25], [129, .25]];   // R3: share of the fat width that a leg row keeps (knee, ankle slim)
const RANGE = { chest: [.48, .72], waist: [.50, .68], hips: [.45, .68], thigh: [.78, .95], knee: [.80, .92], calf: [.85, .98], upper: [.80, .95], fore: [.75, .90] };   // R2: depth / core width
const STEP = 1.0, UNDER_GLUTE = 2.7;                                                                                  // R1: px per row; the glute-to-thigh ledge of M04 (13 - 10.3)
const arc = (y) => Math.sqrt(Math.max(0, 1 - ((y - 75) / 11) ** 2));                                                  // R4: round glute, top at row 75
const BODIES = { M04: ['M', 0, 4], M00: ['M', 0, 0], F00: ['F', 0, 0], M44: ['M', 4, 4], F44: ['F', 4, 4] };
const leanOf = (id) => id[0] + '0' + id[2];
const armW = (id, y) => { const P = Wd[id].parts; let x0 = 999, x1 = -1; for (const k of ['upperL', 'foreL', 'handL']) { const p = P[k], r = y >= p.y0 ? p.rows[y - p.y0] : null; if (r) { x0 = Math.min(x0, r[0]); x1 = Math.max(x1, r[1]); } } return x1 < 0 ? null : (x1 - x0 - 2) / 2; };
// R1: smooth what the rule ADDS to M04's table (1-2-1 twice), then no step above STEP px per row (peaks are cut, never raised)
function smooth(rows, ys, i, ref) {
  let d = ys.map((y) => rows[y][i] - ref(y));
  for (let n = 0; n < 2; n++) d = d.map((v, j) => (d[Math.max(0, j - 1)] + 2 * v + d[Math.min(d.length - 1, j + 1)]) / 4);
  const v = ys.map((y, j) => ref(y) + d[j]);
  for (let n = 0; n < 40; n++) for (let j = 0; j < v.length; j++) { const lo = Math.min(j > 0 ? v[j - 1] : 1e9, j < v.length - 1 ? v[j + 1] : 1e9); if (v[j] > lo + STEP) v[j] = lo + STEP; }
  ys.forEach((y, j) => { rows[y][i] = v[j]; });
}
const clampRatio = (row, [lo, hi], w) => { const d = row[0] + row[1], r = d / w; const t = r < lo ? lo : r > hi ? hi : r; if (t !== r) { row[0] *= t / r; row[1] *= t / r; return true; } return false; };
function shape(id) {
  const [sex, fat, mus] = BODIES[id], u = fat / 4, v = mus / 4, L = leanOf(id), fem = sex === 'F', ms = fem ? 0.6 : 1.0, S = SEX[sex], k = K;
  const o = { id, torso: {}, shorts: {}, thigh: {}, shin: {}, arm: {}, flags: [] };
  // note 3: bust = a round dome, not a triangle. Height 2 + 0.6 fat, top at row 42.5 + fat / 2, 7..9 rows up, 6 rows down
  const bc = 42.5 + 0.5 * fat, bH = fem ? 2 + 0.6 * fat : 0, bust = (y) => { if (!fem) return 0; const t = y + 0.5 <= bc ? (bc - y - 0.5) / (bc - 35.5) : (y + 0.5 - bc) / 6.5; return t >= 1 ? 0 : bH * (1 - t ** 2.2); };
  const dWs = (part, y, y0, y1) => { let n = 0, t = 0; for (let j = -2; j <= 2; j++) { const yy = Math.max(y0, Math.min(y1, y + j)); const a = core(id, part, yy), b = core(L, part, yy); if (a != null && b != null) { t += a - b; n++; } } return n ? t / n : 0; };
  const sexF = (y) => tab([[50, 1], [57, S.belly]], y);                    // R5: the belly share of the sex, from row 57 down
  for (let y = 32; y <= 68; y++) {
    const yy = Math.max(36, Math.min(67, y)), W = core(id, 'torso', y), Wl = core(L, 'torso', y) ?? W, W4 = core('M04', 'torso', y); if (W == null) continue;
    let F = tab(F04, yy) + 0.18 * (Wl - W4) - (1 - ms * v) * tab(MF, yy) + bust(y) + k * tab(fem ? GFf : GF, yy) * sexF(y) * dWs('torso', y, 34, 67);
    let B = tab(B04, yy) + 0.14 * (Wl - W4) - (1 - ms * v) * tab(MB, yy) + k * tab(GB, yy) * dWs('torso', y, 34, 67) - (fem && y >= 57 && y <= 65 ? 0.5 : 0);
    o.torso[y] = [F, B, W];
  }
  const T = o.torso, ty = Object.keys(T).map(Number).filter((y) => y >= 36);
  // R4: natural side profile, as minimums (M04 already has them: nothing moves there). Chest in front of the waist (lean bodies), hollow lower back
  for (let y = 59; y <= 65; y++) { if (fat < 2) T[y][0] = Math.min(T[y][0], T[47][0] - 2.0); T[y][1] = Math.min(T[y][1], T[47][1] - 1.5); }
  for (const y of ty) { const reg = y >= 43 && y <= 50 ? 'chest' : y >= 57 && y <= 64 ? 'waist' : null; if (reg && clampRatio(T[y], RANGE[reg], T[y][2])) o.flags.push(reg + ' ratio clamped at row ' + y); }
  smooth(T, ty, 0, (y) => tab(F04, Math.min(67, y))); smooth(T, ty, 1, (y) => tab(B04, Math.min(67, y)));
  for (let y = 32; y <= 35; y++) if (T[y]) { const c = { 32: [.154, .2], 33: [.538, .7], 34: [.846, 1], 35: [.923, 1] }[y]; T[y][0] = T[36][0] * c[0]; T[y][1] = T[36][1] * c[1]; }
  // shorts. R4 + note 1: the fat and the female glute sit on a round arc with its top at row 75 (was: straight ramps with the top at the hem)
  for (let y = 68; y <= 83; y++) {
    const W = core(id, 'shorts', y), Wl = core(L, 'shorts', y), W4 = core('M04', 'shorts', y), fw = dWs('shorts', y, 68, 83);
    o.shorts[y] = [tab(ZF04, y) + 0.18 * (Wl - W4) + k * tab(GFs, y) * S.belly * fw, tab(ZB04, y) + 0.14 * (Wl - W4) + (k * 0.45 * S.glute * fw + (fem ? 1 : 0)) * arc(y), W];
  }
  const SY = Object.keys(o.shorts).map(Number);
  for (let y = 72; y <= 80; y++) if (clampRatio(o.shorts[y], RANGE.hips, o.shorts[y][2])) o.flags.push('hips ratio clamped at row ' + y);
  smooth(o.shorts, SY, 0, (y) => tab(ZF04, y)); smooth(o.shorts, SY, 1, (y) => tab(ZB04, y));
  const Bpeak = Math.max(...SY.map((y) => o.shorts[y][1]));
  // legs. R6: joint-to-joint line + muscle bulge; R3: the fat width and depth taper to the joints; note 2
  const Wt = Wd[id].parts.thighL.w, Wtl = Wd[L].parts.thighL.w, sl = Wtl / 23, dW = Wt - Wtl; o.leg = { Wt, Wtl, sl, dW };
  const mfP = (0.55 + 0.45 * v) * (1 - 0.35 * u), mfN = (0.55 + 0.45 * v) * (1 - 0.60 * u);     // bulges / hollows: muscle makes them, fat softens them (M04: 1, 1)
  const bulge = (pts, y, ya, yb) => { const t = tab(pts, y); if (y < ya || y > yb) return t; const b = tab(pts, ya) + (tab(pts, yb) - tab(pts, ya)) * (y - ya) / (yb - ya), d = t - b; return b + d * (d > 0 ? mfP : mfN); };
  for (let y = 80; y <= 112; y++) { const tf = tab(TF, y); o.thigh[y] = [bulge(T_TH.ZF, y, 84, 104) * sl + k * 0.35 * S.thigh * dW * tf, bulge(T_TH.ZB, y, 84, 104) * sl + k * 0.60 * S.thigh * dW * tf, (tab(T_TH.O, y) - tab(T_TH.G, y)) * sl + dW * tf, (1 - tf) * dW / 2]; }
  for (let y = 97; y <= 129; y++) { const tf = tab(TF, y); o.shin[y] = [bulge(T_SH.ZF, y, 104, 123) * sl + k * 0.15 * dW * tf, bulge(T_SH.ZB, y, 104, 123) * sl + k * 0.50 * dW * tf, (tab(T_SH.O, y) - tab(T_SH.G, y)) * sl + dW * tf, (1 - tf) * dW / 2]; }
  // note 1: the back of the thigh follows the glute: the ledge under the glute is never more than M04's (2.7 px), fading out by row 97
  const lift = Math.max(0, Bpeak - UNDER_GLUTE - o.thigh[84][1]); o.under_glute = { Bpeak, lift };
  for (let y = 80; y <= 96; y++) o.thigh[y][1] += lift * (y <= 86 ? 1 : (97 - y) / 11);
  for (let y = 86; y <= 98; y++) if (clampRatio(o.thigh[y], RANGE.thigh, o.thigh[y][2])) o.flags.push('thigh ' + y);
  for (let y = 102; y <= 106; y++) { if (clampRatio(o.thigh[y], RANGE.knee, o.thigh[y][2])) o.flags.push('knee ' + y); clampRatio(o.shin[y], RANGE.knee, o.shin[y][2]); }
  for (let y = 110; y <= 117; y++) if (clampRatio(o.shin[y], RANGE.calf, o.shin[y][2])) o.flags.push('calf ' + y);
  const TYs = Object.keys(o.thigh).map(Number), NYs = Object.keys(o.shin).map(Number);
  for (const i of [0, 1]) { smooth(o.thigh, TYs, i, (y) => tab(i ? T_TH.ZB : T_TH.ZF, y)); smooth(o.shin, NYs, i, (y) => tab(i ? T_SH.ZB : T_SH.ZF, y)); }
  o.shoe = { width_scale: o.shin[123][2] / 16, length_scale: 1.0 };
  // arms. R6 the same way (shoulder - elbow - wrist lines + bulge), R2 range
  const sho = Wd[id].pivots.upperL[1], top = Wd[id].parts.upperL.y0, pf = PROF.map((p) => [p[0], p[1]]), pb = PROF.map((p) => [p[0], p[2]]);
  const ab = (pts, ym) => ym <= 44 || ym >= 75 ? tab(pts, ym) : ym <= 59 ? bulge(pts, ym, 44, 59) : bulge(pts, ym, 59, 75);
  for (let y = top; y <= 85; y++) {
    const ym = y <= sho ? 33 + (y - top) * 11 / (sho - top) : y < 59 ? 44 + (y - sho) * 15 / (59 - sho) : y, a = armW(id, y), a4 = armW('M04', Math.round(ym)); if (a == null || a4 == null) continue;
    const s = a / a4; let f = ab(pf, ym) * s * (1 + 0.04 * u), b = ab(pb, ym) * s * (1 + 0.10 * u * (y < 76 ? 1 : 0));
    const fl = Math.min(a, y < 76 ? 3.2 : 2.0); if (ym >= 39) { f = Math.max(f, fl); b = Math.max(b, fl); }
    o.arm[y] = [f, b, a];
    if (y > sho + 2 && y < 55) clampRatio(o.arm[y], RANGE.upper, 2 * a); if (y > 61 && y < 72) clampRatio(o.arm[y], RANGE.fore, 2 * a);
  }
  // note 4: the female head keeps M04's side proportion: 2 depth columns out, not 4 (depth 22, height 23; M04 24 x 25)
  const H = Wd[id].parts.head; let nmin = 99; for (let y = 29; y <= 33; y++) { const r = H.rows[y - H.y0]; if (r) nmin = Math.min(nmin, r[1] - r[0] - 2); }
  const jawW = H.rows[25 - H.y0][1] - H.rows[25 - H.y0][0] - 2, nw = Math.min(nmin, Math.round(0.68 * jawW));
  o.head = fem ? { NECKW: nw, depth: 22, YTOP: 3, YC: 13, ZC: 9.5, R: 10.5, BN: 8.5 - nw / 2, del_rows: [6, 7], del_cols_x: [9, 10, 19, 20], del_cols_depth: [3, 14] } : { NECKW: nw, depth: 24, YTOP: 1, YC: 12, ZC: 10, R: 11, BN: 9.5 - nw / 2 };
  // R8: volume index (ellipse slices; body without head and shoes), expected = (0.55 + 0.45 v)(1 + 0.65 u), female x 0.92
  const A = (r, w) => Math.PI / 4 * (r[0] + r[1]) * (w ?? r[2]) * 1.06; let vol = 0;
  for (const y in o.torso) vol += A(o.torso[y]); for (const y in o.shorts) vol += A(o.shorts[y]); for (const y in o.thigh) if (+y >= 84 && +y <= 104) vol += 2 * A(o.thigh[y]); for (const y in o.shin) if (+y > 104 && +y <= 123) vol += 2 * A(o.shin[y]);
  for (const y in o.arm) vol += 2 * A(o.arm[y], 2 * o.arm[y][2]) * (+y >= 50 && +y <= 56 ? 11 / 7 : +y >= 65 && +y <= 71 ? 9 / 7 : 1);
  o.volume = vol; o.volume_expected_index = (0.55 + 0.45 * v) * (1 + 0.65 * u) * (fem ? 0.92 : 1);
  // R10: the side view must read: px by which each feature stands out
  const mx = (rows, i, a, b) => Math.max(...Object.keys(rows).map(Number).filter((y) => y >= a && y <= b).map((y) => rows[y][i]));
  const mn = (rows, i, a, b) => Math.min(...Object.keys(rows).map(Number).filter((y) => y >= a && y <= b).map((y) => rows[y][i]));
  o.read = { chest_over_waist: fat < 2 ? mx(T, 0, 42, 50) - mn(T, 0, 59, 65) : null, belly_over_chest: fat >= 2 && !fem ? mx(T, 0, 55, 66) - T[40][0] : null, belly_over_hips: fat >= 2 ? mx(T, 0, 55, 66) - o.shorts[78][0] : null, glute_over_waist_back: Bpeak - mn(T, 1, 59, 65), glute_over_thigh: Bpeak - o.thigh[92][1], bust_over_underbust: fem ? mx(T, 0, 40, 47) - mn(T, 0, 48, 53) : null, back_hollow: mx(T, 1, 44, 54) - mn(T, 1, 59, 65) };
  return o;
}
const OUT = {}; for (const id in BODIES) OUT[id] = shape(id);
fs.writeFileSync(new URL('shape_numbers_r2.json', HERE), JSON.stringify(OUT, (k, v) => typeof v === 'number' ? Math.round(v * 100) / 100 : v));
const r1 = (x) => x == null ? '-' : Math.round(x * 10) / 10;
// M04 must not move
let md = 0; for (const part of ['torso', 'shorts', 'thigh', 'shin', 'arm']) for (const y in OUT.M04[part]) for (const i of [0, 1, 2]) md = Math.max(md, Math.abs(OUT.M04[part][y][i] - OLD.M04.A[part][y][i]));
console.log('M04 reference: max change round 1 -> round 2 =', md.toFixed(4), ' flags', OUT.M04.flags.join(','));
for (const id of ['M00', 'F00', 'M44', 'F44']) {
  const n = OUT[id], o = OLD[id].A; console.log('\n=== ' + id + '  flags: ' + (n.flags.length ? [...new Set(n.flags.map((f) => f.split(' ')[0]))].join(', ') : 'none'));
  const line = (part, ys, i, lab) => console.log('  ' + lab.padEnd(22) + ys.map((y) => (y + ': ' + r1(o[part][y][i]) + '>' + r1(n[part][y][i])).padEnd(18)).join(''));
  line('torso', [39, 43, 45, 47, 50, 53, 57, 60, 64, 67], 0, 'torso front'); line('torso', [39, 47, 53, 57, 60, 64, 67], 1, 'torso back');
  line('shorts', [68, 70, 72, 74, 76, 78, 80, 83], 0, 'shorts front'); line('shorts', [68, 70, 72, 74, 76, 78, 80, 83], 1, 'shorts back');
  line('thigh', [84, 91, 97, 104], 0, 'thigh front'); line('thigh', [84, 88, 91, 97, 104], 1, 'thigh back'); line('thigh', [84, 91, 97, 104], 2, 'thigh width');
  line('shin', [104, 110, 115, 119, 123], 0, 'shin front'); line('shin', [104, 110, 115, 119, 123], 1, 'shin back'); line('shin', [104, 110, 115, 119, 123], 2, 'shin width');
  console.log('  leg centre moves in (px): knee ' + r1(n.thigh[104][3]) + ', calf ' + r1(n.shin[115][3]) + ', ankle ' + r1(n.shin[123][3]) + '; shoe width scale ' + r1(OLD[id].A.shoe.width_scale * 100) / 100 + '>' + Math.round(n.shoe.width_scale * 100) / 100);
  const sho = Wd[id].pivots.upperL[1], ay = [sho, Math.round((sho + 59) / 2), 59, 64, 75]; line('arm', ay, 0, 'arm front'); line('arm', ay, 1, 'arm back');
  console.log('  under glute: peak ' + r1(n.under_glute.Bpeak) + ', thigh back lifted ' + r1(n.under_glute.lift) + '; head ' + JSON.stringify(n.head));
  console.log('  read (px): ' + Object.entries(n.read).map(([k, v]) => k + ' ' + r1(v)).join(', '));
  let st = 0; for (const [part, a] of [['torso', 37], ['shorts', 69], ['thigh', 85], ['shin', 98]]) for (const y in n[part]) if (+y >= a && n[part][y - 1]) for (const i of [0, 1]) st = Math.max(st, Math.abs(n[part][y][i] - n[part][y - 1][i]));
  console.log('  steepest step ' + r1(st) + ' px/row; volume index ' + (n.volume / OUT.M04.volume).toFixed(2) + ' (expected ' + n.volume_expected_index.toFixed(2) + ')');
}
