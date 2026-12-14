# Lockout stack S1: standing_inputs returns `lock` = s x smooth((load z - head top z) / margin) (K1). Nothing reads it.
# PASS: lock = 0 on every frame of the 7 non-press lifts (5 bodies); lock = 1.00 at the lockout frame (max u) of both presses on 5 bodies. (The tracks are untouched: nothing reads lock.)
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve
bad = 0
for lid, v in JOBS:
    for b in BODIES:
        sk = skel(b); lift = solve.load_lift(lift_path(lid), v); tr = solve._solve_lift(sk, lift); fr = tr['frames']; w = solve.lift_weight(sk, lift); L = solve.landmarks(sk); S = solve.FAMILY_RULES['_standing']
        lk = [solve.standing_inputs(sk, f, w, fr[0], S, L)['lock'] for f in fr]; top = max(range(len(fr)), key=lambda i: fr[i]['u'])
        ok = (abs(lk[top] - 1.0) < 0.005) if lid.startswith('press') else max(lk) == 0.0; bad += 0 if ok else 1
        print('%s %-12s %s | lock max %.3f at the top %.3f frames > 0.05: %d' % ('PASS' if ok else 'FAIL', lid, b, max(lk), lk[top], sum(1 for x in lk if x > 0.05)), flush=True)
print('S1', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
