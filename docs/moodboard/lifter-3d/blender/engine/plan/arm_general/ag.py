# plan/arm_general/ag.py: PROTOTYPE of round 6 (general hand paths + general timing). Scratch only: reads a snapshot of the engine (eng/), writes ag.json / prints a table. numpy only, no Blender.
# A lift says: gear, mover, from, to, still (and optional overrides). Everything else below is general.
#   python ag.py [lift ...] [--bodies M04,F00] [--eff 1.0]
from common import *
import time, copy
unit = ik.unit; smooth = solve.smooth
G = dict(gap=2.0, corner=7.0, e_min=8.0, soft_elbow=10.0, lock_behind=3.0, rise=6.0, prot_over=-3.0, head_through=8.0, plane_abd=25.0, elbow_full=135.0, hand_gap=0.10, pull_gap=0.13, band=0.2,
         wrist_carried=12.0, wrist_hanging=55.0, wrist_dev=30.0, hangs=(0.0, 0.15, 0.5, 1.0), db_rack_x=0.58, db_over_x=0.54, db_face_x=0.40, db_inner=17.8,
         width={'press': 1.17, 'elbow': 0.98, 'scapula': 0.98, 'shoulder_abduction': 0.90, 'shoulder_flexion': 0.98},
         lead_px=6.0, t_turn=18.0, t_fist=8.0, t_load=0.5, ecc=1.6, hold_from=0.5, hold_full=0.9, ease=0.25, lim_turn=25.0, lim_jump=0.55)
GEAR_R = {'bar': 1.8, 'bar_short': 1.8, 'dumbbell': 3.8}
LIFTS = {
 'press_bar':      dict(gear='bar', mover='press', frm='rack', to='overhead'),
 'press_db':       dict(gear='dumbbell', mover='press', frm='rack', to='overhead'),
 'upright_safe':   dict(gear='bar_short', mover='shoulder_abduction', frm='hang', to='lower_chest'),
 'upright_ref':    dict(gear='bar_short', mover='shoulder_abduction', frm='hang', to='sternum'),
 'curl_bar':       dict(gear='bar', mover='elbow', frm='hang', to='shoulder', still='upper_arm'),
 'curl_db':        dict(gear='dumbbell', mover='elbow', frm='hang', to='shoulder', still='upper_arm'),
 'hammer':         dict(gear='dumbbell', mover='elbow', frm='hang', to='shoulder', still='upper_arm', grip='neutral'),
 'raise':          dict(gear='dumbbell', mover='shoulder_abduction', frm='hang', to='side', still='elbow'),
 'front_raise':    dict(gear='dumbbell', mover='shoulder_flexion', frm='hang', to='front', still='elbow'),
 'shrug':          dict(gear='bar', mover='scapula', frm='hang', to='shrugged', still='arm'),
 'press_front_db': dict(gear='dumbbell', mover='press', frm='face', to='overhead'),
 'high_pull':      dict(gear='bar_short', mover='shoulder_abduction', frm='hang', to='chin'),
 'y_raise':        dict(gear='dumbbell', mover='shoulder_abduction', frm='hang', to='y', still='elbow'),
}
TODAY_KEY = {k: k for k in ('press_bar', 'press_db', 'upright_safe', 'upright_ref', 'curl_bar', 'curl_db', 'hammer', 'raise', 'front_raise', 'shrug')}
def grip_of(lift): return lift.get('grip') or ('under' if lift['mover'] == 'elbow' else 'over')
def width_of(sk, lift):
    """default bar width (sw units) from the body: where the fists hang naturally, times one factor per mover"""
    if 'width' in lift: return lift['width']
    J = sk['J']; hangw = 2.0 * (abs(float(J['wrist_L'][0])) + abs(float(fk.GRIP_OLD[0]))) / abs(float(J['shoulder_R'][0] - J['shoulder_L'][0])); return hangw * G['width'][lift['mover']]
AX = np.array([1.0, 0.0, 0.0])
def reach_z(sk, x, y, e, elev=0.0, prot=0.0, up=False, a=AX):
    S = sk['J']['shoulder_L'] + np.array([0.0, -prot, elev]); arm = 2.5 * 40.0; lo, hi = (float(S[2]), float(S[2]) + arm) if up else (float(S[2]), float(S[2]) - arm)
    for _ in range(40):
        mid = (lo + hi) / 2; sh = ik.arm_ik(sk, np.array([x, y, mid]), a, 0.0, elev, prot, e_min=e, iters=3)['short']; lo, hi = (lo, mid) if sh else (mid, hi)
    return lo
