# plan/load_balance/lb_press3.py: the owner's variants (press, M04; bar and dumbbells), posture smoothed with 2 passes: the numbers that go into DIAGNOSIS "Load balance (round 4)". Also the 5 bodies for the proposed default (STRICT + SPINE, cap 10).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lblib import *
sys.argv = sys.argv[:sys.argv.index('--') + 1] + ['NONE'] if '--' in sys.argv else sys.argv + ['--', 'NONE']
import lb_press as P
from lb_press2 import smooth_c
VARS = [('HALF + SPINE', dict(g=0.4, line=0.0, spine=1.0, lmax=10.0)), ('CLOSE + SPINE', dict(g=0.65, line=0.0, spine=1.0, lmax=10.0)), ('STRICT + PLANK', dict(g=1.0, line=0.0, spine=0.0, lmax=0.0)), ('STRICT + SPINE 8', dict(g=1.0, line=0.0, spine=1.0, lmax=8.0)),
        ('STRICT + SPINE', dict(g=1.0, line=0.0, spine=1.0, lmax=10.0)), ('STRICT + BANANA', dict(g=1.0, line=0.0, spine=1.0, lmax=16.0))]
print('\n\n#### VARIANTS')
for lid in ('press_bar', 'press_db'):
    k = P.K[lid]['total']
    for b in BODIES:
        sk = skel(b); mid = dims(sk)['mid']; fr = raw_track(lid, None, b)['frames']; n = len(fr); top = max(range(n), key=lambda i: fr[i]['u'])
        for name, V in VARS:
            if b != 'M04' and name not in ('STRICT + SPINE', 'CLOSE + SPINE'): continue
            Pp = [P.posture(sk, f, V, mid) for f in fr]; th = smooth_c([p[0] for p in Pp], 2); L = smooth_c([p[1] for p in Pp], 2); m = P.metrics(sk, fr, [body_pose(f, t, -l / 2, -l / 2, sk=sk) for f, t, l in zip(fr, th, L)], mid, k)
            st = max(abs(th[(i + 1) % n] - th[i]) for i in range(n)); sl = max(abs(L[(i + 1) % n] - L[i]) for i in range(n))
            print('%s %s %-16s | ankles %+.1f..%+.1f (bottom %+.1f, top %+.1f; step %.2f) | spine back %.1f..%.1f (step %.2f) | bar %+.1f..%+.1f | COM %+.1f..%+.1f | hip %+.1f..%+.1f | head %+.1f..%+.1f step %.1f | top line bar/sh/hip %+.1f/%+.1f/%+.1f | turn %.1f fist %.2f jump %.2f gap %.2f' % (
                lid, b, name, min(th), max(th), th[0], th[top], st, min(L), max(L), sl, min(m['bar']), max(m['bar']), min(m['com']), max(m['com']), min(m['hip']), max(m['hip']), min(m['head']), max(m['head']), m['head_step'], *m['line_top'], m['turn'], m['fist'], m['jump'], m['gap']), flush=True)
            if b == 'M04' and lid == 'press_bar' and name == 'STRICT + SPINE':
                for i, f in enumerate(fr): print('      %2d: u %.2f | ankles %+5.2f | spine %4.1f | bar %+4.1f | COM %+4.1f | hip %+4.1f | head %+5.1f | fist z %.1f' % (i, f['u'], th[i], L[i], m['bar'][i], m['com'][i], m['hip'][i], m['head'][i], float(m['Rs'][i]['fist']['L'][2])))
