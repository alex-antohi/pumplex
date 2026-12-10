# exp4c: upright row TOP pose, M04: WHICH limit keeps the elbow down? Relax one limit at a time and read the highest elbow (px above the fist) that is still inside all the others.
import sys, os, math
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from planlib import *
from proto_ik import arm_ik, unit
import proto_rep as pr
import exp4_upright as e4
sk = fk.load_skeleton('M04')
CASES = [('joints.json as is (ulnar 30, flexion 55, twist -80..0, shoulder twist +-90)', dict()), ('wrist ulnar 45', dict(dev=45.0)), ('shoulder twist +-120', dict(rot=120.0)), ('forearm twist -80..+40', dict(tw=40.0)), ('ulnar 45 + shoulder twist 120', dict(dev=45.0, rot=120.0)),
         ('fist 15 deg skew on the bar (thumb side low)', dict(slack=-15.0)), ('fist 15 deg skew + shoulder twist 120', dict(slack=-15.0, rot=120.0))]
for variant in ('safe', 'ref'):
    for width in (0.96, 1.15, 1.3):
        print('--- upright_%s, grip %.2f sw' % (variant, width))
        for name, c in CASES:
            best = None; sl = math.radians(c.get('slack', 0.0)); a = np.array([math.cos(sl), 0.0, math.sin(sl)])
            for hang in (0.0, 0.5, 1.0):
                g = e4.goals_for(sk, variant, width, n=3, hang=hang)[-1]
                for ph in np.linspace(-math.pi, math.pi, 120, endpoint=False):
                    r = arm_ik(sk, g['F'], a, ph, g['elev'], 0.0, hang=g['hang'], iters=5); lc, br = pr.limit_cost(r, (55.0, c.get('dev', 30.0)), (-c.get('rot', 90.0), c.get('rot', 90.0))); f = unit(r['W'] - r['E'])
                    if lc == 0 and -80 <= r['q'][4] <= c.get('tw', 0.0) and r['E'][1] <= r['S'][1] + 3 and r['E'][0] < r['S'][0] - 4:
                        row = (r['E'][2] - g['F'][2], -(r['E'][0] - r['S'][0]), math.degrees(math.asin(f[0])), r['wrist'][1], r['wrist'][0], br[2], r['q'][4])
                        if best is None or row > best: best = row
            print('   %-72s %s' % (name, ('elbow %+5.1f px above the fist, %4.1f px outside the shoulder; forearm lean-in %2.0f; wrist ulnar %2.0f flexion %2.0f; shoulder twist %4.0f; forearm twist %4.0f' % best) if best else 'no elbow place'))
