# regenerates plan/load_balance/lb_today.json (the L0 reference) from the current state, in the same keys as the old file
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve
from load_balance import measure
out = {}
for lid, v in JOBS:
    lift = solve.load_lift(lift_path(lid), v); itype = lift['implement']['type']
    for b in BODIES:
        sk = skel(b); tr = solve.solve_lift(sk, lift_path(lid), v); r = measure(sk, tr, itype, None, solve.lift_share(lift, sk))
        out[key(lid, v) + '_' + b] = {'lean': r['ankle'], 'load_off': r['load'], 'load_rest_top': r['load_rest_top'], 'com_off_today': r['com']}
json.dump(out, open(os.path.join(ENG, 'plan', 'load_balance', 'lb_today.json'), 'w'), default=float); print('REGEN', len(out))
