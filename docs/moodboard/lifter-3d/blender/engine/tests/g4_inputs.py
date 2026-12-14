# G4: solve.standing_inputs on every track (10 lift keys x 5 bodies): press_bar M04 s = 1 on every frame, e 16.9 at u 0 and 0 from u 0.85, g 0.67; curls, raises, row, shrug s = 0 on all 5 bodies; g = 0.62 (press_db) / 0.58 (curl_bar, upright) / 0.55 (curl_db, hammer) / 0.39 (raises) / 0.80 (shrug).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve
G = {'press_bar': 0.67, 'press_db': 0.62, 'curl_bar': 0.58, 'curl_db': 0.55, 'hammer': 0.55, 'raise': 0.39, 'front_raise': 0.39, 'upright': 0.58, 'shrug': 0.80}; bad = 0; out = {}
for lid, v in JOBS:
    for b in BODIES:
        sk = skel(b); lift = solve.load_lift(lift_path(lid), v); share = solve.lift_share(lift, sk); tr = solve._solve_lift(sk, lift); solve.normalise_branch(sk, tr); fr = tr['frames']; L = solve.landmarks(sk)
        I = [solve.standing_inputs(sk, f, share, fr[0], None, L) for f in fr]; s = [i['s'] for i in I]; e = [i['e'] for i in I]; g = I[0]['g']
        if lid.startswith('press'): ok = min(s) > (0.999 if (lid, b) == ('press_bar', 'M04') else 0.75) and abs(g - G[lid]) <= 0.01 and e[0] > 5 and all(x < 0.01 for x, f in zip(e, fr) if f['u'] >= 0.85) and (abs(e[0] - 16.9) <= 0.3 if (lid, b) == ('press_bar', 'M04') else True)
        else: ok = max(s) < 0.001 and abs(g - G[lid]) <= 0.01 and max(e) < 1e-6
        bad += 0 if ok else 1; out[key(lid, v) + '_' + b] = {'s': [min(s), max(s)], 'e': [min(e), max(e)], 'g': g}
        print('%s %-12s %s | s %.2f..%.2f | e %.1f (u 0) .. %.1f (max) | g %.2f (%.2f)' % ('PASS' if ok else 'FAIL', key(lid, v), b, min(s), max(s), e[0], max(e), g, G[lid]), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'g4.json'), 'w')); print('G4', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
