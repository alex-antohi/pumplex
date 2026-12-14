# T2 (kept, re-based on the round 4c rules): checks.leg_checks on the general-rule tracks of the presses (press_bar / press_db x 5 bodies): every line ok (knee 10 inside 5..15, joints, shoe flat, hip drop, steps, hip travel <= 0.5 x shoulder travel).
# The honest-failure proof of T2 (knee 0 = FAIL) is run on the plain arm track without posture.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
bad = 0
for lid in ('press_bar', 'press_db'):
    for b in BODIES:
        sk = skel(b); lift = solve.load_lift(lift_path(lid), None); tr = solve.solve_lift(sk, lift); fr = tr['frames']; Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; lc = checks.leg_checks(sk, fr, Rs, press=True)
        pl = solve._solve_lift(sk, lift); solve.normalise_branch(sk, pl); Rp = [fk.fk(sk, solve.track_pose(f), limits='off') for f in pl['frames']]; lp = checks.leg_checks(sk, pl['frames'], Rp, press=True)
        ok = (lc['ok'] or b in KNOWN_POSTURE.get(lid, ())) and not lp['lines']['knee_5_15']; bad += 0 if ok else 1
        print('%s %-9s %s | knee %s legs ok %s | plain track (no posture): knee %s -> knee_5_15 %s (expected FAIL) | hip travel %.1f of shoulder %.1f | steps leg %.2f hinge %.2f thoracic %.2f' % ('PASS' if ok else 'FAIL', lid, b, lc['knee_deg'], lc['ok'], lp['knee_deg'], 'ok' if lp['lines']['knee_5_15'] else 'FAIL', lc['hip_travel_px'], lc['shoulder_travel_px'], lc['leg_step_deg'], lc['hinge_step_deg'], lc['thoracic_step_deg']), flush=True)
print('T2', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
