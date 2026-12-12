// scratch: the SHAPE RULE as numbers (SHAPE-RULE.md), from widths.json (measure.mjs). node compute.mjs <worktree root>
// Writes shape_numbers.json + side_profiles.png (side silhouettes, face to the right) and prints the tables.
import fs from 'node:fs';
const WT = process.argv[2], HERE = WT + '/docs/moodboard/lifter-3d/blender/pilot/shape_plan/';
const { png } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const Wd = JSON.parse(fs.readFileSync(HERE + 'widths.json'));
const tab = (pts, y) => { if (y <= pts[0][0]) return pts[0][1]; for (let i = 1; i < pts.length; i++) if (y <= pts[i][0]) { const [y0, v0] = pts[i - 1], [y1, v1] = pts[i]; return v0 + (v1 - v0) * (y - y0) / (y1 - y0); } return pts[pts.length - 1][1]; };
const core = (id, part, y) => { const p = Wd[id].parts[part]; const r = p.rows[y - p.y0]; return r ? r[1] - r[0] - 2 : null; };
const VAR = { A: 0.45, B: 0.70, C: 0.95 };
// ---- M04 tables, keyed by CELL y (torso picture row r = cell y 31 + r) ----
const F04 = [[36, 13], [39, 14], [43, 14.5], [47, 15], [53, 14.5], [57, 12], [61, 10.5], [64, 10.5], [67, 10.5]];
const B04 = [[36, 10], [39, 10], [43, 10.5], [47, 12], [53, 12], [57, 11], [61, 8.5], [64, 8.5], [67, 9.5]];
const MF = [[36, 0], [39, 0.5], [43, 1], [47, 1.5], [53, 2], [57, 1], [61, 0], [67, 0]];       // what muscle 4 adds over muscle 0 (front)
const MB = [[36, 0], [43, 0], [47, 1.5], [53, 2], [57, 2], [61, 0], [64, 0], [67, 0.5]];         // (back)
const GF = [[34, .20], [39, .25], [43, .40], [47, .45], [52, .68], [57, .82], [60, .85], [64, .85], [67, .75]];   // share of the fat width that goes to the FRONT reach
const GFf = [[34, .20], [39, .40], [43, .60], [47, .60], [52, .68], [57, .82], [60, .85], [64, .85], [67, .75]];  // female
const GB = [[34, .30], [39, .35], [43, .35], [47, .30], [52, .28], [57, .25], [64, .25], [67, .30]];
const ZF04 = [[68, 8], [69, 9], [70, 9.5], [71, 10], [83, 10]], ZB04 = [[68, 9], [69, 10], [70, 10], [71, 11], [72, 11], [73, 12], [74, 12], [75, 13], [78, 13], [79, 12.5], [80, 12], [81, 11.5], [82, 11], [83, 10.5]];
const GFs = [[68, .72], [72, .55], [76, .32], [80, .20], [83, .20]], GBs = [[68, .30], [72, .40], [76, .45], [80, .45], [83, .40]];
const T_TH = { O: [[80, 22], [96, 21.8], [104, 21.2], [112, 21]], G: [[80, -1], [88, -1], [95, 0.1], [104, 1.5], [112, 1.5]], ZB: [[80, 10.5], [91, 10], [97, 9], [101, 8], [104, 7.4], [112, 7.2]], ZF: [[80, 9], [84, 9], [91, 9.8], [97, 9.2], [101, 8.4], [104, 9.4], [108, 9.0], [112, 8.5]] };
const T_SH = { O: [[97, 21], [104, 21], [113, 21.3], [118, 20], [123, 18], [129, 18]], G: [[97, 1.5], [113, 1.5], [118, 1.7], [123, 2.0], [129, 2.0]], ZB: [[97, 7.4], [101, 7.2], [104, 7.0], [108, 8.8], [112, 10.4], [115, 10.6], [119, 9.0], [123, 6.4], [129, 5.5]], ZF: [[97, 8.4], [101, 8.4], [104, 9.4], [107, 9.0], [109, 8.0], [114, 7.2], [120, 6.4], [123, 6.0], [129, 5.5]] };
const PROF = [[33, 2.5, 2.5], [34, 3.5, 3.5], [36, 5.5, 5.5], [39, 7.2, 7.4], [44, 7.8, 7.6], [50, 7.8, 7.8], [55, 6.8, 7.2], [59, 5.4, 5.8], [62, 6.8, 5.8], [66, 6.9, 5.6], [71, 5.6, 5.0], [75, 4.4, 4.4], [76, 4.2, 4.0], [78, 5.0, 4.2], [81, 5.0, 4.2], [84, 3.8, 3.2], [86, 2.0, 2.0]];
const BODIES = { M04: ['M', 0, 4], M00: ['M', 0, 0], F00: ['F', 0, 0], M44: ['M', 4, 4], F44: ['F', 4, 4] };
const leanOf = (id) => id[0] + '0' + id[2];
const armW = (id, y) => { const P = Wd[id].parts; const c = (p) => { const r = p.rows[y - p.y0]; return y >= p.y0 && r ? r : null; }; let x0 = 999, x1 = -1; for (const k of ['upperL', 'foreL', 'handL']) { const r = c(P[k]); if (r) { x0 = Math.min(x0, r[0]); x1 = Math.max(x1, r[1]); } } return x1 < 0 ? null : (x1 - x0 - 2) / 2; };
function shape(id, k) {
  const [sex, fat, mus] = BODIES[id], u = fat / 4, v = mus / 4, L = leanOf(id), fem = sex === 'F', ms = fem ? 0.6 : 1.0;
  const o = { id, k, torso: {}, shorts: {}, thigh: {}, shin: {}, arm: {} };
  const peak = 42 + 0.5 * fat, bustH = fem ? 2 + 1.0 * fat : 0;
  const bust = (y) => !fem ? 0 : y <= 35 || y >= peak + 6 ? 0 : y < peak ? bustH * (y - 35) / (peak - 35) : y <= peak + 1 ? bustH : bustH * (peak + 6 - y) / 5;
  const dWs = (part, y, y0, y1) => { let n = 0, t = 0; for (let j = -2; j <= 2; j++) { const yy = Math.max(y0, Math.min(y1, y + j)); const a = core(id, part, yy), b = core(L, part, yy); if (a != null && b != null) { t += a - b; n++; } } return n ? t / n : 0; };
  for (let y = 32; y <= 68; y++) {
    const yy = Math.max(36, Math.min(67, y));
    const W = core(id, 'torso', y), Wl = core(L, 'torso', y) ?? W, W4 = core('M04', 'torso', y); if (W == null) continue;
    let F = tab(F04, yy) + 0.18 * (Wl - W4) - (1 - ms * v) * tab(MF, yy) + bust(y) + k * tab(fem ? GFf : GF, yy) * dWs('torso', y, 34, 67);
    let B = tab(B04, yy) + 0.14 * (Wl - W4) - (1 - ms * v) * tab(MB, yy) + k * tab(GB, yy) * dWs('torso', y, 34, 67) - (fem && y >= 57 && y <= 65 ? 0.5 : 0);
    if (y <= 35) { const c = { 32: [.154, .2], 33: [.538, .7], 34: [.846, 1], 35: [.923, 1] }[y]; F *= c[0]; B *= c[1]; }
    o.torso[y] = [F, B, W];
  }
  for (let y = 68; y <= 83; y++) {
    const W = core(id, 'shorts', y), Wl = core(L, 'shorts', y), W4 = core('M04', 'shorts', y);
    const gl = fem ? tab([[68, 0], [73, 1], [80, 1], [83, 0]], y) : 0;
    o.shorts[y] = [tab(ZF04, y) + 0.18 * (Wl - W4) + k * tab(GFs, y) * dWs('shorts', y, 68, 83), tab(ZB04, y) + 0.14 * (Wl - W4) + gl + k * tab(GBs, y) * dWs('shorts', y, 68, 83), W];
  }
  const Wt = Wd[id].parts.thighL.w, Wtl = Wd[L].parts.thighL.w, sl = Wtl / 23, dW = Wt - Wtl; o.leg = { Wt, Wtl, sl, dW };
  for (let y = 80; y <= 112; y++) o.thigh[y] = [tab(T_TH.ZF, y) * sl + k * 0.35 * dW, tab(T_TH.ZB, y) * sl + k * 0.60 * dW, (tab(T_TH.O, y) - tab(T_TH.G, y)) * sl + dW];
  for (let y = 97; y <= 129; y++) { const a = tab([[97, .50], [115, .50], [123, .30], [129, .30]], y), tf = tab([[97, 1], [115, 1], [123, .8], [129, .8]], y); o.shin[y] = [tab(T_SH.ZF, y) * sl + k * 0.15 * dW, tab(T_SH.ZB, y) * sl + k * a * dW, (tab(T_SH.O, y) - tab(T_SH.G, y)) * sl + dW * tf]; }
  const sho = Wd[id].pivots.upperL[1], top = Wd[id].parts.upperL.y0;
  for (let y = top; y <= 85; y++) {
    const ym = y <= sho ? 33 + (y - top) * 11 / (sho - top) : y < 59 ? 44 + (y - sho) * 15 / (59 - sho) : y;       // the M04 row this row maps to
    const a = armW(id, y), a4 = armW('M04', Math.round(ym)); if (a == null || a4 == null) continue;
    const s = a / a4; let f = tab(PROF.map((p) => [p[0], p[1]]), ym) * s, b = tab(PROF.map((p) => [p[0], p[2]]), ym) * s;
    if (y > sho && y < 59) { f *= 0.92 + 0.08 * v; b *= 0.92 + 0.08 * v; }
    f *= 1 + 0.04 * u; b *= 1 + 0.10 * u * (y < 76 ? 1 : 0);
    const fl = Math.min(a, y < 76 ? 3.2 : 2.0); if (ym >= 39) { f = Math.max(f, fl); b = Math.max(b, fl); }
    o.arm[y] = [f, b, a];
  }
  // neck
  const H = Wd[id].parts.head; let nmin = 99; for (let y = 29; y <= 33; y++) { const r = H.rows[y - H.y0]; if (r) nmin = Math.min(nmin, r[1] - r[0] - 2); }
  const jaw = H.rows[25 - H.y0]; const jawW = jaw[1] - jaw[0] - 2;
  o.neck = { drawn_core_min: nmin, jaw_core: jawW, NECKW: Math.min(nmin, Math.round(0.68 * jawW)) };
  o.head = { skull_core: H.rows[14 - H.y0][1] - H.rows[14 - H.y0][0] - 2, jaw_core: jawW, taper: [26, 27, 28].map((y, i) => Math.round(Math.min(H.rows[y - H.y0][1] - H.rows[y - H.y0][0] - 2, jawW * [.91, .82, .73][i]))) };
  // joints, exponents, head constants
  const A = (y) => o.arm[y] || [0, 0, 0], kn = (o.thigh[104][0] + o.thigh[104][1]) / 2, an = (o.shin[123][0] + o.shin[123][1]) / 2, hp = (o.thigh[85][0] + o.thigh[85][1]) / 2;
  o.joints = { R_SHO: Math.min(A(sho)[0], A(sho)[1], A(sho)[2]) - 0.6, R_ELB: Math.min(A(59)[0], A(59)[1]) - 0.2, R_WRI: Math.min(A(75)[0], A(75)[1]) * 0.886, cap_hip: 0.62 * hp, cap_knee: 0.95 * kn, cap_ankle: 0.89 * an, sho_row: sho, arm_top_row: top };
  o.exp = { torso_front: 2.8 - 0.4 * u, torso_back: 2.2, flank_back_rows_55_74: 2.2 + 0.5 * u, shorts_front: 3.0 - 0.4 * u };
  const nw = o.neck.NECKW; o.neck.socket_R = nw / 2;
  o.head.consts = fem ? { YTOP: 3, YC: 13, ZC: 8.5, R: 9.5, YN: 24, BN: 7.5 - nw / 2, del_rows: [6, 7], del_cols_x: [9, 10, 19, 20], del_cols_depth: [3, 4, 14, 15] } : { YTOP: 1, YC: 12, ZC: 10, R: 11, YN: 24, BN: 9.5 - nw / 2 };
  o.shoe = { width_scale: Wd[id].parts.shoeL.w / 26, length_scale: 0.5 + 0.5 * Wd[id].parts.shoeL.w / 26 };
  return o;
}
const OUT = {}; const r1 = (x) => Math.round(x * 10) / 10;
for (const id of Object.keys(BODIES)) { OUT[id] = {}; for (const [vn, k] of Object.entries(VAR)) OUT[id][vn] = shape(id, k); }
fs.writeFileSync(HERE + 'shape_numbers.json', JSON.stringify(OUT, (k, v) => typeof v === 'number' ? Math.round(v * 100) / 100 : v));
const TY = [32, 33, 34, 36, 39, 43, 45, 47, 50, 53, 57, 60, 64, 67];
for (const id of Object.keys(BODIES)) {
  console.log('\n=== ' + id + '  neck ' + JSON.stringify(OUT[id].A.neck) + ' head ' + JSON.stringify(OUT[id].A.head) + ' leg ' + JSON.stringify(OUT[id].A.leg));
  console.log('torso   y: ' + TY.map((y) => String(y).padStart(11)).join(''));
  console.log('  core W : ' + TY.map((y) => String(OUT[id].A.torso[y]?.[2] ?? '-').padStart(11)).join(''));
  for (const vn of 'ABC') console.log('  ' + vn + ' F/B  : ' + TY.map((y) => { const t = OUT[id][vn].torso[y]; return (t ? r1(t[0]) + '/' + r1(t[1]) : '-').padStart(11); }).join(''));
  const SY = [68, 70, 72, 74, 76, 78, 80, 83];
  console.log('shorts  y: ' + SY.map((y) => String(y).padStart(11)).join('')); console.log('  core W : ' + SY.map((y) => String(OUT[id].A.shorts[y][2]).padStart(11)).join(''));
  for (const vn of 'ABC') console.log('  ' + vn + ' F/B  : ' + SY.map((y) => { const t = OUT[id][vn].shorts[y]; return (r1(t[0]) + '/' + r1(t[1])).padStart(11); }).join(''));
  const LY = [80, 84, 91, 97, 101, 104, 108, 112]; console.log('thigh   y: ' + LY.map((y) => String(y).padStart(11)).join('')); console.log('  width  : ' + LY.map((y) => String(r1(OUT[id].A.thigh[y][2])).padStart(11)).join(''));
  for (const vn of 'ABC') console.log('  ' + vn + ' F/B  : ' + LY.map((y) => { const t = OUT[id][vn].thigh[y]; return (r1(t[0]) + '/' + r1(t[1])).padStart(11); }).join(''));
  const NY = [97, 104, 108, 112, 115, 119, 123, 129]; console.log('shin    y: ' + NY.map((y) => String(y).padStart(11)).join('')); console.log('  width  : ' + NY.map((y) => String(r1(OUT[id].A.shin[y][2])).padStart(11)).join(''));
  for (const vn of 'ABC') console.log('  ' + vn + ' F/B  : ' + NY.map((y) => { const t = OUT[id][vn].shin[y]; return (r1(t[0]) + '/' + r1(t[1])).padStart(11); }).join(''));
  const sho = Wd[id].pivots.upperL[1]; const AY = [35, sho, Math.round((sho + 59) / 2), 59, 64, 71, 75, 79];
  console.log('arm     y: ' + AY.map((y) => String(y).padStart(11)).join('')); console.log('  half W : ' + AY.map((y) => String(OUT[id].A.arm[y]?.[2] ?? '-').padStart(11)).join(''));
  console.log('  f/b    : ' + AY.map((y) => { const t = OUT[id].A.arm[y]; return (t ? r1(t[0]) + '/' + r1(t[1]) : '-').padStart(11); }).join(''));
  // checks: slope of F and B per row, in the torso
  for (const vn of 'ABC') { let mx = 0, at = 0; const T = OUT[id][vn].torso; for (let y = 36; y <= 67; y++) for (const i of [0, 1]) { const d = Math.abs(T[y][i] - T[y - 1][i]); if (d > mx) { mx = d; at = y; } } console.log('  check ' + vn + ': steepest torso step ' + r1(mx) + ' px/row at y ' + at + '; depth/width at y60 ' + r1((T[60][0] + T[60][1]) / T[60][2]) + ', at y47 ' + r1((T[47][0] + T[47][1]) / T[47][2])); }
}
// ---- side profiles picture: face to the right; one column per variant, one row per body ----
const S = 2, CW = 80, CH = 140, ids = Object.keys(BODIES), IW = CW * 3 * S, IH = CH * ids.length * S, px = new Uint8Array(IW * IH * 4).fill(255);
const put = (X, Y, c) => { for (let a = 0; a < S; a++) for (let b = 0; b < S; b++) { const i = ((Y * S + b) * IW + X * S + a) * 4; if (i >= 0 && i < px.length) { px[i] = c[0]; px[i + 1] = c[1]; px[i + 2] = c[2]; px[i + 3] = 255; } } };
const span = (col, row, y, zb, zf, c) => { for (let z = Math.round(-zb); z < Math.round(zf); z++) put(col * CW + 36 + z, row * CH + y, c); };
ids.forEach((id, r) => ['A', 'B', 'C'].forEach((vn, c) => {
  const o = OUT[id][vn], fem = id[0] === 'F', nw = o.neck.NECKW, hs = fem ? 20 / 24 : 1;
  for (let y = fem ? 6 : 4; y <= 28; y++) { const t = (y - (fem ? 6 : 4)) / (28 - (fem ? 6 : 4)); const d = 11.5 * hs * Math.pow(Math.max(0, 1 - Math.pow(Math.abs(2 * t - 0.95), 2.6)), 1 / 2.6); span(c, r, y, d + 1 - (1 - hs) * 4, d + 1 + (t > 0.5 ? 0.8 : 0), [210, 170, 140]); }
  for (let y = 29; y <= 34; y++) span(c, r, y, nw / 2 + 0.5, nw / 2 - 0.5, [200, 160, 130]);
  for (const y in o.torso) span(c, r, +y, o.torso[y][1], o.torso[y][0], [120, 110, 190]);
  for (const y in o.shorts) span(c, r, +y, o.shorts[y][1], o.shorts[y][0], [60, 60, 90]);
  for (const y in o.thigh) if (+y >= 84) span(c, r, +y, o.thigh[y][1], o.thigh[y][0], [210, 170, 140]);
  for (const y in o.shin) if (+y > 104) span(c, r, +y, o.shin[y][1], o.shin[y][0], [200, 160, 130]);
  for (let y = 125; y <= 134; y++) span(c, r, y, 8.5 * (0.5 + 0.5 * o.leg.Wt / 23), 20.5 * (0.5 + 0.5 * o.leg.Wt / 23) * (y < 129 ? 0.5 : 1), [90, 90, 90]);
  for (const y in o.arm) span(c, r, +y + (+y > 50 ? 4 : 0) + (+y > 65 ? 2 : 0), o.arm[y][1], o.arm[y][0], [170, 120, 100]);
}));
fs.writeFileSync(HERE + 'side_profiles.png', png(IW, IH, (x, y) => { const i = (y * IW + x) * 4; return [px[i], px[i + 1], px[i + 2], 255]; }));
