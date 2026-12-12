// Usability simulation of the proposed body-slider labels (ANALYSIS.md section 7).
// node docs/moodboard/body-sliders/sim.mjs [--rows]      (no packages)
// A persona knows own height (m) and weight (kg) and wants "a lifter like me".
// Order of use: HEIGHT, then WEIGHT (then MUSCLE), as on the body card.
// truth fat / muscle (0..4) are hand-labelled how the person LOOKS (thin..very heavy; none..huge).

const HM = [1.60, 1.70, 1.75, 1.80, 1.90], HF = [1.48, 1.57, 1.62, 1.67, 1.76];
const BANDS = [19, 22, 26, 31, 38];
const OLD_H = [1.50, 1.625, 1.75, 1.875, 2.00], OLD_W = [50, 87.5, 125, 162.5, 200];
const MID = 2;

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

const nearest = (arr, v) => arr.reduce((b, x, i) => (Math.abs(x - v) < Math.abs(arr[b] - v) ? i : b), 0);
const r = (x) => Math.round(x);

// Logic variants. hLabels(sex) -> 5 heights. wLabels(hMetres, sex, muscleStop) -> 5 kg.
const LOGIC = {
  old: { h: () => OLD_H, w: () => OLD_W.slice(), order: 'HW' },
  new: { h: (s) => (s === 'm' ? HM : HF), w: (h) => BANDS.map((b) => b * h * h), order: 'HW' },
  // fix: muscle adds kg (x 0.97 1.0 1.04 1.08 1.12), user sets HEIGHT, MUSCLE, then WEIGHT
  newMuscle: { h: (s) => (s === 'm' ? HM : HF), w: (h, s, m) => BANDS.map((b) => b * h * h * [0.97, 1, 1.04, 1.08, 1.12][m]), order: 'HMW' },
  // fix: heavier top band (45)
  newBand45: { h: (s) => (s === 'm' ? HM : HF), w: (h) => [19, 22, 26, 31, 45].map((b) => b * h * h), order: 'HW' },
  newBoth: { h: (s) => (s === 'm' ? HM : HF), w: (h, s, m) => [19, 22, 26, 31, 45].map((b) => b * h * h * [0.97, 1, 1.04, 1.08, 1.12][m]), order: 'HMW' },
};

function run(p, name) {
  const [id, sex, h, kg, tm, tf] = p, L = LOGIC[name];
  const hs = nearest(L.h(sex), h), hl = L.h(sex)[hs];
  const wl = L.w(hl, sex, tm).map(r);
  const ws = nearest(wl, kg);
  // WEIGHT first at default height, then HEIGHT (wrong order): how far must WEIGHT move afterwards
  const wl0 = L.w(L.h(sex)[MID], sex, tm).map(r), ws0 = nearest(wl0, kg);
  const reAdjust = Math.abs(ws0 - ws);
  // type-first user: picks the picture that looks like them (truth fat stop), then reads the kg
  const typeKg = wl[tf];
  return {
    id, sex, h, kg, tm, tf, hs, hl, ws, wl: wl[ws],
    dH: Math.abs(hl - h) * 100, dW: Math.abs(wl[ws] - kg),
    moves: Math.abs(hs - MID) + Math.abs(ws - MID) + Math.abs(tm - MID),
    moves2: Math.abs(hs - MID) + Math.abs(ws - MID),
    typeErr: ws - tf, reAdjust, typeKgGap: Math.abs(typeKg - kg), typeKg,
    outH: h < L.h(sex)[0] - 0.005 || h > L.h(sex)[4] + 0.005,
  };
}
const pct = (n, d) => `${n}/${d} (${Math.round((100 * n) / d)} %)`;
const med = (a) => { const s = [...a].sort((x, y) => x - y); return s[Math.floor(s.length / 2)]; };

function summary(name, ps = P) {
  const R = ps.map((p) => run(p, name)), n = R.length;
  const c3 = R.filter((x) => x.dH <= 3.001).length, c5 = R.filter((x) => x.dW <= 5.001).length;
  const both = R.filter((x) => x.dH <= 3.001 && x.dW <= 5.001).length;
  const un = R.filter((x) => x.dH > 5 || x.dW > 10).length;
  const hit = R.filter((x) => x.typeErr === 0).length, near = R.filter((x) => Math.abs(x.typeErr) <= 1).length;
  const heavier = R.filter((x) => x.typeErr > 0).length, lighter = R.filter((x) => x.typeErr < 0).length;
  const re = R.filter((x) => x.reAdjust > 0).length;
  const tg = R.filter((x) => x.typeKgGap <= 5.001).length;
  return { name, n, R, line: {
    'height within 3 cm': pct(c3, n), 'weight within 5 kg': pct(c5, n), 'both': pct(both, n),
    'unmatched (>5 cm or >10 kg)': pct(un, n),
    'picture type exact': pct(hit, n), 'picture type within 1': pct(near, n), 'picture heavier than truth': heavier, 'picture lighter than truth': lighter,
    'median |dH| cm': med(R.map((x) => x.dH)).toFixed(1), 'median |dW| kg': med(R.map((x) => x.dW)).toFixed(1),
    'max |dH| cm': Math.max(...R.map((x) => x.dH)).toFixed(1), 'max |dW| kg': Math.max(...R.map((x) => x.dW)).toFixed(1),
    'median moves H+W': med(R.map((x) => x.moves2)), 'median moves H+W+M': med(R.map((x) => x.moves)),
    'height outside labelled range': R.filter((x) => x.outH).length,
    'WEIGHT-first then HEIGHT needs re-adjust': pct(re, n),
    'type-first: kg label within 5 kg of real': pct(tg, n),
  } };
}

