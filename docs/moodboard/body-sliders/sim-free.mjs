// Usability simulation of the FREE body sliders (D206): HEIGHT in 1 cm, WEIGHT in 1 kg, MUSCLE in 5 stops.
// node docs/moodboard/body-sliders/sim-free.mjs [--rows]      (no packages)
// Same 56 personas as sim.mjs. A persona knows own height (m) and weight (kg), sets HEIGHT, WEIGHT, MUSCLE.
// truth fat / muscle (0..4) are hand-labelled how the person LOOKS (thin..very heavy; none..huge): soft numbers.
// Measured: (1) can the exact numbers be set, (2) which fat picture each rule draws, (3) finger effort
// on a linear and on a bell-curve track.

// [id, sex, height m, weight kg, truth muscle 0-4, truth fat 0-4, note]
const P = [
  ['M01','m',1.90, 68,0,0,'tall thin student'], ['M02','m',1.60, 52,0,0,'short slim'],
  ['M03','m',1.63, 75,3,1,'short muscular lifter'], ['M04','m',1.65, 92,4,3,'short bulking bodybuilder'],
  ['M05','m',1.75, 80,1,2,'average'], ['M06','m',1.78, 82,1,2,'average'],
  ['M07','m',1.72, 66,1,1,'average lean'], ['M08','m',1.82, 78,2,1,'lean trainee'],
  ['M09','m',1.85, 95,3,2,'big lifter'], ['M10','m',1.90,110,4,3,'tall heavy strong'],
  ['M11','m',1.78,115,1,4,'obese'], ['M12','m',1.70,100,0,3,'heavy untrained'],
  ['M13','m',1.80,130,1,4,'very heavy'], ['M14','m',1.75,150,1,4,'extremely heavy'],
  ['M15','m',1.95, 90,2,1,'tall lean'], ['M16','m',2.00,100,3,1,'basketball type'],
  ['M17','m',2.00,130,4,3,'very tall strongman'], ['M18','m',1.55, 60,1,2,'short average'],
  ['M19','m',1.50, 50,0,1,'very short slim'], ['M20','m',1.68, 70,2,2,'average'],
  ['M21','m',1.72, 85,3,2,'muscular average height'], ['M22','m',1.76, 72,2,1,'lean trainee'],
  ['M23','m',1.83, 88,2,2,'average tall'], ['M24','m',1.88, 75,1,1,'tall lean'],
  ['M25','m',1.65, 80,0,3,'short heavy'], ['M26','m',1.80, 98,2,3,'heavy'],
  ['M27','m',1.73, 58,0,0,'thin'], ['M28','m',1.92,125,3,3,'tall heavy strong'],
  ['W01','f',1.50, 45,0,0,'short thin'], ['W02','f',1.52, 62,1,2,'short average'],
  ['W03','f',1.58, 50,1,1,'slim'], ['W04','f',1.60, 58,2,1,'lean trainee'],
  ['W05','f',1.62, 60,1,1,'average-lean'], ['W06','f',1.65, 68,1,2,'average'],
  ['W07','f',1.65, 75,0,3,'heavy'], ['W08','f',1.68, 60,3,1,'athletic'],
  ['W09','f',1.55, 56,3,1,'short muscular'], ['W10','f',1.58, 75,1,3,'heavy'],
  ['W11','f',1.60, 95,0,4,'very heavy'], ['W12','f',1.70,110,0,4,'very heavy tall'],
  ['W13','f',1.63,125,1,4,'extremely heavy'], ['W14','f',1.72, 62,0,1,'tall slim'],
  ['W15','f',1.78, 72,2,1,'tall lean'], ['W16','f',1.80, 85,3,2,'tall strong'],
  ['W17','f',1.85, 90,2,2,'volleyball type'], ['W18','f',1.70, 52,0,0,'thin'],
  ['W19','f',1.64, 72,2,2,'average trainee'], ['W20','f',1.57, 52,1,1,'slim'],
  ['W21','f',1.75, 95,3,3,'strong heavy powerlifter'], ['W22','f',1.67, 80,4,2,'very muscular'],
  ['W23','f',1.60, 65,3,2,'short muscular'], ['W24','f',1.90, 80,1,1,'very tall'],
  ['W25','f',1.50, 70,1,3,'short heavy'], ['W26','f',1.45, 48,0,1,'very short'],
  ['W27','f',1.62, 68,1,2,'average'], ['W28','f',1.66, 58,2,1,'lean trainee'],
];

