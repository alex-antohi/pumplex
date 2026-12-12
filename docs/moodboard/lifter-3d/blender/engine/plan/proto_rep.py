# engine/plan/proto_rep.py: PROTOTYPE (planning only). A whole rep as ONE path: the half rep (u 0..1) is sampled finely, each sample has one free number (the swivel phi, proto_ik.arm_ik),
# a table of costs (sample x phi) is filled, and the cheapest CONNECTED path through the table is found (dynamic programming). No starting guess, no branch to fall into, no flips.
# Then the frames are placed on the solved path by MOTION, not by u (re-timing): equal eased steps of the biggest turn of the arm blocks / the fist travel.
import math, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import fk
from proto_ik import arm_ik, pose_of, unit
SPEC = fk.joints_spec()['joints']
def rng(j, a): return next(x['range'] for x in SPEC[j]['axes'] if x['name'] == a)
def over(v, lo, hi): return max(0.0, lo - v, v - hi)
def limit_cost(r, wrist_lim, rot_lim=(-90.0, 90.0)):
    """degrees outside the joint ranges (the better of the two equal shoulder answers); 0 = inside. Returns (cost, branch)"""
    q = r['q']; best = None
    for br in (tuple(q[:3]), r['alt']):
        c = over(br[0], *rng('shoulder', 'flexion_extension')) + over(br[1], *rng('shoulder', 'abduction_adduction')) + over(br[2], *rot_lim)
        if best is None or c < best[0]: best = (c, br)
    c = best[0] + over(q[3], 0.0, 150.0) + over(q[4], *rng('forearm_twist', 'pronation_supination')) + over(r['wrist'][0], -wrist_lim[0], wrist_lim[0]) + over(r['wrist'][1], -wrist_lim[1], wrist_lim[1])
    return c, best[1]
def solve_path(sk, goals, cost_fn, nphi=72, w_step=1.0, wrist_lim=(12.0, 8.0), rot_lim=(-90.0, 90.0)):
    """goals: list of dict(F, a, elev, prot, neck, hang, u). cost_fn(goal, r) -> wish cost. Returns the list of chosen arm_ik results (+ 'phi', 'lim', 'branch')."""
    phis = np.linspace(-math.pi, math.pi, nphi, endpoint=False); n = len(goals); tab = [[None] * nphi for _ in range(n)]; C = np.zeros((n, nphi))
    for i, g in enumerate(goals):
        for j, ph in enumerate(phis):
            r = arm_ik(sk, g['F'], g['a'], ph, g['elev'], g['prot'], hang=g.get('hang', 0.0)); lc, br = limit_cost(r, g.get('wrist_lim', wrist_lim), rot_lim); r['lim'] = lc; r['branch'] = br; r['phi'] = ph
            C[i, j] = cost_fn(g, r) + 50.0 * lc + (1e4 if r['short'] else 0.0); tab[i][j] = r
    E = np.array([[tab[i][j]['E'] for j in range(nphi)] for i in range(n)]); P = np.array([[tab[i][j]['q'][4] for j in range(nphi)] for i in range(n)])
    D = C[0].copy(); back = np.zeros((n, nphi), int)
    for i in range(1, n):
        dE = np.linalg.norm(E[i][None, :, :] - E[i - 1][:, None, :], axis=2); dP = np.abs((P[i][None, :] - P[i - 1][:, None] + 180.0) % 360.0 - 180.0)
        T = D[:, None] + w_step * (dE ** 2 + (dP / 6.0) ** 2); back[i] = T.argmin(axis=0); D = T.min(axis=0) + C[i]
    j = int(D.argmin()); path = [j]
    for i in range(n - 1, 0, -1): j = int(back[i][j]); path.append(j)
    path.reverse(); return [tab[i][path[i]] for i in range(n)], float(D.min())
