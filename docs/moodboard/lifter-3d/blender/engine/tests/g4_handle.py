# Round 5 G4: grip_check with the handle SIDE: signed axis (over = thumb axis toward the other hand, under = away, neutral = across the line) and the palm, on every lift whose handle rule is bar_axis, 5 bodies, all frames (the hand turned, HAND_TURN 90).
# PASS: the SIGNED error equals the unsigned one (no frame has the thumb on the wrong side: nothing is hiding behind abs()), the palm is the hand's own palm (0.05 deg), and with the side flipped (theta -> -theta) the check is 90+ deg off on every over / under lift (the honest proof).
# The absolute 2 deg line (g['signed_pass']) is printed too: it fails where the arm solve itself leaves the axis off the bar (upright rows 57 to 78 deg, curl_bar about 12 deg): old arm faults, round 6.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
bad = 0; out = {}
for lid, v in JOBS:
    lift = solve.load_lift(lift_path(lid), v)
    if lift.get('handle') != 'bar_axis': print('skip %-12s handle rule %s' % (key(lid, v), lift.get('handle'))); continue
    for b in BODIES:
        sk = skel(b); tr = solve.solve_lift(sk, lift_path(lid), v); fr = tr['frames']; Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; th = [solve.grip_theta(lift['implement'], f['u']) for f in fr]; top = max(range(len(fr)), key=lambda i: fr[i]['u'])
        g = checks.grip_check(Rs, 'bar_axis', th, None, top); gf = checks.grip_check(Rs, 'bar_axis', [-t for t in th], None, top); sided = max(abs(t) for t in th) > 45
        ok = g['signed_max_deg'] <= g['max_deg'] + 0.5 and g['palm_err_max_deg'] <= 0.05 and (not sided or gf['signed_max_deg'] >= 90.0); bad += 0 if ok else 1; out[key(lid, v) + '_' + b] = {'unsigned': g['max_deg'], 'signed': g['signed_max_deg'], 'palm': g['palm_err_max_deg'], 'flipped_signed': gf['signed_max_deg']}
        print('%s %-12s %s | grip theta %+.0f..%+.0f | axis on the line (unsigned) max %.1f | signed max %.1f (top %.1f) | palm err %.3f | side flipped: signed max %.1f -> %s' % ('PASS' if ok else 'FAIL', key(lid, v), b, min(th), max(th), g['max_deg'], g['signed_max_deg'], g['signed_top_deg'], g['palm_err_max_deg'], gf['signed_max_deg'], 'FAIL (expected)' if not gf['signed_pass'] else ('ok (neutral lift: no side)' if not sided else 'ok = BAD')), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'r5g4.json'), 'w'), default=float); print('R5G4', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