const clamp = (x, a, b) => Math.min(b, Math.max(a, x));
const med = (a) => { const s = [...a].sort((x, y) => x - y); return s[Math.floor(s.length / 2)]; };
const mean = (a) => a.reduce((s, x) => s + x, 0) / a.length;
const pct = (n, d) => `${n}/${d} (${Math.round((100 * n) / d)} %)`;
// index of the nearest entry; a tie goes to the lower one (as nearestStop in lib/game/rules.dart)
const nearest = (arr, v) => arr.reduce((b, x, i) => (Math.abs(x - v) < Math.abs(arr[b] - v) ? i : b), 0);
const STOPS = [0, 25, 50, 75, 100];

// ---------------------------------------------------------------- the app today (D206)
const H_MIN = 1.50, H_MAX = 2.00, W_MIN = 50, W_MAX = 200;
const fatFor = (kg) => Math.round(((clamp(kg, W_MIN, W_MAX) - W_MIN) * 100) / (W_MAX - W_MIN));
const heightV = (m) => Math.round(((clamp(m, H_MIN, H_MAX) - H_MIN) * 100) / (H_MAX - H_MIN) / 2) * 2; // step 2 = 1 cm

// ---------------------------------------------------------------- fat picture rules: (persona) -> stop 0..4
const BANDS = [19, 22, 26, 31, 38];                 // ANALYSIS.md W-C: thin, lean, average, heavy, very heavy
const MF = [0.97, 1, 1.04, 1.08, 1.12];             // muscle weighs: kg factor per MUSCLE stop (USABILITY.md fix 3)
const MF3 = [1, 1, 1, 1.05, 1.10];
const bmi = (p) => p[3] / (p[2] * p[2]);
const FAT = {
  'a: kg alone (now)': (p) => nearest(STOPS, fatFor(p[3])),
  'b1: BMI': (p) => nearest(BANDS, bmi(p)),
  'b2: BMI / muscle factor': (p) => nearest(BANDS, bmi(p) / MF[p[4]]),
  // only the two strong MUSCLE stops weigh more; the lower three (the default too) leave the BMI alone
  'b3: BMI, strong stops /1.05 /1.10': (p) => nearest(BANDS, bmi(p) / MF3[p[4]]),
  // women one BMI point lower bands (same look at a lower BMI)
  'b4: b3, women bands -1': (p) => nearest(BANDS.map((b) => b - (p[1] === 'f' ? 1 : 0)), bmi(p) / MF3[p[4]]),
};

function fatScore(rule, ps = P) {
  const e = ps.map((p) => FAT[rule](p) - p[5]);
  return { exact: e.filter((x) => x === 0).length, near: e.filter((x) => Math.abs(x) <= 1).length,
    heavier: e.filter((x) => x > 0).length, lighter: e.filter((x) => x < 0).length, n: ps.length, e };
}