# ---------------------------------------------------------------- the fist path: shortest way from the start key to the end key that clears the body (lower hull in the side view, round corners)
def hull_path(P0, P1, cons, corner):
    """P0, P1 = (y, z). cons = [(y_c, z_c)]: the path must have y <= y_c at z_c. -> polyline (N, 2), parametrised by length"""
    pts = [tuple(P0)] + sorted([c for c in cons if min(P0[1], P1[1]) < c[1] < max(P0[1], P1[1])], key=lambda c: c[1]) + [tuple(P1)]; H = []
    for p in pts:                                               # lower hull in (z, y): keep the chain that turns toward +y only (most negative y envelope)
        while len(H) >= 2 and ((H[-1][1] - H[-2][1]) * (p[0] - H[-2][0]) - (H[-1][0] - H[-2][0]) * (p[1] - H[-2][1])) <= 0: H.pop()
        H.append(p)
    V = [np.array(h, float) for h in H]; out = [V[0]]
    for i in range(1, len(V) - 1):
        a, b, c = V[i - 1], V[i], V[i + 1]; la, lc = np.linalg.norm(a - b), np.linalg.norm(c - b); ca, cc = min(corner, 0.45 * la), min(corner, 0.45 * lc); p_, q_ = b + (a - b) / la * ca, b + (c - b) / lc * cc
        out += [out[-1] + (p_ - out[-1]) * t for t in np.linspace(0, 1, 20)[1:]] + [(1 - t) ** 2 * p_ + 2 * t * (1 - t) * b + t * t * q_ for t in np.linspace(0, 1, 20)[1:]]
    out += [out[-1] + (V[-1] - out[-1]) * t for t in np.linspace(0, 1, 30)[1:]]; return np.array(out), [tuple(h) for h in H]
# ---------------------------------------------------------------- general wishes of the arm on the path (one cost for every lift)
def gen_cost(g, r):
    f = unit(r['W'] - r['E']); ua = unit(r['E'] - r['S']); s = g['s']; c = 0.0
    if s > 0:                                                    # carried load: the elbow under the load (forearm vertical from the side, a small lean in from the front), elbow below the hand
        side = math.degrees(math.atan2(abs(f[1]), max(1e-6, f[2]))); front = math.degrees(math.asin(max(-1, min(1, f[0])))); cc = (1.0 if g['o'] < 0.4 else 0.35) * (side / 3.5) ** 2 + ((front - 10.0) / 12.0) ** 2
        if f[2] < 0.2: cc += 30.0 * (0.2 - f[2])
        c += s * cc
    if g.get('still') is not None: c += (math.degrees(math.acos(max(-1, min(1, float(ua @ g['still']))))) / 4.0) ** 2          # what the lift holds still stays where it was at the start
    elif s < 1 and g.get('plane') is not None:                   # hanging load: the upper arm works in the mover's plane (abduction = the scapular plane), on the outer side
        P = math.radians(g['plane']); n = np.array([math.sin(P), -math.cos(P), 0.0]); h = np.array([-math.cos(P), -math.sin(P), 0.0]); ax_ = unit(r['W'] - r['S']); t_ = float((r['E'] - r['S']) @ ax_); rho = math.sqrt(max(0.0, float((r['E'] - r['S']) @ (r['E'] - r['S'])) - t_ * t_)); ztop_ = float(r['S'][2]) + t_ * ax_[2] + rho * math.sqrt(max(0.0, 1 - ax_[2] ** 2)); c += (1 - s) * ((ztop_ - float(r['E'][2])) / G['lead_px']) ** 2; c += (1 - s) * ((math.degrees(math.asin(max(-1, min(1, float(ua @ n))))) / 8.0) ** 2 + (max(0.0, -math.degrees(math.asin(max(-1, min(1, float(ua @ h)))))) / 8.0) ** 2)
    return c + 0.02 * (r['q'][4] - g['tw_mid']) ** 2 / 100.0 + 0.5 * (r['wrist'][0] / (12.0 if s > 0.5 else 30.0)) ** 2
