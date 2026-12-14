# step 0: restored solver (solve.py = solve_before_clearance.py.bak + "not wished" elbow parts). All 10 lift keys x 5 bodies: no exception, fist error <= 0.05 or a reach note, < 15 s.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve
out = {}; fails = 0; print('FPR', solve.FPR)
for lid, v in JOBS:
    for b in BODIES:
        sk = skel(b); k = key(lid, v) + '_' + b
        try:
            t0 = time.time(); tr = solve.solve_lift(sk, lift_path(lid), v); dt = time.time() - t0
        except Exception as e:
            print('FAIL %-22s EXCEPTION %r' % (k, e)); fails += 1; continue
        err = max(f['fist_err'] for f in tr['frames']); noted = len(tr['report']) > 0; m = step_metrics(sk, tr['frames'], solve.track_pose)
        ok = (err <= 0.05 or noted) and dt < 15.0; fails += 0 if ok else 1
        print('%s %-22s %5.1fs err %.3f notes %d | %s' % ('PASS' if ok else 'FAIL', k, dt, err, len(tr['report']), m), flush=True)
        out[k] = {'seconds': round(dt, 1), 'fist_err': round(err, 3), 'notes': tr['report'], 'metrics': m, 'frames': tr['frames']}
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'step0.json'), 'w'), default=float)
print('STEP0', 'PASS' if fails == 0 else 'FAIL (%d)' % fails)
