# engine/rep.py: STEP 4 of the lift engine. A whole rep as ONE path (port of plan/proto_rep.py, numpy only, no scipy). The half rep (u 0 .. 1) is sampled finely (N samples), every sample has ONE free number
# (the swivel phi, ik.arm_ik), a table of costs (sample x phi) is filled, and the cheapest CONNECTED path through the table is found (dynamic programming over the sample steps). No starting guess, no valley to
# fall out of, no flip. The frames of the rep (up AND down) are then read from this one path: the same path both ways. Joint limits are HARD in the table (a swivel value inside the limits always beats one outside;
# if none is inside, the least excess is taken and REPORTED). A goal beyond the reach is pulled toward the shoulder just far enough (reported, never silent).
import math
import numpy as np
import fk, ik
from ik import arm_ik, pose_of, unit
SPEC = fk.joints_spec()['joints']
def rng(j, a): return next(x['range'] for x in SPEC[j]['axes'] if x['name'] == a)
def over(v, lo, hi): return max(0.0, lo - v, v - hi)
def sh_excess(br, rot_lim):
    """degrees outside the shoulder ranges for one answer (flex, abd, rot). With the arm raised past 90 (the second answer) abduction reads the other way: negative tilts the raised arm OUT, positive ACROSS the body, so its range is (-90, 45), not the joints.json one."""
    ab = (-90.0, 45.0) if br[0] > 90.0 else rng('shoulder', 'abduction_adduction')
    return over(br[0], *rng('shoulder', 'flexion_extension')) + over(br[1], *ab) + over(br[2], *rot_lim)
def geo(Ra, Rb): return math.degrees(math.acos(max(-1.0, min(1.0, (np.trace(Ra.T @ Rb) - 1) / 2))))
def limit_cost(r, wrist_lim, rot_lim=(-90.0, 90.0), twist_rng=None, margin=0.0):
    """degrees outside the joint ranges (the better of the two equal shoulder answers); 0 = inside. wrist_lim = (flexion, deviation) half ranges. -> (excess, shoulder branch (flex, abd, rot))"""
    m = margin; rot_lim = (rot_lim[0] + m, rot_lim[1] - m); wrist_lim = (wrist_lim[0] - m, wrist_lim[1] - m)            # margin: stay this far inside the limits (the frames lie between the path samples)
    q = r['q']; best = None
    for br in (tuple(q[:3]), r['alt']):
        c = sh_excess(br, rot_lim)
        if best is None or c < best[0]: best = (c, br)
    c = best[0] + over(q[3], 0.0, 150.0) + over(q[4], *((lambda t: (t[0] + m, t[1] - m))(twist_rng or rng('forearm_twist', 'pronation_supination')))) + over(r['wrist'][0], -wrist_lim[0], wrist_lim[0]) + over(r['wrist'][1], -wrist_lim[1], wrist_lim[1])
    return c, best[1]
def press_cost(P):
    """wishes of a press (family values P): forearm vertical seen from the side (more so while the bar is low), a small lean in from the front, the elbow below the hand, the forearm twist near its easy middle"""
    def cost(g, r):
        f = unit(r['W'] - r['E']); side = math.degrees(math.atan2(abs(f[1]), max(1e-6, f[2]))); front = math.degrees(math.asin(max(-1, min(1, f[0])))); u = g['u']
        wside = 1.0 if u < 0.75 else 0.35; c = wside * (side / P['side_deg']) ** 2 + ((front - P['front_deg']) / P['front_span']) ** 2
        if f[2] < 0.2: c += P['under_w'] * (0.2 - f[2])
        return c + P['twist_w'] * (r['q'][4] - P['twist_mid']) ** 2 / 100.0 + P.get('wrist_w', 0.0) * (r['wrist'][0] / 12.0) ** 2
    return cost