def rhythm(E): return G['rise'] * min(1.0, max(0.0, E - 30.0) / 120.0)
def plan_path(sk, L, lift):
    """-> goal_fn(u) for the lifts the arm search solves (handle on the line through the fists), info"""
    J = sk['J']; S = J['shoulder_L']; arm = L['arm']; gear = lift['gear']; rg = GEAR_R[gear]; bar = gear != 'dumbbell'; sw = L['sw']; grip = grip_of(lift); mover = lift['mover']
    hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); ztop = float(hb['z'][1]); chin_z = float(L['pts']['chin'][2]); cf, ff, sf = L['chest_front'], L['face_front'], L['shorts_front']
    a = AX if grip == 'over' else -AX; tw = (-80.0, 5.0) if grip == 'over' else (-5.0, 85.0); infl = 1.8 + G['gap']; floor = (float(hb['x'][1]) + G['db_inner'] + G['gap']) if (not bar and mover == 'press') else 0.0
    xf = 1.0 if 'width' in lift else lift.get('xfac', 1.0); w2 = width_of(sk, lift) / 2.0 * xf if bar else None; cb = sk['parts']['chest'].get('mesh_box', sk['parts']['chest']['box'])
    def xk(k): return -max((w2 if bar else xf * {'rack': G['db_rack_x'], 'overhead': G['db_over_x'], 'face': G['db_face_x']}.get(k, abs(float(S[0])) / sw)) * sw, floor)
    def keypt(k):
        x = xk(k)
        if k == 'hang': y = sf - max(G['hand_gap'] * arm, rg + G['gap']); return np.array([x, y, reach_z(sk, x, y, G['soft_elbow'], a=a)])
        if k == 'rack': return np.array([x, cf - rg - 0.1, float(L['pts']['collar'][2]) + rg + 2.0])
        if k == 'face': return np.array([x, min(ff, cf if chin_z - rg < float(cb['z'][1]) else ff) - rg - G['gap'], chin_z])
        if k == 'overhead': y = float(S[1]) - G['prot_over'] + G['lock_behind']; return np.array([x, y, reach_z(sk, x, y, G['e_min'], G['rise'], G['prot_over'], up=True, a=a)])
        if k == 'lower_chest': return np.array([x, cf - G['pull_gap'] * arm, float(L['pts']['lower_chest'][2]) + 0.06 * arm])
        if k == 'sternum': return np.array([x, cf - G['pull_gap'] * arm, float(L['pts']['sternum'][2])])
        if k == 'chin': return np.array([x, min(cf, ff) - G['hand_gap'] * arm, chin_z])
        raise KeyError(k)
    if False:          # a pull up the body: as close as the wrists allow (the narrowest grip whose top pose is inside the joint limits)
        w0 = w2
        for fac in np.arange(1.0, 1.6, 0.04):
            w2 = w0 * fac; Ft = keypt(lift['to']); best = 1e9
            for h_ in G['hangs']:
                B = ik.arm_ik_batch(sk, Ft, a, np.linspace(-math.pi, math.pi, 72, endpoint=False), 2.0, 0.0, hang=h_, e_min=G['e_min'])
                best = min([best] + [rep.limit_cost(ik.batch_entry(B, j), (G['wrist_hanging'], G['wrist_dev']), (-90.0, 90.0), tw, 3.0)[0] + (1e3 if B['short'][j] else 0) for j in range(72)])
            if best <= 0.0: break
    F0 = keypt(lift['frm']); info = {'grip': grip, 'width': 2 * w2 if bar else None, 'tw': tw}; still = lift.get('still')
    base = dict(a=a, tw_mid=-20.0 if grip == 'over' else 45.0, plane=G['plane_abd'] if mover == 'shoulder_abduction' else None)
    if still == 'arm':                                           # shrug: only the shoulder girdle moves
        def fist(u): return F0 + np.array([0.0, 0.0, G['rise'] * u]), G['rise'] * u
        geo_ = None
    elif still == 'upper_arm':                                   # curl with a bar: the fist swings about the elbow (the elbow stays where the hang pose puts it)
        r0 = min((ik.arm_ik(sk, F0, a, ph, e_min=G['e_min']) for ph in np.linspace(-math.pi, math.pi, 72, endpoint=False)), key=lambda r: abs(r['E'][1] - S[1]) + abs(r['E'][0] - S[0]) + (1e3 if r['short'] else 0)); E0 = r0['E']; e0 = r0['q'][3]; th1 = math.radians(G['elbow_full'] - e0)
        def clear_(t):
            p = E0 + fk.rx(-t) @ (F0 - E0); return all(not (float(b_['z'][0]) - rg < p[2] < float(b_['z'][1]) + rg) or p[1] + rg + 0.5 <= float(b_['y'][0]) for b_ in (cb, hb))
        while th1 > 1.0 and not clear_(th1): th1 -= math.radians(1.0)
        th1 *= lift.get('th_scale', 1.0)          # the curl ends where the gear meets the chest (or at the full bend)
        base['still'] = unit(E0 - r0['S']); info['E0'] = E0
        def fist(u): return E0 + fk.rx(-th1 * u) @ (F0 - E0), None
    elif still == 'elbow':                                       # straight-arm raise in front: the fist swings about the shoulder joint
        d0 = F0 - S; rad = float(np.linalg.norm(d0)); F1 = S + rad * unit(np.array([0.0, -math.sqrt(max(1e-9, rad * rad - (0.03 * arm) ** 2)), -0.03 * arm])); v0, v1 = unit(d0), unit(F1 - S); om = math.acos(float(v0 @ v1))
        def fist(u): return S + rad * (math.sin((1 - u) * om) * v0 + math.sin(u * om) * v1) / math.sin(om), None
    else:                                                        # free arm (press, row, pull): the shortest way that clears the body
        F1 = keypt(lift['to'])
        if mover == 'press':
            cons = [(ff - infl, float(hb['z'][0])), (ff - infl, ztop + infl)]
            if F0[2] + rg > float(hb['z'][0]): F0 = np.array([F0[0], min(F0[1], ff - infl), F0[2]])          # a key position is pushed out of the body like any other path point (thin bodies: the jaw is in front of the chest)
        else:
            K = G['hand_gap'] * arm; cons = []
            for p in ('pelvis', 'belly', 'chest'):
                b = sk['parts'][p].get('mesh_box', sk['parts'][p]['box']); cons += [(float(b['y'][0]) - K, float(b['z'][0])), (float(b['y'][0]) - K, float(b['z'][1]))]
        pts, H = hull_path((F0[1], F0[2]), (F1[1], F1[2]), cons, G['corner']); cum = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); info['hull'] = H; info['length'] = float(cum[-1])
        def fist(u):
            s_ = min(1.0, max(0.0, u)) * cum[-1]; return np.array([F0[0] + (F1[0] - F0[0]) * u if not bar else F0[0], float(np.interp(s_, cum, pts[:, 0])), float(np.interp(s_, cum, pts[:, 1]))]), None
        if not bar and floor: fist_ = fist; fist = lambda u: ((lambda F, e: (np.array([-max(abs(F[0]), floor), F[1], F[2]]), e))(*fist_(u)))
    zc = ztop + infl; zend = fist(1.0)[0][2]; za = chin_z; zb = ztop + 2 * infl
    def goal_fn(u, elev_fn=None):
        F, ev = fist(u); zF = float(F[2]); s = smooth((zF - float(S[2])) / (G['band'] * arm)); o = max(0.0, min(1.0, (zF - zc) / (zend - zc))) if zend > zc + 1 else 0.0
        guess = G['rise'] * smooth((zF - za) / (zb - za)); elev = ev if ev is not None else (s * guess + (1 - s) * (elev_fn(u) if elev_fn else 0.0))
        if still == 'elbow' and elev_fn: F = F + np.array([0.0, 0.0, elev])          # a straight-arm swing rides on the shoulder joint where it is (risen by the rhythm)
        wf = G['wrist_hanging'] + (G['wrist_carried'] - G['wrist_hanging']) * s
        return dict(base, u=float(u), F=F, elev=float(elev), prot=G['prot_over'] * smooth(o), neck=G['head_through'] * smooth((o - 0.5) / 0.5), s=s, o=o, wrist_lim=(wf, G['wrist_dev']))
    return goal_fn, info
