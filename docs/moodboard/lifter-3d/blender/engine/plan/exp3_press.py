# exp3: PRESS geometry on M04 (and the 4 extremes): (A) what the lockout can be, (B) a bar path routed AROUND the head box, solved with the one-number arm solve + whole-rep path search, re-timed.
import sys, os, math, time
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from planlib import *
from proto_ik import arm_ik, pose_of, unit
import proto_rep as pr
bak = load_bak(); BAR_R = 1.8; GAP = BAR_R + 1.5
def sm(x): x = min(1.0, max(0.0, x)); return x * x * (3 - 2 * x)
def press_goals(sk, n=41, width=1.25, y_lock=1.0, neck_back=0.0, neck_fwd=0.0, prot_top=0.0, lock_elbow=8.0, corner=7.0):
    L = bak.landmarks(sk); hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); J = sk['J']
    x = -width / 2 * L['sw']; y0 = L['chest_front'] - 0.05 * L['arm']; yf = min(y0, L['face_front'] - GAP); z0 = L['pts']['collar'][2] + 0.1 * L['arm']; z1 = hb['z'][1] + GAP
    elev_top = 6.0; S = J['shoulder_L'] + np.array([0, -prot_top, elev_top]); yl = S[1] + y_lock; lo_, hi_ = S[2], S[2] + 2.5 * L['arm']
    for _ in range(40):                                                                                                         # the highest fist the arm reaches with the lockout bend left in the elbow
        mid = (lo_ + hi_) / 2; lo_, hi_ = (lo_, mid) if arm_ik(sk, np.array([x, yl, mid]), np.array([1.0, 0, 0]), 0.0, elev_top, prot_top, e_min=lock_elbow, iters=3)['short'] else (mid, hi_)
    z2 = lo_          # the lockout height comes from the REACH of this body, not from a typed number
    P0, P1, P2 = np.array([yf, z0]), np.array([yf, z1]), np.array([yl, z2])
    a_, b_ = P1 + unit(P0 - P1) * corner, P1 + unit(P2 - P1) * min(corner, 0.45 * np.linalg.norm(P2 - P1))                      # round the corner over the brow (quadratic Bezier)
    pts = [P0 + (a_ - P0) * t for t in np.linspace(0, 1, 30)] + [(1 - t) ** 2 * a_ + 2 * t * (1 - t) * P1 + t * t * b_ for t in np.linspace(0, 1, 30)[1:]] + [b_ + (P2 - b_) * t for t in np.linspace(0, 1, 30)[1:]]
    pts = np.array(pts); cum = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); goals = []
    for u in np.linspace(0, 1, n):
        s = u * cum[-1]; y = float(np.interp(s, cum, pts[:, 0])); z = float(np.interp(s, cum, pts[:, 1])); un = s / cum[-1]
        neck = -neck_back * math.sin(math.pi * sm(z_frac(z, z0, z1))) + neck_fwd * sm((u - 0.8) / 0.2)
        goals.append({'u': float(u), 'F': np.array([x, y, z]), 'a': np.array([1.0, 0, 0]), 'elev': elev_top * sm((u - 0.15) / 0.5), 'prot': prot_top * sm((u - 0.6) / 0.4), 'neck': neck, 'hang': 0.0, 'wrist_lim': (12.0, 20.0)})
    return goals, {'P0': P0, 'P1': P1, 'P2': P2, 'len': float(cum[-1]), 'pts': pts, 'hb': hb}
def z_frac(z, z0, z1): return (z - z0) / (z1 - z0)
def press_cost(g, r):
    f = unit(r['W'] - r['E']); side = math.degrees(math.atan2(abs(f[1]), max(1e-6, f[2]))); front = math.degrees(math.asin(max(-1, min(1, f[0])))); u = g['u']
    wside = 1.0 if u < 0.75 else 0.35; c = wside * (side / 6.0) ** 2 + ((front - 10.0) / 12.0) ** 2
    if f[2] < 0.2: c += 30 * (0.2 - f[2])                         # elbow under the hand
    c += 0.02 * (r['q'][4] + 20.0) ** 2 / 100.0                  # forearm twist near its easy middle
    return c
