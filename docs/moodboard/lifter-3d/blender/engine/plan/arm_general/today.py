# plan/arm_general/today.py: today's hand-made arm tracks (snapshot engine, arm solve only + branch normalise), 10 lift keys x 5 bodies -> today.json (frames) for the comparison
from common import *
import time
out = {}
for lid, v in JOBS:
    for b in BODIES:
        sk = skel(b); t = time.time()
        try: tr = solve._solve_lift(sk, os.path.join(ENG, 'lifts', lid + '.json'), v); solve.normalise_branch(sk, tr)
        except Exception as e: print(key(lid, v), b, 'CRASH', e); continue
        out[key(lid, v) + '|' + b] = {'frames': [{'u': f['u'], 'q': f['q'], 'neck': f['neck'], 'wrist': list(f.get('wrist', (0.0, 0.0)))} for f in tr['frames']], 'report': tr['report']}
        print(key(lid, v), b, round(time.time() - t, 1), flush=True)
json.dump(out, open(os.path.join(HERE, 'today.json'), 'w'), default=float)