def dp(sk, goal_fn, tw, elev_fn=None):
    N = 41; even = np.linspace(0, 1, N); goals = [goal_fn(u, elev_fn) for u in even]; notes = []
    res, cost = rep.solve_path(sk, goals, gen_cost, nphi=72, w_step=1.0, wrist_lim=(12.0, 30.0), rot_lim=(-90.0, 90.0), e_min=G['e_min'], notes=notes, twist_rng=tw, margin=3.0, w_turn=1.5, w_lim=40000.0, w_margin=20.0, jump_deg=12.0, w_jump=30.0, turn_unit=6.0, hangs=G['hangs'], tol=2.0, w_soft=1000.0)
    return even, goals, res, notes
def feasible(sk, goal_fn, tw):
    worst = 0.0
    for u in (0.0, 0.25, 0.5, 0.75, 1.0):
        g = goal_fn(u); best = 1e9
        for h_ in G['hangs']:
            B = ik.arm_ik_batch(sk, g['F'], g['a'], np.linspace(-math.pi, math.pi, 72, endpoint=False), g['elev'], g['prot'], hang=h_, e_min=G['e_min'])
            best = min([best] + [rep.limit_cost(ik.batch_entry(B, j), g['wrist_lim'], (-90.0, 90.0), tw, 3.0)[0] + (1e3 if B['short'][j] else 0) for j in range(72)])
        worst = max(worst, best)
    return worst
