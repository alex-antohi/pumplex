import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tests'))
from common import *
import solve, checks, itertools
PS = solve.FAMILY_RULES['press_load']['by_implement']['bar']['path_solver']
def run(over, label):
    PS.update(over); PS['cost']['wrist_w'] = 0.5; out = []
    for b in BODIES:
        sk = skel(b); tr = solve.solve_lift(sk, lift_path('press_bar'), None); fr = tr['frames']; m = step_metrics(sk, fr, solve.track_pose); poses = [solve.track_pose(f) for f in fr]
        per, worst, items = checks.limit_excess(poses, wrist_lim=((-PS['wrist_lim'][0], PS['wrist_lim'][0]), (-PS['wrist_lim'][1], PS['wrist_lim'][1]))); out.append('%s t%.0f x%.1f' % (b, m['turn_max'], worst))
    print(label, over, ' | '.join(out), flush=True)
base = dict(PS)
for ov in [dict(w_turn=wt, jump_deg=jd) for wt in (0.5, 1.5) for jd in (28.0, 32.0, 34.0)]:
    PS.clear(); PS.update(base); run(ov, 'try')
