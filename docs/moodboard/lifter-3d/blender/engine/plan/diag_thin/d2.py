# diag 2: the cost landscape (u x swivel) round the switch: wish cost, limit excess per shoulder chart (no allowance), physical closeness to the Euler pole
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thinlib import *
for b in (ARGS or ['M00']):
    sk, goal_fn, P = setup(b); cf = rep.press_cost(P['cost']); phis = np.radians(np.arange(-60, 31, 5.0)); wl = tuple(P['wrist_lim']); tw = tuple(P['twist_range'])
    print('=====', b, 'rows u, cols phi', [int(round(math.degrees(p))) for p in phis])
    for name in ('wish', 'lim0', 'limA', 'limB', 'rest', 'flexA', 'rotA', 'side'):
        print('--', name)
        for u in np.arange(0.15, 0.651, 0.025):
            g = goal_fn(float(u)); B = ik.arm_ik_batch(sk, g['F'], g['a'], phis, g['elev'], g['prot'], hang=0.15, e_min=P['e_min']); row = []
            for j in range(len(phis)):
                r = ik.batch_entry(B, j); A = tuple(r['q'][:3]); Bb = r['alt']
                ex = lambda br: rep.over(br[0], *rep.rng('shoulder', 'flexion_extension')) + rep.over(br[1], *rep.rng('shoulder', 'abduction_adduction')) + rep.over(br[2], -90, 90)
                other = rep.over(r['q'][4], *tw) + rep.over(r['wrist'][0], -wl[0], wl[0]) + rep.over(r['wrist'][1], -wl[1], wl[1])
                f = ik.unit(r['W'] - r['E'])
                v = {'wish': cf(g, r), 'lim0': rep.limit_cost(r, wl, (-90, 90), tw, 0.0, 0.0)[0], 'limA': ex(A), 'limB': ex(Bb), 'rest': other, 'flexA': A[0], 'rotA': A[2], 'side': math.degrees(math.atan2(abs(f[1]), max(1e-6, f[2])))}[name]; row.append(v)
            print('%.3f ' % u + ' '.join('%5.1f' % min(999, x) if name in ('wish', 'lim0', 'limA', 'limB', 'rest', 'side') else '%5.0f' % x for x in row))