def solve_dp(sk, L, lift):
    tried = []
    for fac in np.arange(1.0, 1.61, 0.04):                       # hands as close as the default says, wider only as far as the joint limits need (reported)
        goal_fn, info = plan_path(sk, L, dict(lift, xfac=float(fac))); ex_ = feasible(sk, goal_fn, info['tw']); tried.append((ex_, float(fac)))
        if ex_ <= 0.0: break
    fac = min(f_ for e_, f_ in tried if e_ <= min(t[0] for t in tried) + 0.25); goal_fn, info = plan_path(sk, L, dict(lift, xfac=fac)); info['xfac'] = fac; info['feas_excess'] = min(t[0] for t in tried)
    if lift.get('still') == 'upper_arm':                          # the path ends at the last point inside the joint limits (the full bend, the chest, or a limit: whichever comes first)
        for sc in np.arange(1.0, 0.6, -0.03):
            goal_fn, info2 = plan_path(sk, L, dict(lift, xfac=fac, th_scale=float(sc))); info2.update(xfac=fac, th_scale=float(sc), feas_excess=info['feas_excess'])
            if feasible(sk, goal_fn, info2['tw']) <= 0.0: break
        info = info2
    tw = info['tw']; even, goals, res, notes = dp(sk, goal_fn, tw); elev_fn = None
    if lift['mover'] != 'scapula' and max(g['s'] for g in goals) < 1.0 or lift.get('still') == 'elbow':          # hanging loads: the shoulder girdle follows the upper arm (rhythm), second pass
        E = rep._smooth([rhythm(math.degrees(math.acos(max(-1, min(1, float(-unit(r['E'] - r['S'])[2])))))) for r in res], 3); elev_fn = lambda u: float(np.interp(u, even, E))
        if max(E) > 0.2: even, goals, res, notes = dp(sk, goal_fn, tw, elev_fn)
    phi = rep._smooth(np.unwrap([r['phi'] for r in res]), 3); hang = rep._smooth([r['hang'] for r in res], 3); pulls = [float(np.linalg.norm(g['F0'] - g['F'])) for g in goals]
    def at(u, prev=None):
        g = goal_fn(float(u), elev_fn); r = ik.arm_ik(sk, g['F'], g['a'], float(np.interp(u, even, phi)), g['elev'], g['prot'], hang=float(np.interp(u, even, hang)), e_min=G['e_min'])
        lim, _ = rep.limit_cost(r, g['wrist_lim'], (-90.0, 90.0), tw, 0.0); br = rep.pick_branch(r, (-90.0, 90.0), prev); q = r['q'].copy(); q[:3] = br
        return {'u': float(u), 'q': {k: float(q[c]) for c, k in enumerate(IDX)}, 'neck': g['neck'], 'wrist': [float(r['wrist'][0]), float(r['wrist'][1])], 'goal': [float(v) for v in g['F']], 'lim': float(lim), 'short': bool(r['short'])}
    info.update(pull=max(pulls), notes=len(notes), wrist_lim=max(g['wrist_lim'][0] for g in goals)); return at, info
