# bodygen/fit_ansur.py: ANSUR II -> fits.json, the two-term fits of spec 4.1. Exit 1 if a T1 check fails.
# run: uv run --with numpy python fit_ansur.py
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ansur as A

# breadths, depths and girths: clamped, muscle and fat never shrink them
SIZES = ['anklecircumference', 'bicepscircumferenceflexed', 'biacromialbreadth', 'bicristalbreadth', 'bideltoidbreadth', 'bimalleolarbreadth', 'buttockcircumference', 'buttockdepth', 'calfcircumference',
         'chestbreadth', 'chestcircumference', 'chestdepth', 'footbreadthhorizontal', 'forearmcircumferenceflexed', 'handbreadth', 'headbreadth', 'hipbreadth', 'lowerthighcircumference',
         'neckcircumference', 'neckcircumferencebase', 'thighcircumference', 'waistbreadth', 'waistcircumference', 'waistdepth', 'wristcircumference']
# heights and lengths: the model uses the sex mean ratio (spec 4.1 step 5)
LENGTHS = ['acromialheight', 'acromionradialelength', 'axillaheight', 'buttockheight', 'cervicaleheight', 'chestheight', 'crotchheight', 'footlength', 'handlength', 'headlength',
           'iliocristaleheight', 'kneeheightmidpatella', 'lateralmalleolusheight', 'mentonsellionlength', 'radialestylionlength', 'tenthribheight', 'tibialheight', 'tragiontopofhead',
           'trochanterionheight', 'waistheightomphalion']

def lsq(y, *terms):
    X = np.column_stack((np.ones_like(y),) + terms)
    return np.linalg.lstsq(X, y, rcond=None)[0], X

def fit(y, fmi, ffmi, clamp):
    (a, b, c), X = lsq(y, fmi, ffmi); clamped = None
    if clamp and c < 0: (a, b), X = lsq(y, fmi); c = 0.0; clamped = 'c'
    elif clamp and b < 0: (a, c), X = lsq(y, ffmi); b = 0.0; clamped = 'b'
    coef = [a] + ([b] if clamped != 'b' else []) + ([c] if clamped != 'c' else [])
    r2 = 1 - ((y - X @ coef) ** 2).sum() / ((y - y.mean()) ** 2).sum()
    return dict(a=float(a), b=float(b), c=float(c), r2=float(r2), clamped=clamped)

def sex_fits(sex):
    R = A.load(sex)
    col = lambda k: np.array([o[k] for o in R])
    fmi, ffmi, st = col('fmi'), col('ffmi'), col('stature')
    head_h = col('tragiontopofhead') + A.P['head_height_menton_share'] * col('mentonsellionlength')
    const = dict(head_breadth=col('headbreadth'), head_length=col('headlength'), head_height=head_h, head_stack=st - col('cervicaleheight'),
                 foot_length=col('footlength'), foot_breadth=col('footbreadthhorizontal'), ankle_height=col('lateralmalleolusheight'))
    return dict(
        n=len(R),
        mean=dict(fmi=float(fmi.mean()), ffmi=float(ffmi.mean()), stature=float(st.mean())),
        range={k: [float(v) for v in np.percentile(x, (1, 99))] for k, x in (('fmi', fmi), ('ffmi', ffmi))},
        const={k: float(v.mean()) for k, v in const.items()},
        ratios={k: float((col(k) / st).mean()) for k in LENGTHS},
        fits={k: fit(col(k) / st, fmi, ffmi, k in SIZES) for k in sorted(SIZES + LENGTHS)})

def check(ok, text):
    print(('PASS ' if ok else 'FAIL ') + text)
    return ok

def main():
    out = {s: sex_fits(s) for s in 'MF'}
    with open(os.path.join(A.HERE, 'fits.json'), 'w', encoding='utf-8') as fh: json.dump(out, fh, indent=1)
    ok = True
    for s, n, fmi, ffmi in (('M', 4082, 6.23, 21.46), ('F', 1986, 9.45, 16.05)):
        o = out[s]; m = o['mean']
        ok &= check(o['n'] == n and abs(m['fmi'] - fmi) <= 0.02 and abs(m['ffmi'] - ffmi) <= 0.02, '1 %s: n %d, mean FMI %.3f, FFMI %.3f' % (s, o['n'], m['fmi'], m['ffmi']))
    # expected value, 2 units of its last printed digit
    for k, want in (('waistcircumference', dict(a=(0.3891, 2e-4), b=(0.02357, 2e-5), c=(0, 0))), ('bicepscircumferenceflexed', dict(a=(0.0344, 2e-4), b=(0.00173, 2e-5), c=(0.00740, 2e-5)))):
        f = out['M']['fits'][k]
        ok &= check(all(abs(f[q] - v) <= tol for q, (v, tol) in want.items()), '2 M %s: a %.5f, b %.6f, c %.6f, clamped %s' % (k, f['a'], f['b'], f['c'], f['clamped']))
    neg = ['%s %s' % (s, k) for s in 'MF' for k in SIZES if min(out[s]['fits'][k]['b'], out[s]['fits'][k]['c']) < 0]
    ok &= check(not neg, '3 negative b or c among %d breadth, depth, girth fits: %s' % (2 * len(SIZES), neg or 'none'))
    for s in 'MF':
        print('info %s: clamped %s; const %s' % (s, ', '.join('%s(%s)' % (k, f['clamped']) for k, f in out[s]['fits'].items() if f['clamped']) or 'none',
                                              ', '.join('%s %.1f' % kv for kv in out[s]['const'].items())))
    sys.exit(0 if ok else 1)

if __name__ == '__main__': main()