def geo(Ra, Rb): return math.degrees(math.acos(max(-1.0, min(1.0, (np.trace(Ra.T @ Rb) - 1) / 2))))
def motion(sk, res, goals):
    """per step of the fine path: the biggest world turn of the three arm blocks (deg) and the fist travel (px)"""
    Rs = [fk.fk(sk, pose_of(r, g.get('neck', 0.0), r['branch']), limits='off') for r, g in zip(res, goals)]
    turn = [max(geo(Rs[i]['parts'][k][:3, :3], Rs[i + 1]['parts'][k][:3, :3]) for k in ('upper_arm_L', 'forearm_L', 'hand_L')) for i in range(len(Rs) - 1)]
    fist = [float(np.linalg.norm(Rs[i + 1]['fist']['L'] - Rs[i]['fist']['L'])) for i in range(len(Rs) - 1)]
    return Rs, np.array(turn), np.array(fist)
def trap(x, e=0.25):
    """trapezoid with smooth (sine) ramps: speed 0 at both ends, constant in the middle, no kink. Peak speed = 1 / (1 - e) of the mean."""
    x = min(1.0, max(0.0, x)); v = 1.0 / (1.0 - e)
    if x < e: return v * (x / 2 - e / (2 * math.pi) * math.sin(math.pi * x / e))
    if x <= 1 - e: return v * (e / 2 + (x - e))
    return 1.0 - trap(1.0 - x, e)
def frame_s(fpr, tempo, e=0.25):
    """the place of every frame on the motion scale s (0 bottom .. 1 top), from the tempo [rest, up, hold, down, tail]"""
    rest, up, hold, down, tail = tempo; S = float(sum(tempo)); a, b, c, d = rest / S, (rest + up) / S, (rest + up + hold) / S, (S - tail) / S; out = []
    for i in range(fpr):
        t = i / fpr
        out.append(0.0 if (t <= a or t >= d) else trap((t - a) / (b - a), e) if t < b else 1.0 if t <= c else 1.0 - trap((t - c) / (d - c), e))
    return out
def retime(turn, fist, s_frames, turn_unit=18.0, fist_unit=8.0):
    """motion scale: each fine step counts max(turn / turn_unit, fist / fist_unit); returns for every frame the (fractional) index on the fine path"""
    m = np.maximum(turn / turn_unit, fist / fist_unit); cum = np.concatenate([[0.0], np.cumsum(m)]); tot = cum[-1]
    return [float(np.interp(s * tot, cum, np.arange(len(cum)))) for s in s_frames], tot
# ---------------------------------------------------------------- side view: how much of the face the near arm and the plate hide (boxes, no meshes)
def face_visible(sk, R, plate=None):
    """share of the near front half of the head side (x = head box near side, y < head middle) that the left arm boxes (+ a plate disc (x, radius) on the bar) do not hide, camera at -X"""
    hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); ys = np.arange(hb['y'][0] + 0.5, (hb['y'][0] + hb['y'][1]) / 2, 1.0); zs = np.arange(hb['z'][0] + 2.5, hb['z'][1] - 2.0, 1.0)
    P = np.array([[hb['x'][0], y, z, 1.0] for y in ys for z in zs]); P = (R['parts']['head'] @ P.T).T[:, :3]; hid = np.zeros(len(P), bool)
    for k in ('upper_arm_L', 'forearm_L', 'hand_L', 'shoulder_cap'):
        nm = k[:-2] if k.endswith('_L') else k; b = sk['parts'][nm].get('mesh_box', sk['parts'][nm]['box']); M = R['parts'][k if k.endswith('_L') else 'shoulder_cap_L']; Rm = M[:3, :3]; t = M[:3, 3]
        o = (P - np.array([300.0, 0, 0]) - t) @ Rm; d = Rm.T @ np.array([1.0, 0, 0]); lo = np.array([b['x'][0], b['y'][0], b['z'][0]]); hi = np.array([b['x'][1], b['y'][1], b['z'][1]])
        with np.errstate(divide='ignore', invalid='ignore'):
            t1 = (lo - o) / d; t2 = (hi - o) / d
        tn = np.nanmax(np.minimum(t1, t2), axis=1); tf = np.nanmin(np.maximum(t1, t2), axis=1); hid |= (tn <= tf) & (tf > 0) & (tn < 299.0)
    if plate is not None:
        f = R['fist']['L']; hid |= ((P[:, 1] - f[1]) ** 2 + (P[:, 2] - f[2]) ** 2 <= plate ** 2)
    return 1.0 - hid.mean()