// ---------------------------------------------------------------- height picture rules -> stop 0..4
const HM = [1.60, 1.70, 1.75, 1.80, 1.90], HF = [1.48, 1.57, 1.62, 1.67, 1.76]; // ANALYSIS.md option B, rounded
const HEIGHT = {
  'a: linear 1.50-2.00, both sexes (now)': (sex, m) => nearest(STOPS, heightV(m)),
  'b: nearest per-sex anchor': (sex, m) => nearest(sex === 'm' ? HM : HF, m),
};
// population model (ANALYSIS.md): men 1.75 m SD 7.5 cm, women 1.62 m SD 7 cm
const POP = { m: { mu: 175, sd: 7.5 }, f: { mu: 162, sd: 7 } };
const erf = (x) => { const t = 1 / (1 + 0.3275911 * Math.abs(x)); const y = 1 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * Math.exp(-x * x); return x >= 0 ? y : -y; };
const Phi = (z) => 0.5 * (1 + erf(z / Math.SQRT2));
const phi = (z) => Math.exp(-z * z / 2) / Math.sqrt(2 * Math.PI);
function heightShares(rule, sex) {            // share of real people of that sex per picture stop, 1 cm bins
  const sh = [0, 0, 0, 0, 0], { mu, sd } = POP[sex];
  for (let cm = 100; cm <= 230; cm++) sh[HEIGHT[rule](sex, clamp(cm, 150, 200) / 100)] += Phi((cm + 0.5 - mu) / sd) - Phi((cm - 0.5 - mu) / sd);
  return sh.map((x) => (100 * x).toFixed(0).padStart(3) + ' %').join(' ');
}

// ---------------------------------------------------------------- tracks: dp per unit at a value
const TRACK = 230;   // dp, the drawn track on the 360 dp phone
// bell track: half linear, half the population curve (the "half-linear" advice in ANALYSIS.md section 1)
const WPOP = { m: { med: 80, s: 0.22 }, f: { med: 68, s: 0.22 } };   // weight: log-normal (long heavy tail)
const TRACKS = {
  height: {
    'linear 1.50-2.00': (sex, cm) => TRACK / 50,
    'linear 1.40-2.00': (sex, cm) => TRACK / 60,
    'bell (half linear) 1.50-2.00': (sex, cm) => TRACK * (0.5 / 50 + 0.5 * phi((cm - POP[sex].mu) / POP[sex].sd) / POP[sex].sd),
  },
  weight: {
    'linear 50-200': (sex, kg) => TRACK / 150,
    'linear 40-160': (sex, kg) => TRACK / 120,
    'bell (half linear) 50-200': (sex, kg) => TRACK * (0.5 / 150 + 0.5 * phi(Math.log(kg / WPOP[sex].med) / WPOP[sex].s) / (WPOP[sex].s * kg)),
  },
};
// Finger model: with the live number the user stops the thumb on the value, then the finger rolls a
// little when it lifts. LIFT = typical slip in dp (2: a careful user; 4: a normal one). The slip in
// units is LIFT / (dp per unit); each unit off is one tap on - / + (or one more try at dragging).
const taps = (dpPerUnit, lift) => lift / dpPerUnit;   // units off = taps on - / +; under 0.5 = lands on the value
function effort(kind, track, lift, ps = P) {
  const f = TRACKS[kind][track];
  const d = ps.map((p) => f(p[1], kind === 'height' ? p[2] * 100 : p[3]));
  const t = d.map((x) => taps(x, lift));
  return { dp: med(d), dpMin: Math.min(...d), ok: d.filter((x) => x >= 4).length, taps: mean(t), tapsMax: Math.max(...t), zero: t.filter((x) => x < 0.5).length, n: ps.length };
}

// ================================================================= report
console.log(`personas: ${P.length} (${P.filter((p) => p[1] === 'm').length} men, ${P.filter((p) => p[1] === 'f').length} women)\n`);