def bar_clear(sk, R, hb):
    """signed distance bar surface -> head box (px; < 0 = inside), head box posed"""
    M = R['parts']['head']; p = M[:3, :3].T @ (np.array([0.0, R['fist']['L'][1], R['fist']['L'][2]]) - M[:3, 3]); lo = np.array([hb['y'][0], hb['z'][0]]); hi = np.array([hb['y'][1], hb['z'][1]]); d = np.abs(p[1:] - (lo + hi) / 2) - (hi - lo) / 2
    return float(np.linalg.norm(np.maximum(d, 0)) + min(d.max(), 0.0)) - BAR_R
def run(body, show=False, fpr=24, tempo=(0, 7, 1, 8, 0), rot_lim=(-100.0, 100.0), **kw):
    sk = fk.load_skeleton(body); t0 = time.time(); goals, info = press_goals(sk, **kw); res, cost = pr.solve_path(sk, goals, press_cost, wrist_lim=(12.0, 20.0), rot_lim=rot_lim); dt = time.time() - t0
    Rs, turn, fist = pr.motion(sk, res, goals); sfr = pr.frame_s(fpr, tempo); idx, tot = pr.retime(turn, fist, sfr)
    # frames = fine samples interpolated (u, phi) and solved again exactly
    fr = []
    for x in idx:
        i = min(int(x), len(goals) - 2); t = x - i; g0, g1 = goals[i], goals[i + 1]; dphi = (res[i + 1]['phi'] - res[i]['phi'] + math.pi) % (2 * math.pi) - math.pi
        g = {k: (g0[k] + (g1[k] - g0[k]) * t if k in ('F', 'elev', 'prot', 'neck', 'u') else g0[k]) for k in g0}; r = arm_ik(sk, g['F'], g['a'], res[i]['phi'] + dphi * t, g['elev'], g['prot']); lc, br = pr.limit_cost(r, (12.0, 20.0), rot_lim); r['branch'] = br; r['lim'] = lc; fr.append((g, r))
    RF = [fk.fk(sk, pose_of(r, g['neck'], r['branch']), limits='off') for g, r in fr]; n = len(RF)
    turnf = [max(pr.geo(RF[i]['parts'][k][:3, :3], RF[(i + 1) % n]['parts'][k][:3, :3]) for k in ('upper_arm_L', 'forearm_L', 'hand_L')) for i in range(n)]; fistf = [float(np.linalg.norm(RF[(i + 1) % n]['fist']['L'] - RF[i]['fist']['L'])) for i in range(n)]
    sp = np.array(turnf); jump = float(np.abs(np.diff(np.concatenate([sp, sp[:1]]))).max() / sp.max())
    vis = [pr.face_visible(sk, R, plate=10.5) for R in RF]; visa = [pr.face_visible(sk, R) for R in RF]
    side = [abs(math.degrees(math.atan2((R['joints']['wrist_L'] - R['joints']['elbow_L'])[1], abs((R['joints']['wrist_L'] - R['joints']['elbow_L'])[2]) + 1e-9))) for R in RF]
    clr = min(bar_clear(sk, R, info['hb']) for R in RF + Rs); top = fr[int(np.argmax([g['u'] for g, r in fr]))]
    passf = [i for i, R in enumerate(RF) if info['hb']['z'][0] <= R['fist']['L'][2] <= info['hb']['z'][1] + GAP]
    hold = [i for i, (g, r) in enumerate(fr) if g['u'] > 0.999]; low = [i for i, (g, r) in enumerate(fr) if g['u'] < 0.4]
    print('     face free at the lockout frames %.2f, min in the low half (u < 0.4) %.2f, frames under 0.4: %d; short (out of reach) fine samples: %s; rot range %.0f..%.0f twist %.0f..%.0f wrist dev %.0f..%.0f' % (min(visa[i] for i in hold), min(visa[i] for i in low), sum(v < 0.4 for v in visa), [round(g['u'], 2) for g, r in zip(goals, res) if r['short']], min(r['branch'][2] for g, r in fr), max(r['branch'][2] for g, r in fr), min(r['q'][4] for g, r in fr), max(r['q'][4] for g, r in fr), min(r['wrist'][1] for g, r in fr), max(r['wrist'][1] for g, r in fr)))
    print('%s %s fpr %d rot_lim %s: solve %.1fs  path %.1f px  lockout fist z %.1f (head top %.1f) y %.1f  elbow %.1f  | frames: turn max %.1f deg  fist step max %.2f px  phys jump %.2f  limit excess max %.1f  fist err max %.1e | bar-head gap min %.2f px | forearm side lean max in face-pass frames %.0f, all %.0f | face visible (arm only) min %.2f frames>=0.4: %d/%d ; with plate: %d/%d'
          % (body, kw, fpr, rot_lim, dt, info['len'], info['P2'][1], info['hb']['z'][1], info['P2'][0], top[1]['q'][3], max(turnf), max(fistf), jump, max(r['lim'] for g, r in fr), max(float(np.linalg.norm(R['fist']['L'] - g['F'])) for (g, r), R in zip(fr, RF)), clr,
             max([side[i] for i in passf] or [0]), max(side), min(visa), sum(v >= 0.4 for v in visa), n, sum(v >= 0.4 for v in vis), n))
    if show:
        for i, ((g, r), R) in enumerate(zip(fr, RF)):
            b = r['branch']; f = unit(r['W'] - r['E'])
            print('   %2d u %.3f fist y %6.1f z %6.1f | flex %6.1f abd %6.1f rot %6.1f elbow %5.1f twist %6.1f wrist %4.0f %4.0f elev %.1f neck %4.1f | elbow xyz %5.1f %5.1f %5.1f | side lean %3.0f front lean %3.0f | turn %4.1f fist %4.2f | face %.2f / %.2f' % (i, g['u'], g['F'][1], g['F'][2], b[0], b[1], b[2], r['q'][3], r['q'][4], r['wrist'][0], r['wrist'][1], g['elev'], g['neck'], r['E'][0], r['E'][1], r['E'][2], side[i], math.degrees(math.asin(f[0])), turnf[i], fistf[i], visa[i], vis[i]))
    return fr, RF
