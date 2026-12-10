import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tests'))
from common import *
import solve, checks
for w in (1.1, 1.25, 1.4, 1.55):
    out = []
    for b in ('F00', 'M00', 'M04'):
        lift = solve.load_lift(lift_path('press_bar')); lift['implement']['width'] = w; sk = skel(b); tr = solve.solve_lift(sk, lift); fr = tr['frames']; m = step_metrics(sk, fr, solve.track_pose)
        per, worst, items = checks.limit_excess([solve.track_pose(f) for f in fr], wrist_lim=((-12, 12), (-30, 30))); out.append('%s t%.0f f%.1f j%.2f x%.1f' % (b, m['turn_max'], m['fist_step'], m['jump'], worst))
    print('width', w, ' | '.join(out), flush=True)
