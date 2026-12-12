import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tests'))
from common import *
import solve, checks, itertools
PS = solve.FAMILY_RULES['press_load']['by_implement']['bar']['path_solver']; base = dict(PS)
def run(over):
    PS.clear(); PS.update(base); PS.update(over); out = []; t0 = time.time()
    for b in BODIES:
        sk = skel(b); tr = solve.solve_lift(sk, lift_path('press_bar'), None); fr = tr['frames']; m = step_metrics(sk, fr, solve.track_pose); poses = [solve.track_pose(f) for f in fr]
        per, worst, items = checks.limit_excess(poses, wrist_lim=((-12, 12), (-30, 30))); out.append('%s t%.0f f%.1f j%.2f x%.1f' % (b, m['turn_max'], m['fist_step'], m['jump'], worst))
    print('try', over, '%.0fs' % (time.time() - t0), ' | '.join(out), flush=True)
for ov in [dict(nphi=144, hangs=[0.0, 0.1, 0.2], excess_free=2.0)]: run(ov)
