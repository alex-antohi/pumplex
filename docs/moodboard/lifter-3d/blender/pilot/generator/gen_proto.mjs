// generator/gen_proto.mjs: PROTOTYPE of the data-driven body generator (plan check only, no Blender, no meshes). node gen_proto.mjs
// 1. ANSUR II -> per sex: lean-class means and BMI slopes of every measure / stature.  2. landmark heights and section sizes in game px.  3. the 50 bodies: sections, voxel count, centre of mass, lean; run time.
import fs from 'node:fs';
const A = new URL('../shape_plan/balance/ansur/', import.meta.url);
const load = (f) => { const L = fs.readFileSync(new URL(f, A), 'latin1').split(/\r?\n/).filter(Boolean); const H = L[0].split(',').map((s) => s.trim().toLowerCase().replace(/"/g, ''));
  return L.slice(1).map((l) => { const p = l.split(','); const o = {}; H.forEach((h, i) => { const v = +p[i]; if (!Number.isNaN(v)) o[h] = v; }); o.bmi = (o.weightkg / 10) / (o.stature / 1000) ** 2; return o; }); };
const D = { M: load('ANSUR_II_MALE_Public.csv'), F: load('ANSUR_II_FEMALE_Public.csv') };
const PI = Math.PI;
// derived measures (mm): breadth b and depth d of each section, height h above the floor
const SEC = {
  ankle: (o) => ({ h: o.lateralmalleolusheight, b: o.bimalleolarbreadth, d: 2 * o.anklecircumference / PI - o.bimalleolarbreadth }),
  calf: (o) => ({ h: o.tibialheight * 0.70, b: o.calfcircumference / PI, d: o.calfcircumference / PI }),
  knee: (o) => ({ h: o.kneeheightmidpatella, b: 0.465 * (o.lowerthighcircumference + o.calfcircumference) / PI, d: 0.465 * (o.lowerthighcircumference + o.calfcircumference) / PI }),
  thigh_low: (o) => ({ h: o.kneeheightmidpatella + 0.22 * (o.crotchheight - o.kneeheightmidpatella), b: o.lowerthighcircumference / PI, d: o.lowerthighcircumference / PI }),
  thigh_mid: (o) => ({ h: o.kneeheightmidpatella + 0.60 * (o.crotchheight - o.kneeheightmidpatella), b: 0.5 * (o.lowerthighcircumference + o.thighcircumference) / PI, d: 0.5 * (o.lowerthighcircumference + o.thighcircumference) / PI }),
  thigh_high: (o) => ({ h: o.crotchheight, b: o.thighcircumference / PI * 0.94, d: o.thighcircumference / PI * 1.06 }),
  hips: (o) => ({ h: o.buttockheight, b: o.hipbreadth, d: o.buttockdepth }),
  iliac: (o) => ({ h: o.iliocristaleheight, b: o.bicristalbreadth, d: 0.5 * (o.buttockdepth + o.waistdepth) }),
  waist: (o) => ({ h: o.waistheightomphalion, b: o.waistbreadth, d: o.waistdepth }),
  rib10: (o) => ({ h: o.tenthribheight, b: 0.5 * (o.waistbreadth + o.chestbreadth) * 0.96, d: 0.5 * (o.waistdepth + o.chestdepth) * 0.95 }),
  chest: (o) => ({ h: o.chestheight, b: o.chestbreadth, d: o.chestdepth }),
  shoulder: (o) => ({ h: o.acromialheight, b: o.biacromialbreadth, d: o.chestdepth * 0.78 }),
  neck: (o) => ({ h: o.cervicaleheight, b: o.neckcircumference / PI, d: o.neckcircumference / PI }),
  // arm: h = distance down from the acromion
  deltoid: (o) => ({ h: 0.12 * o.acromionradialelength, b: (o.bideltoidbreadth - o.biacromialbreadth) + 0.35 * o.bicepscircumferenceflexed / PI, d: 1.10 * o.bicepscircumferenceflexed / PI }),
  biceps: (o) => ({ h: 0.55 * o.acromionradialelength, b: 0.93 * o.bicepscircumferenceflexed / PI, d: 0.93 * o.bicepscircumferenceflexed / PI }),
  elbow: (o) => ({ h: o.acromionradialelength, b: 0.84 * o.forearmcircumferenceflexed / PI, d: 0.84 * o.forearmcircumferenceflexed / PI }),
  forearm: (o) => ({ h: o.acromionradialelength + 0.25 * o.radialestylionlength, b: 0.95 * o.forearmcircumferenceflexed / PI, d: 0.95 * o.forearmcircumferenceflexed / PI }),
  wrist: (o) => ({ h: o.acromionradialelength + o.radialestylionlength, b: 1.12 * o.wristcircumference / PI, d: 0.88 * o.wristcircumference / PI }),
};
const EXTRA = { stature: (o) => o.stature, foot: (o) => o.footlength, footb: (o) => o.footbreadthhorizontal, hand: (o) => o.handlength, troch: (o) => o.trochanterionheight, cerv: (o) => o.cervicaleheight, biacromial: (o) => o.biacromialbreadth, bideltoid: (o) => o.bideltoidbreadth };
// per sex: value / stature = a + b x BMI (least squares), for every section's h, b, d
const fit = (rows, f) => { const x = rows.map((o) => o.bmi), y = rows.map((o) => f(o) / o.stature); const n = x.length, mx = x.reduce((s, v) => s + v, 0) / n, my = y.reduce((s, v) => s + v, 0) / n; let sxy = 0, sxx = 0; for (let i = 0; i < n; i++) { sxy += (x[i] - mx) * (y[i] - my); sxx += (x[i] - mx) ** 2; } const b = sxy / sxx; return [my - b * mx, b]; };
const FIT = {}; for (const s of 'MF') { FIT[s] = {}; for (const k in SEC) for (const q of ['h', 'b', 'd']) FIT[s][k + '.' + q] = fit(D[s], (o) => SEC[k](o)[q]); for (const k in EXTRA) FIT[s][k] = fit(D[s], EXTRA[k]); }
const val = (s, key, bmi) => FIT[s][key][0] + FIT[s][key][1] * bmi;      // fraction of stature
// ---------- game frame ----------
const FLOOR = -142, SOLE = 3, NECK_Z = -34;      // sole thickness px; the neck base row of today's skeletons (the head from the art sits above it)
const BODY_PX = (NECK_Z - (FLOOR + SOLE));       // floor (bare foot) to the neck base = cervicale height in life
const KB = 1.45, KD = 0.66;                      // STYLE: one breadth factor (boxier / wider than life at this height), one depth factor on top of it (flatter)
const BMI0 = 20, BMI_STEP = 7;                   // fat level f -> BMI 20 + 7 f  (7 = the BMI change whose data waist growth equals today's 6 px waist step)
const MUS = { b: { shoulder: 4.5, chest: 3.8, rib10: 2.4, waist: 1.5, iliac: 1.5, hips: 1.5, thigh_high: 1.5, thigh_mid: 1.5, thigh_low: 1.4, knee: 1.3, calf: 1.5, ankle: 1.2, neck: 1.0, deltoid: 2.6, biceps: 2.2, elbow: 1.2, forearm: 1.6, wrist: 0.8 } };   // px a muscle level adds to the breadth: TODAY's steps (art, male corner bodies), to be measured exactly by builder step 2
const bodies = []; for (const s of 'MF') for (let f = 0; f <= 4; f++) for (let m = 0; m <= 4; m++) bodies.push([s, f, m]);
function sections(s, f, m) {
  const bmi = BMI0 + BMI_STEP * f; const scale = BODY_PX / val(s, 'cerv', BMI0); const o = {};      // px per unit of stature
  for (const k in SEC) { const h = val(s, k + '.h', BMI0) * scale, b0 = val(s, k + '.b', BMI0), bf = val(s, k + '.b', bmi) - b0, d0 = val(s, k + '.d', BMI0), df = val(s, k + '.d', bmi) - d0;
    const mb = (MUS.b[k] || 0) * m; o[k] = { h, b: KB * scale * (b0 + bf) + mb, d: KB * KD * scale * (d0 + df) + mb * 0.75 }; }
  o.scale = scale; return o;
}
const t0 = Date.now(); const out = [];
for (const [s, f, m] of bodies) {
  const S = sections(s, f, m); const legs = ['ankle', 'calf', 'knee', 'thigh_low', 'thigh_mid', 'thigh_high'], trunk = ['hips', 'iliac', 'waist', 'rib10', 'chest', 'shoulder', 'neck'], arm = ['deltoid', 'biceps', 'elbow', 'forearm', 'wrist'];
  // voxel count + centre of mass: stack of superellipse rows (n = 2.6), linear between sections; legs x 2, arms x 2; slice centre Y = 0 for now (posture comes after)
  const area = (b, d) => 0.86 * b * d;      // superellipse n 2.6: area = 0.86 x b x d (b, d full sizes)
  let V = 0, Vz = 0; const chain = (names, mult, zOf) => { for (let i = 0; i + 1 < names.length; i++) { const a = S[names[i]], c = S[names[i + 1]]; const z0 = zOf(a.h), z1 = zOf(c.h); const n = Math.max(1, Math.round(Math.abs(z1 - z0))); for (let j = 0; j < n; j++) { const t = (j + 0.5) / n; const v = mult * area(a.b + (c.b - a.b) * t, a.d + (c.d - a.d) * t); V += v; Vz += v * (z0 + (z1 - z0) * t); } } };
  const zf = (h) => FLOOR + SOLE + h; chain(legs, 2, zf); chain(['thigh_high', 'hips'], 1, zf); chain(trunk, 1, zf); const zs = zf(S.shoulder.h); chain(arm, 2, (h) => zs - h);
  const comZ = Vz / V; const hAnk = comZ - zf(S.ankle.h); out.push({ id: s + f + m, S, V, comZ, lean_px: Math.tan(3 * PI / 180) * hAnk });
}
const ms = Date.now() - t0;
const show = (id) => { const o = out.find((x) => x.id === id); console.log('\n' + id + ' voxels(est) ' + o.V.toFixed(0) + ' com Z ' + o.comZ.toFixed(1) + ' centre of mass must sit ' + o.lean_px.toFixed(1) + ' px ahead of the ankle'); for (const k in SEC) console.log('  ' + k.padEnd(11) + ' h ' + o.S[k].h.toFixed(1).padStart(6) + (['deltoid', 'biceps', 'elbow', 'forearm', 'wrist'].includes(k) ? ' (down from shoulder)' : ' -> Z ' + (FLOOR + SOLE + o.S[k].h).toFixed(1)) + '  breadth ' + o.S[k].b.toFixed(1).padStart(5) + '  depth ' + o.S[k].d.toFixed(1).padStart(5)); };
for (const id of (process.argv[2] || 'M00,F00,M04,M40,F44').split(',')) show(id);
console.log('\nfat step (px per level) of the breadth, from the data at BMI +7: ' + Object.keys(SEC).map((k) => k + ' M ' + (KB * out[0].S.scale * FIT.M[k + '.b'][1] * BMI_STEP).toFixed(1) + ' F ' + (KB * out[25].S.scale * FIT.F[k + '.b'][1] * BMI_STEP).toFixed(1)).join(' | '));
console.log('fat step of the depth: ' + Object.keys(SEC).map((k) => k + ' M ' + (KB * KD * out[0].S.scale * FIT.M[k + '.d'][1] * BMI_STEP).toFixed(1) + ' F ' + (KB * KD * out[25].S.scale * FIT.F[k + '.d'][1] * BMI_STEP).toFixed(1)).join(' | '));
console.log('foot length real-proportion px M ' + (val('M', 'foot', BMI0) * out[0].S.scale).toFixed(1) + ' F ' + (val('F', 'foot', BMI0) * out[25].S.scale).toFixed(1) + ' (today 29 with the shoe); hip joint (trochanter) Z M ' + (FLOOR + SOLE + val('M', 'troch', BMI0) * out[0].S.scale).toFixed(1) + ' F ' + (FLOOR + SOLE + val('F', 'troch', BMI0) * out[25].S.scale).toFixed(1));
console.log('50 bodies: sections + volume + centre of mass in ' + ms + ' ms');
