# exp 2: a swivel cap (the table refuses swivel values above `cap` deg: the elbows may not swing in front) + the allowance over the whole rep. Engine untouched: rep.table is wrapped here.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thinlib import *
passes = []; orig = rep._path_on; orig_table = rep.table; CAP = [None]
def wrap(sk, goal_fn, grid, P, kstep):
    o = orig(sk, goal_fn, grid, P, kstep); passes.append((list(grid), o[0])); return o
def table2(*a, **k):
    tab, C = orig_table(*a, **k)
    if CAP[0] is not None:
        for j in range(C.shape[1]):
            ph = math.degrees(tab[0][j]['phi'])
            if ph > CAP[0][1] + 1e-6 or ph < CAP[0][0] - 1e-6: C[:, j] += 1e5
    return tab, C
rep._path_on = wrap; rep.table = table2
def A(deg, a=0.0, b=1.0): return {'twist_allow': {'deg': deg, 'u_from': a, 'u_to': b}}
CASES = {'now': (None, {}), 'cap-10_now': ((-180, -10), {}), 'cap-10_12': ((-180, -10), A(12.0)), 'cap-10_14': ((-180, -10), A(14.0)), 'cap-10_16': ((-180, -10), A(16.0)), 'cap-15_14': ((-180, -15), A(14.0)), 'cap-10_0': ((-180, -10), A(0.0))}
US = [0, .1, .2, .3, .35, .4, .45, .5, .55, .6, .7, .8, .9, 1.0]
for name in (ARGS or list(CASES)):
    CAP[0], patch = CASES[name]; print('==', name, CAP[0], patch, flush=True)
    for b in BODIES:
        passes.clear(); sk, fr, out = run_engine(b, patch); o = measure(sk, fr, b, 99.0); grid, res = passes[-1]
        ph = [math.degrees(r['phi']) for r in res]; used = max(max(0.0, abs(f['q']['rot']) - 90.0, -80.0 - f['q']['twist']) for f in fr)
        print(line(b, o), '| used %.1f | phi' % used, ' '.join('%.0f' % ph[min(range(len(grid)), key=lambda i: abs(grid[i] - u))] for u in US), flush=True)
