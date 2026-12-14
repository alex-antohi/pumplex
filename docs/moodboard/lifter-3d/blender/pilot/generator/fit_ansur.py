# generator/fit_ansur.py: STEP 1. ANSUR II -> fits.json (per sex: a, b of every section measure / stature against BMI, lean-class means, n) and the check against ansur_ratios_out.txt.
# run: <blender python> fit_ansur.py
import json, os, re, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ansur as A
out = {}; raw = {}
for s in 'MF':
    R = A.load(s); bmi = A.arr(R, lambda o: o['bmi']); st = A.arr(R, lambda o: o['stature']); F = {}
    for k, fn in A.SEC.items():
        vals = {q: np.array([fn(o)[q] for o in R]) for q in 'hbd'}
        for q in 'hbd':
            a, b = A.fit(bmi, vals[q] / st); lean = vals[q][bmi < 21] / st[bmi < 21]; F[k + '.' + q] = dict(a=a, b=b, lean=float(lean.mean()))
    for k, m in A.EXTRA.items():
        a, b = A.fit(bmi, A.arr(R, lambda o: o[m]) / st); F[k] = dict(a=a, b=b, lean=float((A.arr(R, lambda o: o[m])[bmi < 21] / st[bmi < 21]).mean()))
    raw[s] = {m: A.fit(bmi, A.arr(R, lambda o: o[m]) / st) for m in A.RAW}
    # class table (depth / breadth ratios) used by the ratio check
    cls = {}
    for lo, hi in ((0, 21), (21, 25), (25, 29), (29, 33), (33, 99)):
        sel = (bmi >= lo) & (bmi < hi); g = lambda m: A.arr(R, lambda o: o[m])[sel].mean()
        cls['%d-%d' % (lo, hi)] = dict(n=int(sel.sum()), chest=g('chestdepth') / g('chestbreadth'), waist=g('waistdepth') / g('waistbreadth'), hips=g('buttockdepth') / g('hipbreadth'),
                                      hip_shoulder=g('hipbreadth') / g('bideltoidbreadth'), waist_hip=g('waistbreadth') / g('hipbreadth'))
    out[s] = dict(n=len(R), fits=F, classes=cls)
json.dump(out, open(os.path.join(A.HERE, 'fits.json'), 'w'), indent=1)
# PASS: the 14 raw fits equal ansur_ratios_out.txt to 3 digits
txt = open(os.path.join(A.ANS, 'ansur_ratios_out.txt')).read(); bad = 0; n = 0
for m in re.finditer(r'FIT (\w) (\w+) / stature = ([\-\d.]+) \+ ([\-\d.]+) x BMI', txt):
    s, k, a, b = m.group(1), m.group(2), float(m.group(3)), float(m.group(4)); ra, rb = raw[s][k]; n += 1
    if abs(ra - a) > 5e-6 or abs(rb - b) > 5e-7: bad += 1; print('DIFF', s, k, a, b, ra, rb)
print('fit_ansur: %d fits compared with ansur_ratios_out.txt, %d different (tolerance 5e-6 / 5e-7 = 3 digits of the printed 5 / 6 decimals)' % (n, bad))
print('five in-between sections (no direct ANSUR measure): knee 0.465 x mean(lower thigh, calf girth)/pi; thigh_mid mean of lower thigh and thigh girth; rib10 0.96 / 0.95 x mean of waist and chest; iliac depth mean of buttock and waist depth; shoulder depth 0.78 x chest depth')
sys.exit(1 if bad or n < 28 else 0)