def main():
    print('--- (A) lockout reach, per body: shoulder joint, arm, head; fist height over the head top with the 6 px shoulder rise; gap arm <-> head seen from the front with a vertical arm')
    for b in ['M04', 'F00', 'M44', 'M00', 'F44']:
        sk = fk.load_skeleton(b); J = sk['J']; hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); ua = sk['parts']['upper_arm'].get('mesh_box', sk['parts']['upper_arm']['box']); L = bak.landmarks(sk)
        arm = L['arm']; sx = -J['shoulder_L'][0]; inner = -ua['x'][1]; lean = math.degrees(math.atan2(inner - hb['x'][1], (hb['z'][0] + hb['z'][1]) / 2 - J['shoulder_L'][2]))
        print('  %s shoulder x %.1f z %.1f  arm %.1f (+4.5 to the fist)  head x +-%.0f y %.0f..%.0f z %.0f..%.0f | straight up, grip 1.25 sw: fist %.1f px over the head top (no rise), %.1f with the rise | front view: arm inner edge x %.0f, head edge x %.0f: gap %.0f px; arm must lean in %.0f deg to touch the ear | side view: arm depth y %.0f..%.0f over a head y %.0f..%.0f: a vertical arm leaves %.0f px of %.0f px face depth free'
              % (b, sx, J['shoulder_L'][2], arm, hb['x'][1], hb['y'][0], hb['y'][1], hb['z'][0], hb['z'][1], J['shoulder_L'][2] + math.sqrt(max(0, (arm + 4.5) ** 2 - (0.125 * L['sw']) ** 2)) - hb['z'][1], J['shoulder_L'][2] + 6 + math.sqrt(max(0, (arm + 4.5) ** 2 - (0.125 * L['sw']) ** 2)) - hb['z'][1], inner, hb['x'][1], inner - hb['x'][1], lean, ua['y'][0], ua['y'][1], hb['y'][0], hb['y'][1], ua['y'][0] - hb['y'][0], hb['y'][1] - hb['y'][0]))
    print('--- (B) routed path, M04')
    best = dict(y_lock=3.0, prot_top=-3.0, neck_fwd=8.0)
    run('M04', show=True, **best)
    for kw in [dict(), dict(y_lock=3.0, prot_top=-3.0), dict(y_lock=3.0, prot_top=-3.0, neck_back=8.0, neck_fwd=8.0), dict(y_lock=-4.0)]: run('M04', **kw)
    run('M04', rot_lim=(-90.0, 90.0), **best); run('M04', fpr=30, **best); run('M04', fpr=36, **best); run('M04', tempo=(0, 8, 1, 8, 0), **best)
    print('--- (B) the 4 extremes, same family rule')
    for b in ['F00', 'M44', 'M00', 'F44']: run(b, y_lock=3.0, prot_top=-3.0, neck_fwd=8.0)

if __name__ == '__main__': main()