def _ik(sk, g, ph, e_min): return arm_ik(sk, g['F'], g['a'], ph, g['elev'], g['prot'], hang=g.get('hang', 0.0), e_min=e_min)
def table(sk, goals, cost_fn, nphi=72, wrist_lim=(12.0, 8.0), rot_lim=(-90.0, 90.0), e_min=0.0, min_free=12, notes=None, twist_rng=None, margin=0.0, w_lim=250.0, w_margin=20.0, hangs=(0.0,), tol=0.0, w_soft=0.0):
    """-> (tab[i][j] = arm_ik result with 'phi', 'lim', 'branch'; C[i, j] total cost). A sample whose goal is out of reach for almost every swivel value is pulled toward the shoulder (goal['F'] changed, note added)."""
    phis0 = np.linspace(-math.pi, math.pi, nphi, endpoint=False); n = len(goals); nst = nphi * len(hangs); tab = [[None] * nst for _ in range(n)]; C = np.zeros((n, nst))          # states = swivel x hand-direction (hang)
    for i, g in enumerate(goals):
        for attempt in range(60):
            Bs = [ik.arm_ik_batch(sk, g['F'], g['a'], phis0, g['elev'], g['prot'], hang=h, e_min=e_min) for h in hangs]; B = {k: (np.concatenate([b[k] for b in Bs]) if isinstance(Bs[0][k], np.ndarray) and Bs[0][k].ndim > 0 and k != 'S' else Bs[0][k]) for k in Bs[0]}; phis = np.tile(phis0, len(hangs))
            if int((~B['short']).sum()) >= min_free: break
            S = B['S']; d = g['F'] - S; g['F'] = S + d * (1.0 - 0.25 / max(1e-9, float(np.linalg.norm(d))))          # 0.25 px at a time
        if attempt and notes is not None:
            notes.append({'u': g['u'], 'what': 'goal moved to the nearest reachable point', 'by': round(float(np.linalg.norm(g['F0'] - g['F'])), 2), 'unit': 'px'})
        for j, ph in enumerate(phis):
            r = ik.batch_entry(B, j)
            r['hang'] = hangs[j // nphi]
            lc, br = limit_cost(r, g.get('wrist_lim', wrist_lim), rot_lim, twist_rng, 0.0); lm, _ = limit_cost(r, g.get('wrist_lim', wrist_lim), rot_lim, twist_rng, margin); r['lim'] = lc; r['branch'] = br; r['phi'] = ph
            C[i, j] = cost_fn(g, r) + w_soft * min(lc, tol) + w_lim * max(0.0, lc - tol) + w_margin * lm + (1e6 if r['short'] else 0.0); tab[i][j] = r          # HARD in the sense of dear: 1 deg over a limit costs more than a 40 deg swivel step would, a jump costs less than 6 deg over
    return tab, C
def best_path(tab, C, w_step=1.0, w_turn=0.0, turn_unit=3.0, jump_deg=12.0, w_jump=30.0, kstep=None):
    """cheapest connected path: the step between neighbour samples costs the elbow travel (px squared), the forearm twist change (deg / 6 squared) and (w_turn) the world turn of the three arm blocks (deg / turn_unit, squared: the biggest turns are the expensive ones)"""
    n, nphi = C.shape; E = np.array([[tab[i][j]['E'] for j in range(nphi)] for i in range(n)]); P = np.array([[tab[i][j]['q'][4] for j in range(nphi)] for i in range(n)])
    RR = np.array([[np.concatenate([tab[i][j][k].ravel() for k in ('Rs', 'Rfb', 'Rh')]) for j in range(nphi)] for i in range(n)]) if w_turn else None
    D = C[0].copy(); back = np.zeros((n, nphi), int)
    for i in range(1, n):
        dE = np.linalg.norm(E[i][None, :, :] - E[i - 1][:, None, :], axis=2); dP = np.abs((P[i][None, :] - P[i - 1][:, None] + 180.0) % 360.0 - 180.0); step = dE ** 2 + (dP / 6.0) ** 2
        if w_turn:
            for b in range(3):
                A = RR[i - 1][:, 9 * b:9 * b + 9]; B = RR[i][:, 9 * b:9 * b + 9]; ang = np.degrees(np.arccos(np.clip((A @ B.T - 1.0) / 2.0, -1.0, 1.0))) * (1.0 if kstep is None else kstep[i - 1]); step = step + w_turn * (ang / turn_unit) ** 2 + w_jump * np.maximum(ang - jump_deg, 0.0) ** 2          # a flip (a block turning more than jump_deg between two samples) is dearer than any wish or a few degrees over a limit
        T = D[:, None] + w_step * step; back[i] = T.argmin(axis=0); D = T.min(axis=0) + C[i]
    j = int(D.argmin()); path = [j]
    for i in range(n - 1, 0, -1): j = int(back[i][j]); path.append(j)
    path.reverse(); return [tab[i][path[i]] for i in range(n)], float(D.min())
def solve_path(sk, goals, cost_fn, nphi=72, w_step=1.0, wrist_lim=(12.0, 8.0), rot_lim=(-90.0, 90.0), e_min=0.0, notes=None, twist_rng=None, margin=0.0, w_turn=0.0, w_lim=250.0, w_margin=20.0, jump_deg=12.0, w_jump=30.0, turn_unit=3.0, kstep=None, hangs=(0.0,), tol=0.0, w_soft=0.0):
    for g in goals: g['F0'] = g['F'].copy()
    tab, C = table(sk, goals, cost_fn, nphi, wrist_lim, rot_lim, e_min, notes=notes, twist_rng=twist_rng, margin=margin, w_lim=w_lim, w_margin=w_margin, hangs=hangs, tol=tol, w_soft=w_soft); return best_path(tab, C, w_step, w_turn, turn_unit, jump_deg, w_jump, kstep)
def pick_branch(r, rot_lim, prev_q):
    """the two shoulder answers are the same pose: of the equally good ones (excess within 0.05 deg) take the one nearest the last frame (no jump in the numbers)"""
    cands = [(sh_excess(b, rot_lim), b) for b in (tuple(r['q'][:3]), tuple(r['alt']))]; cmin = min(c for c, _ in cands)
    ok = [b for c, b in cands if c <= cmin + 0.05]
    if prev_q is not None and len(ok) > 1: return min(ok, key=lambda b: sum(abs(x - y) for x, y in zip(b, prev_q[:3])))
    return min(cands, key=lambda cb: cb[0])[1]
# ---------------------------------------------------------------- frames placed by MOTION (step 5): trapezoid with sine ramps, applied to the motion of the solved path, not to u
def trap(x, e=0.25):
    """trapezoid with straight ramps (constant acceleration, the smallest speed change from frame to frame for a given ramp length): speed 0 at both ends. Peak speed = 1 / (1 - e) of the mean."""
    x = min(1.0, max(0.0, x)); v = 1.0 / (1.0 - e)
    if x < e: return v * x * x / (2 * e)
    if x <= 1 - e: return v * (e / 2 + (x - e))
    return 1.0 - trap(1.0 - x, e)
def frame_s(fpr, tempo, e=0.25):
    """the place of every frame on the motion scale s (0 bottom .. 1 top), from the tempo [rest, up, hold, down, tail] (relative lengths): rest frames s = 0, hold frames s = 1"""
    rest, up, hold, down, tail = (list(tempo) + [0] * 5)[:5]; S = float(rest + up + hold + down + tail); a, b, c, d = rest / S, (rest + up) / S, (rest + up + hold) / S, (S - tail) / S; out = []
    for i in range(fpr):
        t = i / float(fpr)
        out.append(0.0 if (t <= a or t >= d) else trap((t - a) / (b - a), e) if t < b else 1.0 if t <= c else 1.0 - trap((t - c) / (d - c), e))
    return out
def path_motion(res, goals):
    """per fine step of the solved path: the biggest world turn of the three arm blocks (deg) and the fist travel (px)"""
    turn = np.array([max(geo(res[i][k], res[i + 1][k]) for k in ('Rs', 'Rfb', 'Rh')) for i in range(len(res) - 1)]); fist = np.array([float(np.linalg.norm(goals[i + 1]['F'] - goals[i]['F'])) for i in range(len(res) - 1)])
    return turn, fist
def retime(turn, fist, s_frames, turn_unit=18.0, fist_unit=8.0):
    """motion scale: each fine step counts max(turn / turn_unit, fist / fist_unit); returns for every frame the (fractional) index on the fine path"""
    m = np.maximum(turn / turn_unit, fist / fist_unit); cum = np.concatenate([[0.0], np.cumsum(m)]); tot = cum[-1]
    return [float(np.interp(s * tot, cum, np.arange(len(cum)))) for s in s_frames], tot
def _path_on(sk, goal_fn, grid, P, kstep):
    wl = tuple(P['wrist_lim']); rl = tuple(P.get('rot_lim', (-90.0, 90.0))); tw = tuple(P['twist_range']) if P.get('twist_range') else None; notes = []; goals = [goal_fn(u) for u in grid]
    for g in goals: g['wrist_lim'] = wl
    res, cost = solve_path(sk, goals, press_cost(P['cost']), P.get('nphi', 72), P.get('w_step', 1.0), wl, rl, P.get('e_min', 0.0), notes, tw, P.get('margin_deg', 0.0), P.get('w_turn', 0.0), P.get('w_lim', 250.0), P.get('w_margin', 20.0), P.get('jump_deg', 12.0), P.get('w_jump', 30.0), P.get('turn_unit', 3.0), kstep, tuple(P.get('hangs', [P.get('hang', 0.0)])), P.get('excess_free', 0.0), P.get('w_soft', 0.0))
    return res, goals, notes, cost
def _smooth(x, passes):
    """3 passes of 1-2-1, ends fixed: takes the 5 deg staircase of the swivel out of the path"""
    x = np.array(x, float)
    for _ in range(passes): x[1:-1] = 0.25 * x[:-2] + 0.5 * x[1:-1] + 0.25 * x[2:]
    return x
def solve_rep(sk, goal_fn, us, P):
    """the whole rep. goal_fn(u) -> dict(u, F, a, elev, prot, neck, hang); us = progress u of each frame when the lift does not re-time (step 4 way); P = family values (samples, nphi, wrist_lim, e_min, rot_lim, cost ...).
    P['retime'] (step 5): the frames are placed by the MOTION of the solved path: pass 1 solves the even grid, the frames are put at eased steps of the motion (trapezoid, sine ramps), pass 2 solves again on the even grid PLUS
    those frame positions (so every frame IS a path sample). The path samples of the unit steps are the same up and down. -> {'frames': [...], 'report': [...], 'path_cost', 'motion'}"""
    N = P.get('samples', 41); rl = tuple(P.get('rot_lim', (-90.0, 90.0))); even = [round(i / (N - 1.0), 6) for i in range(N)]; info = {}
    if P.get('retime'):                                  # T2: ONE solve on the even grid; the frames are read from a smooth continuous path (no second / third pass)
        res, goals, notes, cost = _path_on(sk, goal_fn, even, P, None); ue = np.array(even); sm = int(P.get('smooth_passes', 3)); sub = int(P.get('sub', 4)); e_min = P.get('e_min', 0.0); tw = tuple(P['twist_range']) if P.get('twist_range') else None; wl = tuple(P['wrist_lim'])
        phi = _smooth(np.unwrap([r['phi'] for r in res]), sm); hang = _smooth([r['hang'] for r in res], sm); pulls = np.array([float(np.linalg.norm(g['F0'] - g['F'])) for g in goals])
        def arm(u):
            g = goal_fn(float(u)); ph = float(np.interp(u, ue, phi)); r = arm_ik(sk, g['F'], g['a'], ph, g['elev'], g['prot'], hang=float(np.interp(u, ue, hang)), e_min=e_min); r['phi'] = ph; r['hang'] = float(np.interp(u, ue, hang))
            r['lim'], r['branch'] = limit_cost(r, wl, rl, tw, 0.0); g['F0'] = g['F']; return r, g
        uf = np.linspace(0.0, 1.0, (N - 1) * sub + 1); fine_r = [arm(u) for u in uf]; fine_br = []; prev = None
        for r, g in fine_r:
            br = pick_branch(r, rl, prev); q = r['q'].copy(); q[:3] = br; prev = q; fine_br.append(br)
        Rf = [fk.fk(sk, pose_of(r, g['neck'], br), limits='off') for (r, g), br in zip(fine_r, fine_br)]
        turn = np.array([max(geo(Rf[i]['parts'][k][:3, :3], Rf[i + 1]['parts'][k][:3, :3]) for k in ('upper_arm_L', 'forearm_L', 'hand_L')) for i in range(len(uf) - 1)]); fist = np.array([float(np.linalg.norm(Rf[i + 1]['fist']['L'] - Rf[i]['fist']['L'])) for i in range(len(uf) - 1)])
        cum = np.concatenate([[0.0], np.cumsum(np.maximum(turn / P.get('retime_turn', 18.0), fist / P.get('retime_fist', 8.0)))]); sfr = frame_s(P['fpr'], P['tempo'], P.get('ease', 0.25))
        us = [float(np.interp(s * cum[-1], cum, uf)) for s in sfr]; info['motion_total'] = float(cum[-1]); frames = []; prev = None; report = list(notes)
        for i, u in enumerate(us):
            r, g = arm(u); br = pick_branch(r, rl, prev); q = r['q'].copy(); q[:3] = br; prev = q; R = fk.fk_arm(sk, pose_of(r, g['neck'], br))
            frames.append({'t': i / len(us), 'u': u, 'q': {k: float(q[c]) for c, k in enumerate(['flex', 'abd', 'rot', 'elbow', 'twist', 'elev', 'prot'])}, 'neck': g['neck'], 'wrist': [float(r['wrist'][0]), float(r['wrist'][1])],
                           'fist': [float(v) for v in R['fist']['L']], 'fist_err': float(np.linalg.norm(R['fist']['L'] - g['F'])), 'pull_px': float(np.interp(u, ue, pulls)), 'lim_excess_deg': float(r['lim']), 'reach': float(r.get('reach', 0.0))})
        for what, key, thr in (('goal moved to the nearest reachable point', 'pull_px', 0.05), ('joint limit excess', 'lim_excess_deg', 0.05)):
            fr = [i for i, f in enumerate(frames) if f[key] > thr]
            if fr: report.append({'what': what, 'by': round(max(frames[i][key] for i in fr), 2), 'unit': 'px' if key == 'pull_px' else 'deg', 'frames': fr})
        fine = [pose_of(r, g['neck'], br) for (r, g), br in zip(fine_r, fine_br)]
        return {'frames': frames, 'report': report, 'path_cost': cost, 'motion': info, 'fine': fine, 'fine_u': [float(u) for u in uf]}
    if True:
        grid = sorted(set(even + [round(float(u), 6) for u in us])); kstep = None
        if P.get('frames_up'):                      # step 4 way: frames sit at smoothstep u, so a sample step costs the turn the FRAMES see there
            kstep = np.array([6.0 * ((grid[i] + grid[i + 1]) / 2) * (1 - (grid[i] + grid[i + 1]) / 2) / P['frames_up'] / (grid[i + 1] - grid[i]) for i in range(len(grid) - 1)])
        res, goals, notes, cost = _path_on(sk, goal_fn, grid, P, kstep)
    idx = {u: i for i, u in enumerate(grid)}; frames = []; prev = None; report = list(notes)
    for i, u in enumerate(us):
        j = idx[round(float(u), 6)]; r, g = res[j], goals[j]; br = pick_branch(r, rl, prev); r['branch'] = br; q = r['q'].copy(); q[:3] = br; prev = q
        R = fk.fk_arm(sk, pose_of(r, g['neck'], br)); pull = float(np.linalg.norm(g['F0'] - g['F']))
        frames.append({'t': i / len(us), 'u': u, 'q': {k: float(q[c]) for c, k in enumerate(['flex', 'abd', 'rot', 'elbow', 'twist', 'elev', 'prot'])}, 'neck': g['neck'], 'wrist': [float(r['wrist'][0]), float(r['wrist'][1])],
                       'fist': [float(v) for v in R['fist']['L']], 'fist_err': float(np.linalg.norm(R['fist']['L'] - g['F'])), 'pull_px': pull, 'lim_excess_deg': float(r['lim']), 'reach': float(r['reach'])})
    for what, key, thr in (('goal moved to the nearest reachable point', 'pull_px', 0.05), ('joint limit excess', 'lim_excess_deg', 0.05)):
        fr = [i for i, f in enumerate(frames) if f[key] > thr]
        if fr: report.append({'what': what, 'by': round(max(frames[i][key] for i in fr), 2), 'unit': 'px' if key == 'pull_px' else 'deg', 'frames': fr})
    fine = [pose_of(r, g['neck'], pick_branch(r, rl, None)) for r, g in zip(res, goals)]         # every path sample as a pose: the tests measure the gear against the head on these too
    return {'frames': frames, 'report': report, 'path_cost': cost, 'motion': info, 'fine': fine, 'fine_u': grid}