const only = process.argv.includes('--rows');
const names = Object.keys(LOGIC);
const S = names.map((nm) => summary(nm));
console.log(`personas: ${P.length} (${P.filter((p) => p[1] === 'm').length} men, ${P.filter((p) => p[1] === 'f').length} women)\n`);
for (const k of Object.keys(S[0].line)) console.log(k.padEnd(44) + S.map((s) => s.line[k].toString().padStart(16)).join(''));
console.log(''.padEnd(44) + names.map((x) => x.padStart(16)).join(''));
for (const sx of ['m', 'f']) {
  const ps = P.filter((p) => p[1] === sx);
  console.log(`\n-- only ${sx === 'm' ? 'men' : 'women'} (${ps.length}) --`);
  for (const nm of ['old', 'new']) { const s = summary(nm, ps); console.log(nm.padEnd(5), `h<=3cm ${s.line['height within 3 cm']}  w<=5kg ${s.line['weight within 5 kg']}  type exact ${s.line['picture type exact']}  heavier ${s.line['picture heavier than truth']}`); }
}
// muscular subset (truth muscle >= 3)
{ const ps = P.filter((p) => p[4] >= 3); console.log(`\n-- muscular (muscle>=3, ${ps.length}) --`);
  for (const nm of names) { const s = summary(nm, ps); console.log(nm.padEnd(10), `w<=5kg ${s.line['weight within 5 kg']}  type exact ${s.line['picture type exact']}  heavier ${s.line['picture heavier than truth']}  type-first kg ok ${s.line['type-first: kg label within 5 kg of real']}`); } }
// heavy subset (truth fat 4) and very tall/short
{ const ps = P.filter((p) => p[5] === 4); console.log(`\n-- very heavy look (fat 4, ${ps.length}) --`);
  for (const nm of names) { const s = summary(nm, ps); console.log(nm.padEnd(10), `w<=5kg ${s.line['weight within 5 kg']}  max dW ${s.line['max |dW| kg']}`); } }
{ const ps = P.filter((p) => p[2] < 1.55 || p[2] > 1.90 || (p[1] === 'f' && p[2] > 1.76) ); console.log(`\n-- end heights (${ps.length}) --`);
  for (const nm of ['old', 'new']) { const s = summary(nm, ps); console.log(nm.padEnd(10), `h<=3cm ${s.line['height within 3 cm']}  max dH ${s.line['max |dH| cm']}`); } }

// How much the kg label moves per HEIGHT step (new logic), same body type
console.log('\n-- kg shift when HEIGHT moves one stop (new logic, average band 26) --');
for (const sx of ['m', 'f']) { const H = LOGIC.new.h(sx); console.log(sx, H.map((h, i) => (i ? `${H[i - 1].toFixed(2)}>${h.toFixed(2)}: +${r(26 * (h * h - H[i - 1] ** 2))}kg` : '')).filter(Boolean).join('  ')); }
console.log('-- sex flip, stops kept: height / avg kg --');
console.log('stop', [0, 1, 2, 3, 4].map((i) => `${HM[i].toFixed(2)}->${HF[i].toFixed(2)} (${r(26 * HM[i] ** 2)}->${r(26 * HF[i] ** 2)}kg)`).join('  '));

if (only || process.argv.includes('--all')) {
  console.log('\nid  sex  real h/kg  mus fat | NEW: H lab, kg lab, dH, dW, typeErr, reAdj | OLD: H lab, kg lab, dH, dW, typeErr');
  for (const p of P) { const a = run(p, 'new'), b = run(p, 'old');
    console.log(`${p[0]} ${p[1]} ${p[2].toFixed(2)}/${String(p[3]).padStart(3)}  m${p[4]} f${p[5]} | ${a.hl.toFixed(2)} ${String(a.wl).padStart(3)} ${a.dH.toFixed(0).padStart(2)}cm ${a.dW.toFixed(0).padStart(3)}kg ${String(a.typeErr).padStart(2)} ${a.reAdjust} | ${b.hl.toFixed(2)} ${String(r(b.wl)).padStart(3)} ${b.dH.toFixed(0).padStart(2)}cm ${b.dW.toFixed(0).padStart(3)}kg ${String(b.typeErr).padStart(2)}  ${p[6]}`); } }
