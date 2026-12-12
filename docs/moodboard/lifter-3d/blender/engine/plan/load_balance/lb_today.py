# plan/load_balance/lb_today.py: the state TODAY (press_lean 8 + step 11 balance) for every lift x 5 bodies, from the cached arm tracks:
# whole-body lean range, the load (middle of the two fists, world) against mid-foot, the centre of mass (body + load) against mid-foot, with today's load shares and with realistic ones.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lblib import *
REAL = json.load(open(os.path.join(HERE, 'shares.json')))
out = {}
print('lift body | lean today | load y - midfoot: min..max (rest, top) | COM y - midfoot today share: min..max | COM, realistic share, NO lean: min..max | zone - midfoot')
for lid, v in JOBS:
    for b in BODIES:
        sk = skel(b); d = dims(sk); tr = raw_track(lid, v, b); tr['route_info'] = {k: (np.array(x) if isinstance(x, list) else x) for k, x in tr['route_info'].items()}
        lift = solve.load_lift(os.path.join(solve.LIFTS_DIR, lid + '.json'), v); raw = copy.deepcopy(tr['frames'])
        solve.apply_press_lean(sk, tr, lift.get('press_lean')); solve.apply_balance(sk, tr, tr['itype']); fr = tr['frames']; top = max(range(len(fr)), key=lambda i: fr[i]['u'])
        Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; th = [f['lean']['theta'] for f in fr]; ly = [float((R['fist']['L'][1] + R['fist']['R'][1]) / 2) - d['mid'] for R in Rs]
        cy = [float(solve.total_com(R, tr['itype'])[1]) - d['mid'] for R in Rs]; k = REAL[key(lid, v)]['total']
        R0 = [fk.fk(sk, body_pose(f, sk=sk), limits='off') for f in raw]; cr = [float(sys_com(R, k)[1]) - d['mid'] for R in R0]; lo, hi = solve.balance_zone(sk, solve.FAMILY_RULES['_balance'])
        out[key(lid, v) + '_' + b] = {'lean': [min(th), max(th)], 'load_off': [min(ly), max(ly)], 'load_rest_top': [ly[0], ly[top]], 'com_off_today': [min(cy), max(cy)], 'com_off_real_nolean': [min(cr), max(cr)], 'share_real': k}
        print('%-12s %s | %+.1f..%+.1f | %+.1f..%+.1f (%+.1f, %+.1f) | %+.1f..%+.1f | k %.2f: %+.1f..%+.1f | %+.1f..%+.1f' % (key(lid, v), b, min(th), max(th), min(ly), max(ly), ly[0], ly[top], min(cy), max(cy), k, min(cr), max(cr), lo - d['mid'], hi - d['mid']), flush=True)
json.dump(out, open(os.path.join(HERE, 'lb_today.json'), 'w'), default=float)
