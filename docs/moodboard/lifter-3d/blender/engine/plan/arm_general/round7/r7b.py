# plan/arm_general/round7/r7b.py: bent over, second try. Shins upright (ankle 0: leg lean t = -knee / 2), the hips go back by the knee bend. How far can the trunk hinge before body + load leaves the standing comfort zone (its toe-side edge)? Arm hangs straight down in the world.
import sys, os, copy
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *
import ag, wt
AG = json.load(open(os.path.join(HERE, 'ag.json'))); OUT = {}
for b in BODIES:
    sk = skel(b); f0 = copy.deepcopy(AG['curl_bar|' + b]['frames'][0]); lo, hi = solve.balance_zone(sk, solve.FAMILY_RULES['_balance']); mid = checks.foot_y(sk); line = []
    for share in (0.0, wt.default_share(sk, ag.LIFTS['upright_safe']), 2 * wt.default_share(sk, ag.LIFTS['upright_safe'])):
        for k in (20.0, 30.0, 40.0):
            best = None
            for H in np.arange(20.0, 90.5, 1.0):
                if H + k > 119.0: break                                     # hip flexion limit 120
                f = copy.deepcopy(f0); f['q']['flex'] = f0['q']['flex'] + H; f.update(solve.leg_pose(sk, -k / 2, k, float(H))); R = fk.fk(sk, solve.track_pose(f), limits='off'); c = float(solve.total_com(R, None, share)[1])
                if c < lo: break
                best = (float(H), c - mid, float(R['fist']['L'][2] - R['joints']['knee_L'][2]))
            line.append('load %.2f knee %d: hinge %s' % (share, k, ('%d (fist %+.0f px vs the knee)' % (best[0], best[2])) if best else 'none')); OUT['%s|%.2f|%d' % (b, share, k)] = best
    print('bent over %s (zone %.1f..%.1f, mid-foot %.1f): %s' % (b, lo, hi, mid, ' | '.join(line)), flush=True)
json.dump(OUT, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'r7b.json'), 'w'), default=float)
