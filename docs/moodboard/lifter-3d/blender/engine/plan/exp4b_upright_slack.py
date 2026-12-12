# exp4b: upright row TOP pose, M04: the highest elbow the wrist allows, by grip width, bar height and GRIP SLACK (how many degrees the fist may sit skew on the bar: 0 = rigid)
import sys, os, math
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from planlib import *
from proto_ik import arm_ik, unit
import proto_rep as pr
import exp4_upright as e4
for body in ('M04',):
    sk = fk.load_skeleton(body)
    for variant in ('safe', 'ref'):
        print('--- %s upright_%s: highest elbow inside the limits (wrist ulnar <= 30, flexion <= 55, twist -80..0, shoulder ranges). Columns: px elbow above fist / px elbow outside the shoulder joint / forearm lean-in deg / wrist ulnar / wrist flexion' % (body, variant))
        for width in (0.96, 1.05, 1.15, 1.3):
            line = '   width %.2f sw:' % width
            for slack in (0.0, 10.0, 15.0, 20.0, 25.0):
                best = None
                for hang in (0.0, 0.3, 0.6, 1.0):
                    g = e4.goals_for(sk, variant, width, n=3, hang=hang)[-1]; a = np.array([math.cos(math.radians(slack)), 0.0, math.sin(math.radians(slack))])
                    for ph in np.linspace(-math.pi, math.pi, 180, endpoint=False):
                        r = arm_ik(sk, g['F'], a, ph, g['elev'], 0.0, hang=g['hang'], iters=5); lc, br = pr.limit_cost(r, (55.0, 30.0)); f = unit(r['W'] - r['E'])
                        if lc == 0 and -80 <= r['q'][4] <= 0 and r['E'][1] <= r['S'][1] + 3 and r['E'][0] < r['S'][0] - 4:
                            row = (r['E'][2] - g['F'][2], -(r['E'][0] - r['S'][0]), math.degrees(math.asin(f[0])), r['wrist'][1], r['wrist'][0])
                            if best is None or row > best: best = row
                line += '  slack %2.0f: %s' % (slack, ('%+5.1f /%5.1f /%3.0f /%3.0f /%3.0f' % best) if best else '        none         ')
            print(line)
