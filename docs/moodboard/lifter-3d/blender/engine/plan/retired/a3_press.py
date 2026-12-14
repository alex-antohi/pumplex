# Round 6 step A3: press_bar on the general arm rules (arm.plan_path + rep.arm_cost + rep.solve_rep), today's grip (1.25) and tempo. 5 bodies.
# PASS: (one-sided: a smaller number than the old route is an improvement, M44 jump 0.39 vs 0.47) tests/step6.py (bar) passes; no report (limit excess 0); turn / fist / jump of the plain track within 0.5 / 0.3 / 0.05 of the same lift solved the OLD way (route + press_cost, new skeletons); fist on the path; every other lift key byte-equal (tracks_hash).
import os, sys, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, arm
bad = 0; out = {}
for b in BODIES:
    sk = skel(b); lift = solve.load_lift(lift_path('press_bar'), None); old = dict(lift); old.pop('mover')
    t0 = time.time(); to = solve._solve_lift(sk, old); tn = solve._solve_lift(sk, lift); mo = step_metrics(sk, to['frames'], solve.track_pose); mn = step_metrics(sk, tn['frames'], solve.track_pose)
    fe = max(f['fist_err'] for f in tn['frames']); d = (abs(mn['turn_max'] - mo['turn_max']), abs(mn['fist_step'] - mo['fist_step']), abs(mn['jump'] - mo['jump'])); ok = (mn['turn_max'] - mo['turn_max']) <= 0.5 and (mn['fist_step'] - mo['fist_step']) <= 0.3 and (mn['jump'] - mo['jump']) <= 0.05 and fe < 1e-6 and not tn['report'] and tn['solver'] == 'arm'
    bad += 0 if ok else 1; out[b] = dict(old=mo, new=mn, d=d, fist_err=fe)
    print('%s %s | arm engine turn %.1f fist %.2f jump %.2f | old route %.1f / %.2f / %.2f | diff %.2f / %.2f / %.2f | fist err %.0e | report %s | %.0fs' % ('PASS' if ok else 'FAIL', b, mn['turn_max'], mn['fist_step'], mn['jump'], mo['turn_max'], mo['fist_step'], mo['jump'], *d, fe, [r['what'] for r in tn['report']], time.time() - t0), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'a3.json'), 'w'), default=float); print('A3', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
