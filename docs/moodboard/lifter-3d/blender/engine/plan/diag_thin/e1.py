# exp 1: the engine as it is, only family values patched: the allowance window / amount. Which side of the ridge does the path take (swivel at u ~0.45), and the numbers on 5 bodies
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thinlib import *
passes = []; orig = rep._path_on
def wrap(sk, goal_fn, grid, P, kstep):
    o = orig(sk, goal_fn, grid, P, kstep); passes.append((list(grid), o[0])); return o
rep._path_on = wrap
CASES = {'now': {}, 'w0-1_12': {'twist_allow': {'deg': 12.0, 'u_from': 0.0, 'u_to': 1.0}}, 'w0-1_14': {'twist_allow': {'deg': 14.0, 'u_from': 0.0, 'u_to': 1.0}}, 'w0-1_16': {'twist_allow': {'deg': 16.0, 'u_from': 0.0, 'u_to': 1.0}}, 'w.28-.66_12': {'twist_allow': {'deg': 12.0, 'u_from': 0.28, 'u_to': 0.66}}, 'w.28-.66_14': {'twist_allow': {'deg': 14.0, 'u_from': 0.28, 'u_to': 0.66}}}
for name in (ARGS or list(CASES)):
    print('==', name, CASES[name], flush=True)
    for b in BODIES:
        passes.clear(); sk, fr, out = run_engine(b, CASES[name]); o = measure(sk, fr, b, CASES[name].get('twist_allow', {}).get('deg', 12.0)); grid, res = passes[-1]
        ph = [math.degrees(r['phi']) for r in res]; i45 = min(range(len(grid)), key=lambda i: abs(grid[i] - 0.45))
        print(line(b, o), '| phi max %.0f min %.0f at .45: %.0f' % (max(ph), min(ph), ph[i45]), flush=True)