# ---------------------------------------------------------------- lifts whose still parts leave ONE joint: sweep that joint, the path is the arc it draws (free dumbbells, handle rule 'forearm')
def solve_sweep(sk, L, lift):
    grip = grip_of(lift); mover = lift['mover']; p1 = {'under': 80.0, 'neutral': 0.0, 'over': 0.0}[grip]; gaps = lambda R: min(rest_gap(sk, R, 'dumbbell', p) for p in ('thigh', 'pelvis'))
    def R_of(q): return fk.fk(sk, solve.arm_pose(q), limits='off')
    if mover == 'elbow':
        a0 = next((a for a in np.arange(3.0, 40.0, 0.5) if gaps(R_of([0, a, 0, G['soft_elbow'], 0, 0, 0])) >= 1.0), 40.0)
        e1 = next((e for e in np.arange(G['elbow_full'], 60.0, -1.0) if min(checks.gear_gap(sk, [R_of([0, a0, 0, e, p1, 0, 0])], 'dumbbell', p)[0] for p in ('chest', 'head')) >= 0.5), 60.0)
        def mk(us_): return lambda u: [0.0, a0, 0.0, G['soft_elbow'] + (e1 - G['soft_elbow']) * u, p1 * smooth((u - us_) / (1 - us_)), 0.0, 0.0]
        qf = mk(0.0)
        for us_ in (0.0, 0.1, 0.2, 0.3, 0.4, 0.5):                # the dumbbell turns palm-up over the whole rise, later only if a plate would touch the body
            qf = mk(us_)
            if min(min(gaps(R), checks.gear_gap(sk, [R], 'dumbbell', 'chest')[0], rest_gap(sk, R, 'dumbbell', 'belly')) for R in (R_of(qf(u)) for u in np.linspace(0, 1, 21))) >= 0.0: break
        info = {'abd0': float(a0), 'e1': float(e1), 'twist_from': us_}
    else:
        P = G['plane_abd'] if lift['to'] != 'y' else 30.0; dirq = lambda E: (lambda f, a: [f, a, 0.0, G['soft_elbow'], 0.0, rhythm(E), 0.0])(*solve.dir_to_angles(E, P))
        E0 = next((E for E in np.arange(3.0, 40.0, 0.5) if gaps(R_of(dirq(E))) >= 1.0), 40.0)
        if lift['to'] == 'y': E1 = 140.0
        else:
            lo, hi = 20.0, 120.0
            for _ in range(40):
                mid = (lo + hi) / 2; z = R_of(dirq(mid))['fist']['L'][2]; lo, hi = (mid, hi) if z < sk['J']['shoulder_L'][2] - 0.03 * L['arm'] else (lo, mid)
            E1 = lo
        qf = lambda u: dirq(E0 + (E1 - E0) * u); info = {'E0': float(E0), 'E1': float(E1)}
    def at(u, prev=None):
        q = qf(float(u)); return {'u': float(u), 'q': {k: float(q[c]) for c, k in enumerate(IDX)}, 'neck': 0.0, 'wrist': [0.0, 0.0], 'goal': None, 'lim': 0.0, 'short': False}
    info.update(grip=grip, width=None, pull=0.0, notes=0, wrist_lim=12.0); return at, info
# ---------------------------------------------------------------- general timing: frames from the path, the load and the prime mover
def lever(sk, R, mover, L):
    j = R['joints']; F = R['fist']['L']; h = lambda P: float(np.hypot(F[0] - P[0], F[1] - P[1])); g = abs(float(fk.GRIP_OLD[2]))
    if mover == 'scapula': return 1.0
    if mover == 'elbow': return min(1.0, h(j['elbow_L']) / (L['FL'] + g))
    if mover == 'press': return min(1.0, max(h(j['shoulder_L']) / (L['arm'] + g), h(j['elbow_L']) / (L['FL'] + g)))
    return min(1.0, h(j['shoulder_L']) / (L['arm'] + g))
