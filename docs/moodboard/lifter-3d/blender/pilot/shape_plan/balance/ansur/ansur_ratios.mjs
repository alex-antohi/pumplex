// scratch (balance): the real ratios for SHAPE-RULE round 5 from the two public ANSUR II files. Put "ANSUR II FEMALE Public.csv" and "ANSUR II MALE Public.csv" (Army Public Health Center, Anthropometric Database page) in this folder, then: node ansur_ratios.mjs
// Prints, by sex and by BMI class: means (mm) of the breadths, depths and girths the rules use, the depth / breadth ratios, female / male ratios, and a straight-line fit  measure / stature = a + b x BMI  per sex.
import fs from 'node:fs';
const dir = new URL('.', import.meta.url);
const COLS = ['stature', 'weightkg', 'bideltoidbreadth', 'chestbreadth', 'chestdepth', 'waistbreadth', 'waistdepth', 'hipbreadth', 'buttockdepth', 'thighcircumference', 'lowerthighcircumference', 'calfcircumference', 'anklecircumference', 'footlength', 'bicepscircumferenceflexed', 'crotchheight'];
const load = (name) => { const f = fs.readdirSync(dir).find((n) => (n.toLowerCase().includes('_' + name + '_') || n.toLowerCase().includes(' ' + name + ' ')) && n.toLowerCase().endsWith('.csv')); if (!f) throw new Error('missing the ' + name + ' csv in ' + dir.pathname);
  const L = fs.readFileSync(new URL(f, dir), 'latin1').split(/\r?\n/).filter(Boolean); const H = L[0].split(',').map((s) => s.trim().toLowerCase().replace(/"/g, '')); const ix = COLS.map((c) => H.indexOf(c));
  COLS.forEach((c, i) => { if (ix[i] < 0) console.log('WARNING no column', c, 'in', f); });
  return L.slice(1).map((l) => { const p = l.split(','); const o = {}; COLS.forEach((c, i) => { o[c] = ix[i] < 0 ? NaN : +p[ix[i]]; }); o.bmi = (o.weightkg / 10) / (o.stature / 1000) ** 2; return o; }).filter((o) => o.stature > 0); };
const mean = (a, k) => a.reduce((s, o) => s + o[k], 0) / a.length;
const CLASSES = [[0, 21], [21, 25], [25, 29], [29, 33], [33, 99]];
const D = { F: load('female'), M: load('male') };
for (const sex of ['F', 'M']) {
  console.log('\n== ' + sex + ' n ' + D[sex].length);
  for (const [lo, hi] of [[0, 99], ...CLASSES]) { const a = D[sex].filter((o) => o.bmi >= lo && o.bmi < hi); if (a.length < 10) { console.log('BMI ' + lo + '-' + hi + ': n ' + a.length + ' (too few)'); continue; }
    const m = Object.fromEntries(COLS.map((c) => [c, mean(a, c)]));
    console.log('BMI ' + lo + '-' + hi + ' n ' + a.length + ' | ' + COLS.map((c) => c + ' ' + m[c].toFixed(0)).join(' ') + ' | chest d/b ' + (m.chestdepth / m.chestbreadth).toFixed(3) + ' waist d/b ' + (m.waistdepth / m.waistbreadth).toFixed(3) + ' buttock d / hip b ' + (m.buttockdepth / m.hipbreadth).toFixed(3) + ' hip / bideltoid ' + (m.hipbreadth / m.bideltoidbreadth).toFixed(3) + ' waist / hip b ' + (m.waistbreadth / m.hipbreadth).toFixed(3) + ' trunk depth / foot ' + (Math.max(m.chestdepth, m.waistdepth, m.buttockdepth) / m.footlength).toFixed(3)); }
  for (const c of COLS.slice(2)) { const a = D[sex]; const x = a.map((o) => o.bmi), y = a.map((o) => o[c] / o.stature); const mx = x.reduce((s, v) => s + v, 0) / x.length, my = y.reduce((s, v) => s + v, 0) / y.length; let sxy = 0, sxx = 0; x.forEach((v, i) => { sxy += (v - mx) * (y[i] - my); sxx += (v - mx) ** 2; }); const b = sxy / sxx; console.log('FIT ' + sex + ' ' + c + ' / stature = ' + (my - b * mx).toFixed(5) + ' + ' + b.toFixed(6) + ' x BMI'); }
}
const all = (sex, c) => mean(D[sex], c);
console.log('\n== female / male'); for (const c of COLS) console.log(c, (all('F', c) / all('M', c)).toFixed(3));
