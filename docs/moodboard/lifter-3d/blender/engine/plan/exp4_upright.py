# exp4: UPRIGHT ROW grip. The bar is rigid and lies along X, so the hand's handle axis must lie along X. With the one-number arm solve the wrist angles FOLLOW from the elbow place:
# ulnar deviation = the forearm's lean toward the middle (front view), wrist flexion = free (the hand may turn round the bar). So: how high can the elbow go before the wrist limit (30 deg) is hit?
import sys, os, math, time
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from planlib import *
from proto_ik import arm_ik, pose_of, unit
import proto_rep as pr
bak = load_bak()
def sm(x): x = min(1.0, max(0.0, x)); return x * x * (3 - 2 * x)
def goals_for(sk, variant, width=None, n=33, hang=1.0):
    lift = bak.load_lift(os.path.join(ENG, 'lifts', 'upright.json'), variant)
    if width: lift['implement']['width'] = width
    L = bak.landmarks(sk); lift = bak.prepare_lift(sk, L, lift); out = []
    for u in np.linspace(0, 1, n):
        g = bak.make_goal(sk, L, lift, float(u)); out.append({'u': float(u), 'F': g.fist.copy(), 'a': np.array([1.0, 0, 0]), 'elev': float(g.lift_px or 0.0), 'prot': 0.0, 'neck': 0.0, 'hang': hang * sm(u / 0.6), 'wrist_lim': (55.0, 30.0)})
    return out
def row_cost(g, r):
    u = g['u']; c = 0.0; E, W, S = r['E'], r['W'], r['S']; UA = 19.0; k = sm(u / 0.6)
    c += 0.5 * k * max(0.0, (W[2] + 3.0) - E[2]) ** 2 / 9.0                      # elbow above the hand (wish: 3 px over the wrist), growing through the pull
    c += 0.5 * k * max(0.0, (E[0] - (S[0] - 0.45 * UA))) ** 2 / 9.0               # elbow OUT to the side (wish: 0.45 upper arm outside the shoulder joint)
    c += 1.0 * max(0.0, (S[1] - 0.35 * UA) - E[1]) ** 2 / 4.0                     # elbow not in front of the body (at most 0.35 upper arm forward)
    c += 0.3 * max(0.0, E[1] - (S[1] + 2.0)) ** 2                                 # and not behind the shoulder line
    c += 1e3 * (max(0.0, r['q'][4] - 0.0) + max(0.0, -80.0 - r['q'][4]))          # overhand: the forearm stays turned palm-to-body (twist -80..0), hard
    c += 1e3 * r['lim'] if 'lim' in r else 0.0
    return c
def run(body, variant, width=None, show=False, fpr=24, tempo=(0, 7, 0, 8, 0), hang=1.0):
    sk = fk.load_skeleton(body); t0 = time.time(); goals = goals_for(sk, variant, width, hang=hang); res, cost = pr.solve_path(sk, goals, row_cost, wrist_lim=(55.0, 30.0), rot_lim=(-90.0, 90.0)); dt = time.time() - t0
    Rs, turn, fist = pr.motion(sk, res, goals); sfr = pr.frame_s(fpr, tempo); idx, tot = pr.retime(turn, fist, sfr); fr = []
    for x in idx:
        i = min(int(x), len(goals) - 2); t = x - i; g0, g1 = goals[i], goals[i + 1]; dphi = (res[i + 1]['phi'] - res[i]['phi'] + math.pi) % (2 * math.pi) - math.pi
        g = {k: (g0[k] + (g1[k] - g0[k]) * t if k in ('F', 'elev', 'prot', 'neck', 'u', 'hang') else g0[k]) for k in g0}; r = arm_ik(sk, g['F'], g['a'], res[i]['phi'] + dphi * t, g['elev'], g['prot'], hang=g['hang']); lc, br = pr.limit_cost(r, (55.0, 30.0)); r['branch'] = br; r['lim'] = lc; fr.append((g, r))
    RF = [fk.fk(sk, pose_of(r, 0.0, r['branch']), limits='off') for g, r in fr]; n = len(RF)
    turnf = [max(pr.geo(RF[i]['parts'][k][:3, :3], RF[(i + 1) % n]['parts'][k][:3, :3]) for k in ('upper_arm_L', 'forearm_L', 'hand_L')) for i in range(n)]; fistf = [float(np.linalg.norm(RF[(i + 1) % n]['fist']['L'] - RF[i]['fist']['L'])) for i in range(n)]
    sp = np.array(turnf); jump = float(np.abs(np.diff(np.concatenate([sp, sp[:1]]))).max() / sp.max()); ti = int(np.argmax([g['u'] for g, r in fr])); g, r = fr[ti]; f = unit(r['W'] - r['E']); R = RF[ti]
    axis_err = max(math.degrees(math.acos(min(1.0, float(Rk['grip_axis']['L'][0])))) for Rk in RF)
    print('%s upright_%s width %s sw hang %.0f: %.1fs | TOP: fist z %.1f, elbow %.1f px above the fist, elbow out %.1f px of the shoulder, forearm leans in %.0f deg (front) and %.0f deg forward (side) -> wrist ulnar %.0f, flexion %.0f, forearm twist %.0f, elbow bend %.0f | all frames: handle-on-bar error max %.1f deg, limit excess max %.1f, wrist dev max %.0f flex max %.0f | turn max %.1f deg fist step max %.2f px phys jump %.2f'
          % (body, variant, width or 0.96, hang, dt, R['fist']['L'][2], r['E'][2] - R['fist']['L'][2], -(r['E'][0] - r['S'][0]), math.degrees(math.asin(max(-1, min(1, f[0])))), math.degrees(math.asin(max(-1, min(1, -f[1])))), r['wrist'][1], r['wrist'][0], r['q'][4], r['q'][3],
             axis_err, max(r_['lim'] for g_, r_ in fr), max(abs(r_['wrist'][1]) for g_, r_ in fr), max(abs(r_['wrist'][0]) for g_, r_ in fr), max(turnf), max(fistf), jump))
    if show:
        for i, ((g, r), R) in enumerate(zip(fr, RF)):
            b = r['branch']; print('   %2d u %.3f fist z %6.1f | flex %6.1f abd %6.1f rot %6.1f elbow %5.1f twist %6.1f wrist flex %4.0f dev %4.0f | elbow xyz %5.1f %5.1f %5.1f | turn %4.1f fist %4.2f' % (i, g['u'], g['F'][2], b[0], b[1], b[2], r['q'][3], r['q'][4], r['wrist'][0], r['wrist'][1], r['E'][0], r['E'][1], r['E'][2], turnf[i], fistf[i]))