FREE = False
def poses_of(frames): return [solve.track_pose(f) for f in frames]
def time_it(sk, L, at, mover, eff=1.0, fpr=24, n_up0=None, iso=True):
    uf = np.linspace(0, 1, 161); fine = []; prev = None
    for u in uf: f = at(u, prev); prev = [f['q'][k] for k in IDX]; fine.append(f)
    Rf = [fk.fk(sk, p, limits='off') for p in poses_of(fine)]; n = len(uf)
    turn = np.array([max(geo(Rf[i]['parts'][k][:3, :3], Rf[i + 1]['parts'][k][:3, :3]) for k in ('upper_arm_L', 'forearm_L', 'hand_L')) for i in range(n - 1)]); fist = np.array([float(np.linalg.norm(Rf[i + 1]['fist']['L'] - Rf[i]['fist']['L'])) for i in range(n - 1)])
    lv = np.array([lever(sk, R, mover, L) for R in Rf]); lm = (lv[1:] + lv[:-1]) / 2; cum = np.concatenate([[0.0], np.cumsum(np.maximum(turn / G['t_turn'], fist / G['t_fist']) * (1.0 + G['t_load'] * eff * lm))])
    top = float(lv[-1]); hold = 0 if (not iso or top < G['hold_from']) else (1 if top < G['hold_full'] else 2); lim_f = min(0.25 * L['arm'], 10.0); best = None
    hold0 = hold; cands = [(fpr, n, hold) for n in range(int(round((fpr - hold) / (1 + G['ecc']))), fpr // 2 + 1)]
    if FREE: cands = [(N, int(round((N - int(round(hold0 * N / 24.0))) / (1 + G['ecc']))), int(round(hold0 * N / 24.0))) for N in range(13, 97)]          # the frame count is an OUTPUT: the fewest frames with rise : fall = 1 : ecc inside the step limits
    for fpr, n_up, hold in cands:
        sfr = rep.frame_s(fpr, [0, n_up, hold, fpr - n_up - hold, 0], G['ease']); us = [float(np.interp(s * cum[-1], cum, uf)) for s in sfr]; frames = []; prev = None
        for u in us: f = at(u, prev); prev = [f['q'][k] for k in IDX]; frames.append(f)
        Rs = [fk.fk(sk, p, limits='off') for p in poses_of(frames)]; m = metrics(sk, Rs); best = (frames, Rs, m, n_up)
        if m['turn'] <= G['lim_turn'] and m['fist'] <= lim_f and (m['jump'] <= G['lim_jump'] or m['turn'] < 2.0): break
    frames, Rs, m, n_up = best
    return frames, Rs, dict(m, fpr=fpr, n_up=n_up, hold=hold, down=fpr - n_up - hold, lever_top=top, lever_max=float(lv.max()), lever_at=float(uf[int(lv.argmax())])), fine, Rf
def run(lid, b, eff=1.0):
    sk = skel(b); L = solve.landmarks(sk); lift = LIFTS[lid]; t0 = time.time(); sweep = lift['gear'] == 'dumbbell' and lift.get('still') in ('upper_arm', 'elbow') and lift['mover'] != 'shoulder_flexion'
    at, info = (solve_sweep if sweep else solve_dp)(sk, L, lift); frames, Rs, m, fine, Rf = time_it(sk, L, at, lift['mover'], eff, iso=bool(lift.get('still'))); gt = lift['gear']; poses = poses_of(frames)
    wl = ((-info['wrist_lim'], info['wrist_lim']), (-20.0, 30.0)); _, exc, items = checks.limit_excess(poses, wl); top = max(range(len(frames)), key=lambda i: frames[i]['u'])
    out = dict(m, secs=time.time() - t0, excess=exc, items=items[:3], head=min(checks.gear_gap(sk, Rs, gt, 'head')[0], checks.gear_gap(sk, Rf, gt, 'head')[0]), chest=checks.gear_gap(sk, Rs, gt, 'chest')[0], legs=min(min(rest_gap(sk, R, gt, p) for p in ('thigh', 'pelvis')) for R in Rs),
               fist_err=max((float(np.linalg.norm(R['fist']['L'] - np.array(f['goal']))) for R, f in zip(Rs, frames) if f['goal'] is not None), default=0.0), pull=info['pull'], grip=info['grip'], width=info.get('width'),
               elbow_top=frames[top]['q']['elbow'], elbow_over_fist=float(Rs[top]['joints']['elbow_L'][2] - Rs[top]['fist']['L'][2]), twist_top=frames[top]['q']['twist'], wrist_top=frames[top]['wrist'], elev_top=frames[top]['q']['elev'])
    if sweep: out['grip_err'] = 0.0
    else: out['grip_err'] = checks.grip_check(Rs, 'bar_axis')['max_deg']
    out['info'] = {k: (v if not isinstance(v, np.ndarray) else v.tolist()) for k, v in info.items() if k not in ('tw',)}
    return out, frames, [R['fist']['L'].tolist() for R in Rf]
if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if not a.startswith('--')]; bodies = BODIES; eff = 1.0; tag = ''
    for a in sys.argv[1:]:
        if a.startswith('--set='):
            k_, v_ = a[6:].split('='); tag += '_' + k_ + v_
            for l_ in LIFTS.values(): l_[k_] = float(v_) if v_.replace('.', '').isdigit() else v_
        if a == '--free': FREE = True; tag += '_free'
        if a.startswith('--g='): k_, v_ = a[4:].split('='); G[k_] = float(v_); tag += '_' + k_ + v_
        if a.startswith('--bodies='): bodies = a.split('=')[1].split(',')
        if a.startswith('--eff='): eff = float(a.split('=')[1]); tag = '_eff' + a.split('=')[1]
    today = json.load(open(os.path.join(HERE, 'today.json'))) if os.path.exists(os.path.join(HERE, 'today.json')) else {}
    fn = os.path.join(HERE, 'ag%s.json' % tag); OUT = json.load(open(fn)) if os.path.exists(fn) else {}
    for lid in (args or list(LIFTS)):
        for b in bodies:
            try: o, frames, finef = run(lid, b, eff)
            except Exception as e:
                import traceback; traceback.print_exc(); print(lid, b, 'CRASH', e, flush=True); continue
            sk = skel(b); t = today.get(lid + '|' + b); cmp_ = ''
            if t:
                Rt = [fk.fk(sk, p, limits='off') for p in poses_of(t['frames'])]; mt = metrics(sk, Rt); P = np.array(finef); d = max(float(np.linalg.norm(P - R['fist']['L'], axis=1).min()) for R in Rt); it = max(range(len(t['frames'])), key=lambda i: t['frames'][i]['u'])
                o['today'] = dict(mt, elbow_over_fist=float(Rt[it]['joints']['elbow_L'][2] - Rt[it]['fist']['L'][2]), grip_err=checks.grip_check(Rt, 'bar_axis')['max_deg'], head=checks.gear_gap(sk, Rt, LIFTS[lid]['gear'], 'head')[0], legs=min(min(rest_gap(sk, R, LIFTS[lid]['gear'], p) for p in ('thigh', 'pelvis')) for R in Rt), excess=checks.limit_excess(poses_of(t['frames']))[1]); o['path_diff'] = d; o['top_diff'] = float(np.linalg.norm(P[-1] - Rt[it]['fist']['L'])); o['bottom_diff'] = float(np.linalg.norm(P[0] - Rt[0]['fist']['L']))
                cmp_ = '| today %5.1f %5.2f %.2f head %5.2f legs %5.2f exc %4.1f | path diff %4.1f (bottom %4.1f top %4.1f)' % (mt['turn'], mt['fist'], mt['jump'], o['today']['head'], o['today']['legs'], o['today']['excess'], d, o['bottom_diff'], o['top_diff'])
            OUT[lid + '|' + b] = dict(o, frames=frames)
            print('%-14s %s turn %5.1f fist %5.2f jump %.2f | N %d' % (lid, b, o['turn'], o['fist'], o['jump'], o['fpr']), end=' '); print('%-14s %s turn %5.1f fist %5.2f jump %.2f | up %2d hold %d down %2d | exc %4.1f head %5.2f chest %5.2f legs %5.2f grip %4.1f err %.0e pull %.1f | el top %5.1f el-fist %+5.1f lever top %.2f %s| %.1fs' % (
                lid, b, o['turn'], o['fist'], o['jump'], o['n_up'], o['hold'], o['down'], o['excess'], o['head'], o['chest'], o['legs'], o['grip_err'], o['fist_err'], o['pull'], o['elbow_top'], o['elbow_over_fist'], o['lever_top'], cmp_, o['secs']), flush=True)
            if o['items']: print('      limit items', o['items'], flush=True)
    json.dump(OUT, open(fn, 'w'), default=float)