// 1. exact numbers
console.log('== 1. Can the persona set the exact height and weight? ==');
const ranges = { 'now: 1.50-2.00 m, 50-200 kg': [1.50, 2.00, 50, 200], 'proposed: 1.40-2.00 m, 40-160 kg': [1.40, 2.00, 40, 160] };
for (const [nm, [a, b, c, d]] of Object.entries(ranges)) {
  const hOk = P.filter((p) => p[2] >= a - 1e-9 && p[2] <= b + 1e-9), wOk = P.filter((p) => p[3] >= c && p[3] <= d);
  const both = P.filter((p) => hOk.includes(p) && wOk.includes(p));
  const out = P.filter((p) => !both.includes(p)).map((p) => `${p[0]} ${p[2].toFixed(2)} m ${p[3]} kg`).join(', ') || 'none';
  console.log(`${nm.padEnd(34)} height ${pct(hOk.length, P.length)}  weight ${pct(wOk.length, P.length)}  both ${pct(both.length, P.length)}  outside: ${out}`);
}
console.log('(5-stop labels, sim.mjs: both within 3 cm and 5 kg was 8/56 old, 35/56 option B)\n');

// 2. fat picture
console.log('== 2. Fat picture: does the stop drawn equal how the persona looks? ==');
console.log('rule'.padEnd(36) + 'exact'.padStart(14) + 'within 1'.padStart(14) + ' heavier lighter | men exact | women exact | muscular (>=3) exact');
for (const rule of Object.keys(FAT)) {
  const s = fatScore(rule), m = fatScore(rule, P.filter((p) => p[1] === 'm')), w = fatScore(rule, P.filter((p) => p[1] === 'f')), mu = fatScore(rule, P.filter((p) => p[4] >= 3));
  console.log(rule.padEnd(36) + pct(s.exact, s.n).padStart(14) + pct(s.near, s.n).padStart(14) + String(s.heavier).padStart(8) + String(s.lighter).padStart(8) + ' | ' + pct(m.exact, m.n).padStart(12) + ' | ' + pct(w.exact, w.n).padStart(12) + ' | ' + pct(mu.exact, mu.n));
}
console.log('\nkg thresholds of rule a (kg alone): stop 1 from 69 kg, stop 2 from 107, stop 3 from 144, stop 4 from 182 (every height, both sexes)');
console.log('BMI thresholds of rule b: lean from 20.5, average from 24, heavy from 28.5, very heavy from 34.5 (after dividing by the muscle factor)');
console.log('rule b3 in kg, where each picture starts (MUSCLE on the lower three stops; x1.05 and x1.10 on the two strong stops):');
for (const [sex, hs] of [['m', [1.60, 1.70, 1.75, 1.80, 1.90, 2.00]], ['f', [1.50, 1.57, 1.62, 1.67, 1.76, 1.85]]])
  for (const h of hs) console.log(`  ${sex} ${h.toFixed(2)} m: thin < ${[20.5, 24, 28.5, 34.5].map((t) => Math.ceil(t * h * h)).join(' < ')} kg <= very heavy`);

// 2b. height picture
console.log('\n== 2b. Height picture: share of real people per height model (short .. tall) ==');
for (const rule of Object.keys(HEIGHT)) for (const sex of ['m', 'f']) console.log(rule.padEnd(40), sex === 'm' ? 'men  ' : 'women', heightShares(rule, sex));
{ const diff = P.filter((p) => HEIGHT['a: linear 1.50-2.00, both sexes (now)'](p[1], p[2]) !== HEIGHT['b: nearest per-sex anchor'](p[1], p[2]));
  console.log(`personas whose height model changes with rule b: ${pct(diff.length, P.length)} (women ${diff.filter((p) => p[1] === 'f').length}, men ${diff.filter((p) => p[1] === 'm').length})`); }

