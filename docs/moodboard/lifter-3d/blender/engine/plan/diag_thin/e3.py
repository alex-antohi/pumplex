# exp 3: the shoulder limit read right for the second answer (flexion > 90): there `abd` < 0 tilts the raised arm OUT and > 0 ACROSS, so its range is [-OUT, 45], not [-45, 180]. No allowance. Engine untouched: rep.limit_cost / rep.pick_branch are replaced here.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thinlib import *
OUT = [90.0]; over = rep.over; rng = rep.rng
def sh_excess(br, rot_lim):
    ab = (-OUT[0], 45.0) if br[0] > 90.0 else rng('shoulder', 'abduction_adduction')
    return over(br[0], *rng('shoulder', 'flexion_extension')) + over(br[1], *ab) + over(br[2], *rot_lim)
def limit_cost(r, wrist_lim, rot_lim=(-90.0, 90.0), twist_rng=None, margin=0.0, allow=0.0):
    m = margin; rot_lim = (rot_lim[0] + m - allow, rot_lim[1] - m + allow); wrist_lim = (wrist_lim[0] - m, wrist_lim[1] - m); q = r['q']; best = None
    for br in (tuple(q[:3]), r['alt']):
        c = sh_excess(br, rot_lim)
        if best is None or c < best[0]: best = (c, br)
    c = best[0] + over(q[3], 0.0, 150.0) + over(q[4], *((lambda t: (t[0] + m - allow, t[1] - m + allow))(twist_rng or rng('forearm_twist', 'pronation_supination')))) + over(r['wrist'][0], -wrist_lim[0], wrist_lim[0]) + over(r['wrist'][1], -wrist_lim[1], wrist_lim[1])
    return c, best[1]
def pick_branch(r, rot_lim, prev_q):
    cands = [(sh_excess(b, rot_lim), b) for b in (tuple(r['q'][:3]), tuple(r['alt']))]; cmin = min(c for c, _ in cands); ok = [b for c, b in cands if c <= cmin + 0.05]
    if prev_q is not None and len(ok) > 1: return min(ok, key=lambda b: sum(abs(x - y) for x, y in zip(b, prev_q[:3])))
    return min(cands, key=lambda cb: cb[0])[1]
def new_excess(fr):
    """honest excess with the new reading: shoulder (better of both answers) + elbow + forearm twist (joint range) + wrist (12 / 30)"""
    w = 0.0; wsh = 0.0
    for f in fr:
        p = solve.track_pose(f); sets = checks.shoulder_both_sets(p); e = min(sh_excess(s, (-90.0, 90.0)) for s in sets); wsh = max(wsh, e)
        e += over(f['q']['twist'], *rng('forearm_twist', 'pronation_supination')) + over(f['wrist'][0], -12, 12) + over(f['wrist'][1], -30, 30); w = max(w, e)
    return w, wsh
passes = []; orig = rep._path_on
def wrap(sk, goal_fn, grid, P, kstep):
    o = orig(sk, goal_fn, grid, P, kstep); passes.append((list(grid), o[0])); return o
if __name__ == '__main__':
    rep._path_on = wrap; rep.limit_cost = limit_cost; rep.pick_branch = pick_branch
    NOA = {'twist_allow': None}
    CASES = {'out90': (90.0, NOA), 'out75': (75.0, NOA), 'out60': (60.0, NOA), 'out180': (180.0, NOA), 'out90_s3': (90.0, dict(NOA, cost=None))}
    US = [0, .1, .2, .3, .35, .4, .45, .5, .55, .6, .7, .8, .9, 1.0]
    for name in (ARGS or ['out90', 'out75', 'out60', 'out180']):
        OUT[0], patch = CASES[name]; patch = {k: v for k, v in patch.items() if not (k == 'cost' and v is None)}; print('==', name, flush=True)
        for b in BODIES:
            passes.clear(); sk, fr, out = run_engine(b, patch); o = measure(sk, fr, b, 99.0); grid, res = passes[-1]; ph = [math.degrees(r['phi']) for r in res]; w, wsh = new_excess(fr)
            print(line(b, o), '| new excess %.1f (shoulder %.1f) old-rule rot/twist used %.1f | phi' % (w, wsh, max(max(0.0, abs(f['q']['rot']) - 90.0, -80.0 - f['q']['twist']) for f in fr)), ' '.join('%.0f' % ph[min(range(len(grid)), key=lambda i: abs(grid[i] - u))] for u in US), flush=True)
