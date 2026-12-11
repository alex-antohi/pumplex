# plan/arm_general/cont.py: the rep as a time-continuous curve. Knots = solved poses along the path; a pose at any time = joint angles interpolated between knots. Measures: the fist error between knots, and the steps when the curve is sampled with rise : fall = 1 : 1.6 EXACT (real numbers, no whole-frame rounding).
from common import *
import ag
G = ag.G; IDX = ag.IDX
def mix(a, b, t):
    f = dict(a); f['q'] = {k: a['q'][k] + (b['q'][k] - a['q'][k]) * t for k in a['q']}; f['neck'] = a['neck'] + (b['neck'] - a['neck']) * t if not isinstance(a['neck'], (list, tuple)) else [x + (y - x) * t for x, y in zip(a['neck'], b['neck'])]; f['wrist'] = [x + (y - x) * t for x, y in zip(a.get('wrist', (0, 0)), b.get('wrist', (0, 0)))]; return f
bodies = [a[9:].split(',') for a in sys.argv if a.startswith('--bodies=')]; bodies = bodies[0] if bodies else ['M04', 'F00']; lifts = [a for a in sys.argv[1:] if not a.startswith('--')] or list(ag.LIFTS); OUT = {}
for lid in lifts:
    for b in bodies:
        sk = skel(b); L = solve.landmarks(sk); lift = ag.LIFTS[lid]; sweep = lift['gear'] == 'dumbbell' and lift.get('still') in ('upper_arm', 'elbow') and lift['mover'] != 'shoulder_flexion'
        at, info = (ag.solve_sweep if sweep else ag.solve_dp)(sk, L, lift); uf = np.linspace(0, 1, 161); fine = []; prev = None
        for u in uf: f = at(u, prev); prev = [f['q'][k] for k in IDX]; fine.append(f)
        Rf = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fine]; n = len(uf); err = {}
        for k in (2, 4, 8):                                  # knots every k-th fine point: 81, 41, 21 knots
            e = 0.0; flips = 0
            for i in range(0, n - 1, k):
                j = min(i + k, n - 1); m_ = (i + j) // 2
                if m_ in (i, j): continue
                if max(abs(fine[j]['q'][q_] - fine[i]['q'][q_]) for q_ in fine[i]['q']) > 12.0 * k:
                    flips += 1; continue          # the same pose written with other angle numbers (shoulder branch / wrap): angles cannot be blended there, rotations can
                R = fk.fk(sk, solve.track_pose(mix(fine[i], fine[j], (uf[m_] - uf[i]) / (uf[j] - uf[i]))), limits='off'); e = max(e, float(np.linalg.norm(R['fist']['L'] - Rf[m_]['fist']['L'])))
            err[k] = e; err['flips%d' % k] = flips
        turn = np.array([max(ag.geo(Rf[i]['parts'][k][:3, :3], Rf[i + 1]['parts'][k][:3, :3]) for k in ('upper_arm_L', 'forearm_L', 'hand_L')) for i in range(n - 1)]); fist = np.array([float(np.linalg.norm(Rf[i + 1]['fist']['L'] - Rf[i]['fist']['L'])) for i in range(n - 1)])
        lv = np.array([ag.lever(sk, R, lift['mover'], L) for R in Rf]); lm = (lv[1:] + lv[:-1]) / 2; cum = np.concatenate([[0.0], np.cumsum(np.maximum(turn / G['t_turn'], fist / G['t_fist']) * (1.0 + G['t_load'] * lm))])
        top = float(lv[-1]); hold = 0 if (not lift.get('still') or top < G['hold_from']) else (1 if top < G['hold_full'] else 2); up = (24.0 - hold) / (1 + G['ecc']); tempo = [0, up, hold, 24.0 - hold - up, 0]; lim_f = min(0.25 * L['arm'], 10.0); res = {}
        for N in (24, 240):                                  # 24 = the old frame count; 240 = dense (the true peak speeds, shown per 1/24 rep)
            sfr = rep.frame_s(N, tempo, G['ease']); us = [float(np.interp(s * cum[-1], cum, uf)) for s in sfr]; fr = []; prev = None
            for u in us: f = at(u, prev); prev = [f['q'][k] for k in IDX]; fr.append(f)
            Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; m = metrics(sk, Rs); res[N] = (m['turn'] * N / 24.0, m['fist'] * N / 24.0, m['jump'])
        scale = max(1.0, res[240][0] / G['lim_turn'], res[240][1] / lim_f)
        OUT[lid + '|' + b] = dict(err=err, at24=res[24], dense=res[240], up=up, hold=hold, scale=scale, fine_turn=float(turn.max()), fine_fist=float(fist.max()))
        print('%-14s %s knots 81/41/21 fist error %.3f %.3f %.3f px (angle flips %d) | 1:1.6 exact (up %.2f hold %d of 24): at 24 samples turn %.1f fist %.2f jump %.2f; peak speed per 1/24 rep turn %.1f fist %.2f (limit %.1f) -> rep length x%.2f' % (lid, b, err[2], err[4], err[8], err['flips2'], up, hold, res[24][0], res[24][1], res[24][2], res[240][0], res[240][1], lim_f, scale), flush=True)
        json.dump(OUT, open(os.path.join(HERE, 'cont.json'), 'w'), default=float)