// 3. effort
console.log('\n== 3. Finger effort (track 230 dp). dp per unit at the persona\'s own value ==');
for (const kind of ['height', 'weight']) {
  console.log(`-- ${kind.toUpperCase()} (${kind === 'height' ? '1 cm' : '1 kg'} steps) --`);
  console.log('track'.padEnd(32) + 'median dp/unit'.padStart(15) + 'worst'.padStart(8) + '  >=4 dp/unit' + '   taps -/+ (slip 2 dp): mean, max, no tap' + '   (slip 4 dp): mean, max, no tap');
  for (const track of Object.keys(TRACKS[kind])) {
    const a = effort(kind, track, 2), b = effort(kind, track, 4);
    console.log(track.padEnd(32) + a.dp.toFixed(1).padStart(15) + a.dpMin.toFixed(1).padStart(8) + '  ' + pct(a.ok, a.n).padStart(12) + `   ${a.taps.toFixed(1)}, ${a.tapsMax.toFixed(1)}, ${pct(a.zero, a.n)}`.padEnd(42) + `   ${b.taps.toFixed(1)}, ${b.tapsMax.toFixed(1)}, ${pct(b.zero, b.n)}`);
  }
}
console.log('\n-- dp per unit along the track (men) --');
console.log('height cm      ' + [150, 160, 168, 175, 182, 190, 200].map((x) => String(x).padStart(6)).join(''));
for (const track of Object.keys(TRACKS.height)) console.log(track.padEnd(32) + [150, 160, 168, 175, 182, 190, 200].map((x) => TRACKS.height[track]('m', x).toFixed(1).padStart(6)).join(''));
console.log('weight kg      ' + [50, 60, 70, 80, 90, 100, 120, 150, 200].map((x) => String(x).padStart(6)).join(''));
for (const track of Object.keys(TRACKS.weight)) console.log(track.padEnd(32) + [50, 60, 70, 80, 90, 100, 120, 150, 200].map((x) => TRACKS.weight[track]('m', x).toFixed(1).padStart(6)).join(''));

// 3b. defaults: how far the thumb travels from the default to the persona's value (linear track, today's range)
console.log('\n== 3b. Defaults: units from the default to the own value (median, both sliders) ==');
const DEF = { 'now: 1.75 m, 125 kg, both sexes': () => [175, 125], 'mean per sex: 1.75 m 80 kg / 1.62 m 68 kg': (s) => (s === 'm' ? [175, 80] : [162, 68]) };
for (const [nm, f] of Object.entries(DEF)) for (const sx of ['m', 'f']) {
  const ps = P.filter((p) => p[1] === sx);
  const dh = ps.map((p) => Math.abs(p[2] * 100 - f(sx)[0])), dw = ps.map((p) => Math.abs(p[3] - f(sx)[1]));
  const pic = ps.filter((p) => FAT['b3: BMI, strong stops /1.05 /1.10']([p[0], sx, f(sx)[0] / 100, f(sx)[1], 2, 0]) === 2).length === ps.length;
  console.log(nm.padEnd(44), sx === 'm' ? 'men  ' : 'women', `height ${med(dh).toFixed(0)} cm, weight ${med(dw).toFixed(0)} kg; default picture is the average body under rule b3: ${pic ? 'yes' : 'NO'}; under rule a: ${nearest(STOPS, fatFor(f(sx)[1])) === 2 ? 'yes' : 'NO (stop ' + (nearest(STOPS, fatFor(f(sx)[1])) + 1) + ')'}`);
}

if (process.argv.includes('--rows')) {
  console.log('\nid  sex  h/kg  BMI  mus | looks | a: kg alone | b1: BMI | b3: BMI/strong | height model now -> per sex');
  for (const p of P) console.log(`${p[0]} ${p[1]} ${p[2].toFixed(2)}/${String(p[3]).padStart(3)} ${bmi(p).toFixed(1).padStart(5)}  m${p[4]} |   ${p[5]}   |      ${FAT['a: kg alone (now)'](p)}      |    ${FAT['b1: BMI'](p)}    |       ${FAT['b3: BMI, strong stops /1.05 /1.10'](p)}        | ${HEIGHT['a: linear 1.50-2.00, both sexes (now)'](p[1], p[2])} -> ${HEIGHT['b: nearest per-sex anchor'](p[1], p[2])}   ${p[6]}`);
}
