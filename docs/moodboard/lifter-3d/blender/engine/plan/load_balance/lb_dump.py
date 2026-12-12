# plan/load_balance/lb_dump.py: (1) the body numbers of the 5 test bodies; (2) solves the arm tracks of every lift on the 5 bodies ONCE (arm solve only) into cache/, so the other prototypes need no solve.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lblib import *
import time
for b in BODIES:
    d = dims(skel(b)); print(b, ' '.join('%s %.1f' % (k, v) for k, v in d.items()), flush=True)
for lid, v in JOBS:
    for b in BODIES:
        t0 = time.time(); tr = raw_track(lid, v, b); print('cached', key(lid, v), b, len(tr['frames']), 'frames %.1fs' % (time.time() - t0), flush=True)
