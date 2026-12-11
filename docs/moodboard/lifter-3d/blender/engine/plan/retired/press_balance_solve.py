# engine/press_balance_solve.py (L4): the press balance variants for the owner, barbell press, M04: HALF, CLOSE, STRICT + SPINE, STRICT + PLANK, STRICT + BANANA -> tracks_look/bal_<variant>_M04.json. TODAY reuses frames_look/bar_more_M04.
# Prints the numbers of each variant next to DIAGNOSIS "Load balance (round 4)" section 5 (within 0.3 = ok). Run: tests/runb.sh press_balance_solve.py
import os, sys, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, 'tests'))
import numpy as np
import fk, solve, checks
BASE = {'kind': 'load_line', 'over_foot': 0.5, 'line_offset': 0.0, 'ankle_limit': 7.0, 'smooth_passes': 2}
# variant: (balance block, expected: bar off lo, hi; ankles lo, hi; spine; hips lo, hi (from mid-foot); head travel)
V = {'half': (dict(BASE, strict=0.4, spine_share=1.0, spine_max_deg=10.0), (-7.1, 7.1, -0.5, 2.0, 7.3, 4.1, 5.9, 17)),
     'close': (dict(BASE, strict=0.65, spine_share=1.0, spine_max_deg=10.0), (-4.4, 4.5, -1.7, 3.3, 9.1, 3.3, 6.6, 24)),
     'spine': (dict(BASE, strict=1.0, spine_share=1.0, spine_max_deg=10.0), (-1.4, 1.7, -3.9, 5.1, 9.8, 2.1, 8.1, 32)),
     'plank': (dict(BASE, strict=1.0, spine_share=0.0, spine_max_deg=0.0, ankle_limit=9.0), (-1.6, 1.7, -7.3, 5.1, 0.0, 2.1, 10.3, 30)),
     'banana': (dict(BASE, strict=1.0, spine_share=1.0, spine_max_deg=16.0), (-1.3, 1.7, -2.4, 5.1, 14.3, 2.1, 7.1, 34))}
os.makedirs(os.path.join(HERE, 'tracks_look'), exist_ok=True); sk = fk.load_skeleton('M04'); mid = checks.foot_y(sk, 0.5); bad = 0
for name, (B, E) in V.items():
    lift = solve.load_lift(os.path.join(solve.LIFTS_DIR, 'press_bar.json'), None); lift['balance'] = B; tr = solve.solve_lift(sk, lift); fr = tr['frames']; Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]
    off = [checks.load_y(R) - mid for R in Rs]; th = [f['lean']['theta'] for f in fr]; sp = [-(f['spine']['j_belt'] + f['spine']['j_chest']) for f in fr]; hip = [float(R['joints']['pelvis'][1]) - mid for R in Rs]; ht = [float(R['joints']['head_top'][1]) for R in Rs]
    got = (min(off), max(off), min(th), max(th), max(sp), min(hip), max(hip), max(ht) - min(ht)); ok = all(abs(a - c) <= (1.0 if i == 7 else 0.3) for i, (a, c) in enumerate(zip(got, E))) and not any(r['what'].startswith('balance: ankle') for r in tr['report']); bad += 0 if ok else 1
    json.dump({'lift': 'press_bar', 'variant': 'bal_' + name, 'body': 'M04', 'implement': 'bar', 'frames': fr, 'report': tr['report'], 'mid_y': mid, 'load_y': [checks.load_y(R) for R in Rs]}, open(os.path.join(HERE, 'tracks_look', 'bal_%s_M04.json' % name), 'w'), default=float)
    print('%s SOLVED %-7s bar off %+.1f..%+.1f (%+.1f..%+.1f) ankles %+.1f..%+.1f (%+.1f..%+.1f) spine %.1f (%.1f) hips %+.1f..%+.1f (%+.1f..%+.1f) head travel %.0f (%d)' % ('PASS' if ok else 'FAIL', name, got[0], got[1], E[0], E[1], got[2], got[3], E[2], E[3], got[4], E[4], got[5], got[6], E[5], E[6], got[7], E[7]), flush=True)
print('L4 NUMBERS', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
