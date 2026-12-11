# Round 5 G2: checks.hand_art_check on 5 bodies x the tracks of press_bar, curl_bar, hammer, raise, front_raise: with the turned hand (HAND_TURN 90) it passes (drawn palm = solver palm, drawn thumb = handle axis, < 0.05 deg, mirror, thumb bump inner-front);
# with the old drawing (HAND_TURN 0) it must FAIL (the honest proof: palm and thumb are 90 deg off).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
bad = 0
for b in BODIES:
    sk = skel(b); res = {}
    for turn in (90.0, 0.0):
        fk.HAND_TURN = turn; Rs = []
        for lid in ('press_bar', 'curl_bar', 'hammer', 'raise', 'front_raise'): Rs += [fk.fk(sk, solve.track_pose(f), limits='off') for f in solve.solve_lift(sk, lift_path(lid), None)['frames']]
        res[turn] = checks.hand_art_check(sk, Rs, b)
    fk.HAND_TURN = 90.0; ok = res[90.0]['ok'] and not res[0.0]['ok']; bad += 0 if ok else 1
    print('%s %s | turned: palm %.3f deg thumb %.3f deg perp %.3f mirror %s bump %s -> %s | old drawing: palm %.1f deg thumb %.1f deg -> %s (expected FAIL)' % ('PASS' if ok else 'FAIL', b, res[90.0]['drawn_palm_err_deg'], res[90.0]['drawn_thumb_err_deg'], res[90.0]['palm_axis_perp_err_deg'], res[90.0]['rest_mirror_err'], res[90.0]['thumb_bump_dx_dy'], 'ok' if res[90.0]['ok'] else 'FAIL', res[0.0]['drawn_palm_err_deg'], res[0.0]['drawn_thumb_err_deg'], 'ok' if res[0.0]['ok'] else 'FAIL'), flush=True)
print('R5G2', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