if __name__ == '__main__':
    # the failed round's top pose, measured the same way: how far the forearm leans in, and the wrist it would need
    import json, solve as cur
    sk = fk.load_skeleton('M04')
    for k in ('upright_safe', 'upright_ref'):
        tr = json.load(open(os.path.join(ENG, 'tracks', k + '_M04.json'))); ti = max(range(len(tr['frames'])), key=lambda i: tr['frames'][i]['u']); R = fk.fk(sk, cur.track_pose(tr['frames'][ti]), limits='off'); f = unit(R['joints']['wrist_L'] - R['joints']['elbow_L']); ax = R['grip_axis']['L']
        print('failed round %s top: forearm leans in %.0f deg, forward %.0f deg; wrist used flex %.0f dev %.0f; hand axis is %.0f deg off the bar; hand axis vs the forearm-perpendicular target the solver used: %.0f deg'
              % (k, math.degrees(math.asin(f[0])), math.degrees(math.asin(-f[1])), tr['frames'][ti]['wrist'][0], tr['frames'][ti]['wrist'][1], math.degrees(math.acos(ax[0])), math.degrees(math.acos(min(1.0, float(ax @ unit(np.array([1.0, 0, 0]) - f[0] * f)))))))
    print('--- the top pose alone (M04, variant ref): every elbow place the arm allows (swivel scan), with what the wrist must do; only rows inside the limits (wrist dev <= 30, flex <= 55, twist -80..0, shoulder ranges)')
    for width in (0.96, 1.15, 1.3):
        for hang in (0.0, 0.5, 1.0):
            g = goals_for(sk, 'ref', width, n=3, hang=hang)[-1]; rows = []
            for ph in np.linspace(-math.pi, math.pi, 180, endpoint=False):
                r = arm_ik(sk, g['F'], g['a'], ph, g['elev'], 0.0, hang=g['hang']); lc, br = pr.limit_cost(r, (55.0, 30.0)); f = unit(r['W'] - r['E'])
                if lc == 0 and -80 <= r['q'][4] <= 0: rows.append((r['E'][2] - g['F'][2], -(r['E'][0] - r['S'][0]), -(r['E'][1] - r['S'][1]), math.degrees(math.asin(f[0])), r['wrist'][1], r['wrist'][0], r['q'][4]))
            if rows:
                hi = max(rows); print('   width %.2f sw, hand hang %.1f: %3d of 180 swivel steps inside the limits; HIGHEST elbow: %.1f px above the fist, %.1f px outside the shoulder, %.1f px in front; forearm leans in %.0f; wrist ulnar %.0f, flexion %.0f; twist %.0f' % ((width, hang, len(rows)) + hi))
            else: print('   width %.2f sw, hand hang %.1f: no elbow place inside the limits' % (width, hang))
    run('M04', 'safe', show=True)
    run('M04', 'ref'); run('M04', 'ref', hang=0.5); run('M04', 'ref', width=1.15); run('M04', 'ref', width=1.3); run('M04', 'safe', width=1.15)
    for b in ['F00', 'M44', 'M00', 'F44']: run(b, 'ref', width=1.15)
