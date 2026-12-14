# engine/arm.py (round 6, DIAGNOSIS "Arm rules"): the general hand-path rules. numpy only. The numbers are in families.json _arm (each with its why), the key-position table in _keys.
# A1: key_point (H1), derived_width (section 5: the grips the joints decide).  A2: plan_path (H2, H3, H6, H8).  Later steps add the cost (A3), the curve (A4), the sweeps (A8).
# Frame: X right (L = -X), Y back (face -Y), Z up, art px. The L fist is solved, the R hand mirrors.
import json, math, os, copy
import numpy as np
import fk, ik, rep
import solve

HERE = os.path.dirname(os.path.abspath(__file__))
G = {k: (tuple(v) if isinstance(v, list) else v) for k, v in solve.FAMILY_RULES['_arm'].items() if not k.startswith('_')}
GEAR_R = {'bar': 1.8, 'bar_short': 1.8, 'dumbbell': 3.8}
AX = np.array([1.0, 0.0, 0.0])
PH = np.linspace(-math.pi, math.pi, 72, endpoint=False)
smooth = solve.smooth; unit = ik.unit
def over(v, lo, hi): return max(0.0, lo - v, v - hi)
def grip_of(lift): return lift.get('grip') or ('under' if lift['mover'] == 'elbow' else 'over')
def axis_of(grip): return AX if grip != 'under' else -AX
def twist_range(grip): return (-80.0, 5.0) if grip == 'over' else (-5.0, 85.0)     # H5: forearm twist range by the palm side (neutral: the middle of both)
def box(sk, part): return sk['parts'][part].get('mesh_box', sk['parts'][part]['box'])

def reach_z(sk, x, y, e, elev=0.0, prot=0.0, up=False, a=AX):
    """the highest (up) / lowest fist z at (x, y) the arm reaches with e deg left in the elbow"""
    S = sk['J']['shoulder_L'] + np.array([0.0, -prot, elev]); arm = 2.5 * 40.0; lo, hi = (float(S[2]), float(S[2]) + arm) if up else (float(S[2]), float(S[2]) - arm)
    for _ in range(40):
        mid = (lo + hi) / 2; sh = ik.arm_ik(sk, np.array([x, y, mid]), a, 0.0, elev, prot, e_min=e, iters=3)['short']; lo, hi = (lo, mid) if sh else (mid, hi)
    return lo

# ---------------------------------------------------------------- H1 key positions
def key_point(sk, L, name, gear, grip, x, width=None):
    """a fist point of the L hand (x = its X, negative; a bar: -width/2 x sw). name: hang, rack, face, overhead, lower_chest, sternum, chin, side, front, y, shrugged (the shoulder-block states are returned too: -> (F, elev, prot))."""
    S = sk['J']['shoulder_L']; arm = L['arm']; rg = GEAR_R[gear]; cf, ff, sf = L['chest_front'], L['face_front'], L['shorts_front']; a = axis_of(grip); hb = box(sk, 'head'); cb = box(sk, 'chest'); chin_z = float(L['pts']['chin'][2])
    if name == 'hang':
        y = sf - max(G['hand_gap'] * arm, rg + G['gap']); return np.array([x, y, reach_z(sk, x, y, G['soft_elbow'], a=a)]), 0.0, 0.0
    if name == 'shrugged':
        F = key_point(sk, L, 'hang', gear, grip, x)[0]; return F + np.array([0.0, 0.0, G['rise']]), G['rise'], 0.0
    if name == 'rack':
        F = np.array([x, cf - rg - 0.1, float(L['pts']['collar'][2]) + rg + 2.0])
        if F[2] + rg > float(hb['z'][0]): F[1] = min(F[1], ff - (1.8 + G['gap']))          # a key position is pushed out of the body like any path point (thin bodies: the jaw is in front of the chest)
        return F, 0.0, 0.0
    if name == 'face': return np.array([x, min(ff, cf if chin_z - rg < float(cb['z'][1]) else ff) - rg - G['gap'], chin_z]), 0.0, 0.0
    if name == 'overhead':
        y = float(S[1]) - G['prot_over'] + G['lock_behind']; return np.array([x, y, reach_z(sk, x, y, G['e_min'], G['rise'], G['prot_over'], up=True, a=a)]), G['rise'], G['prot_over']
    if name == 'lower_chest': return np.array([x, cf - G['pull_gap'] * arm, float(L['pts']['lower_chest'][2]) + 0.06 * arm]), 0.0, 0.0
    if name == 'sternum': return np.array([x, cf - G['pull_gap'] * arm, float(L['pts']['sternum'][2])]), 0.0, 0.0
    if name == 'chin': return np.array([x, min(cf, ff) - G['hand_gap'] * arm, chin_z]), 0.0, 0.0
    rad = float(np.linalg.norm(key_point(sk, L, 'hang', gear, grip, x)[0] - S))          # the straight arm with the hand on it
    P = math.radians(G['plane_abd']); h = np.array([-math.cos(P), -math.sin(P), 0.0])
    if name == 'side': return S + rad * h, 0.0, 0.0
    if name == 'front': return S + rad * np.array([0.0, -1.0, 0.0]), 0.0, 0.0
    if name == 'y': E = math.radians(140.0); return S + rad * (math.sin(E) * h + math.cos(E) * -np.array([0.0, 0.0, 1.0])), 0.0, 0.0
    raise KeyError(name)

# ---------------------------------------------------------------- the joints' verdict on a hand state (the scans of section 5)
def states(sk, F, a, elev, prot, tw, wflex, margin=None):
    """every arm state (4 hand-hang values x 72 swivel angles) that reaches F, with its limit excess split by joint: r['parts'], r['exc']"""
    M = G['limit_margin'] if margin is None else margin; out = []
    for h_ in G['hangs']:
        B = ik.arm_ik_batch(sk, F, a, PH, elev, prot, hang=h_, e_min=G['e_min'])
        for j in range(72):
            if B['short'][j]: continue
            r = ik.batch_entry(B, j); sh = min(rep.sh_excess(br, (-90.0 + M, 90.0 - M)) for br in (tuple(r['q'][:3]), r['alt']))
            r['parts'] = dict(shoulder=sh, elbow=over(r['q'][3], 0, 150), twist=over(r['q'][4], tw[0] + M, tw[1] - M), wflex=over(r['wrist'][0], -wflex + M, wflex - M), wdev=over(r['wrist'][1], G['wrist_dev_range'][0] + M, G['wrist_dev_range'][1] - M)); r['exc'] = sum(r['parts'].values()); out.append(r)
    return out

def curl_arc(sk, L, F0, a, gear, th_scale=1.0):
    """the fist of a curl with the upper arm still swings about the elbow of the hang pose. -> E0 (elbow), still direction, th1 (rad, the swing to the full bend or to where the gear meets the chest / head), the hang pose"""
    rg = GEAR_R[gear]; cb, hb = box(sk, 'chest'), box(sk, 'head'); S = sk['J']['shoulder_L']
    r0 = min((ik.arm_ik(sk, F0, a, ph, e_min=G['e_min']) for ph in PH), key=lambda r: abs(r['E'][1] - S[1]) + abs(r['E'][0] - S[0]) + (1e3 if r['short'] else 0)); E0 = r0['E']; e0 = r0['q'][3]; th1 = math.radians(G['elbow_full'] - e0)
    def clear_(t):
        p = E0 + fk.rx(-t) @ (F0 - E0); return all(not (float(b_['z'][0]) - rg < p[2] < float(b_['z'][1]) + rg) or p[1] + rg + 0.5 <= float(b_['y'][0]) for b_ in (cb, hb))
    while th1 > 1.0 and not clear_(th1): th1 -= math.radians(1.0)
    return E0, unit(E0 - r0['S']), th1 * th_scale, r0

def _best_curl(sk, L, w, gear, grip, tol):
    """largest elbow bend of a bar curl at full grip width w (sw) with the hands ON the bar, upper arm within tol deg of still, inside every limit: -> (elbow, twist, wrist sideways, u, why it stopped)"""
    x = -w / 2.0 * L['sw']; a = axis_of(grip); F0 = key_point(sk, L, 'hang', gear, grip, x)[0]; E0, still, th1, r0 = curl_arc(sk, L, F0, a, gear); best = None; why = 'path end (chest)'; tw = twist_range(grip)
    for u in np.linspace(0, 1, 51):
        F = E0 + fk.rx(-th1 * float(u)) @ (F0 - E0); st = [r for r in states(sk, F, a, 0.0, 0.0, tw, G['wrist_hanging']) if math.degrees(math.acos(max(-1, min(1, float(unit(r['E'] - r['S']) @ still))))) <= tol]; ok = [r for r in st if r['exc'] <= 0]
        if not ok: why = 'unreachable' if not st else '+'.join('%s %.0f' % (k, v) for k, v in min(st, key=lambda r: r['exc'])['parts'].items() if v > 0); break
        r = min(ok, key=lambda r: abs(r['wrist'][1])); best = (float(r['q'][3]), float(r['q'][4]), float(r['wrist'][1]), float(u))
    return best, why

def _best_row(sk, L, w, gear, grip, step=2.0):
    """highest elbow (never above the shoulder joint, never under the fist) any bar height on the body front allows at full grip width w (sw), elbow near the scapular plane, inside every limit.
    -> (elbow vs shoulder joint px, bar z vs shoulder px, elbow over the fist px, elbow bend, wrist sideways, bar z) or (None, why: the joint that stops it)"""
    S = sk['J']['shoulder_L']; arm = L['arm']; x = -w / 2.0 * L['sw']; a = axis_of(grip); cb, bb = box(sk, 'chest'), box(sk, 'belly'); elev = 3.0; zsh = float(S[2]) + elev; P = math.radians(G['plane_abd']); n = np.array([math.sin(P), -math.cos(P), 0.0]); hit = None; why = {}
    for z in np.arange(float(S[2]) + 2.0, float(S[2]) - 30.0, -step):
        front = float(cb['y'][0]) if z >= float(cb['z'][0]) else float(bb['y'][0]); F = np.array([x, front - G['pull_gap'] * arm, z]); st = states(sk, F, a, elev, 0.0, twist_range(grip), G['wrist_hanging'])
        geo_ = [r for r in st if abs(math.degrees(math.asin(max(-1, min(1, float(unit(r['E'] - r['S']) @ n)))))) <= G['plane_tol'] and r['E'][0] < S[0] and r['E'][2] <= zsh + 1.0 and r['E'][2] >= z]; ok = [r for r in geo_ if r['exc'] <= 0]
        if geo_ and not ok and not why: why = {k: v for k, v in min(geo_, key=lambda r: r['exc'])['parts'].items() if v > 0}
        if ok:
            r = max(ok, key=lambda r: r['E'][2]); c = (float(r['E'][2] - zsh), float(z - zsh), float(r['E'][2] - z), float(r['q'][3]), float(r['wrist'][1]), float(z))
            if hit is None or c[0] > hit[0] + 0.25: hit = c
    return hit, why

import hashlib
_CACHE = {}; CACHE_FILE = os.path.join(HERE, 'plan', 'runs', 'arm_cache.json')      # derived grips cached per body fingerprint (skeleton joints + boxes + the _arm numbers): the scans cost about a minute per body
def _fp(sk):
    h = hashlib.md5(); h.update(json.dumps({k: [round(float(x), 3) for x in v] for k, v in sorted(sk['J'].items())}, sort_keys=True).encode()); h.update(json.dumps({p: {a: [float(x) for x in v] for a, v in box(sk, p).items()} for p in ('chest', 'belly', 'head', 'pelvis')}, sort_keys=True).encode()); h.update(json.dumps(solve.FAMILY_RULES['_arm'], sort_keys=True).encode()); return h.hexdigest()[:12]
def _disk(): return json.load(open(CACHE_FILE)) if os.path.exists(CACHE_FILE) else {}
def derived_width(sk, L, lift, tol=None, trace=None):
    """the grip width (hand centre to hand centre, in shoulder widths) the joints decide (DIAGNOSIS section 5), or None (no bar / free dumbbells: spacing is a key-position rule).
    curl (elbow, bar): the widest grip at which the whole bend is inside the joints with the upper arm still. row / pull (shoulder_abduction, to elbows_level): the narrowest grip at which the elbow reaches shoulder height
    (scan on to grip_row_max; when no grip gets there: the widest tried, and trace['stop'] names the joint that stops it). press: the grip at which the forearm is vertical from the front at the rack. shrug: where the fists hang."""
    gear, mover, grip = lift['gear'], lift['mover'], grip_of(lift); key = (sk['id'], gear, mover, grip, lift.get('to'))
    dk = '%s|%s|%s|%s|%s|%s' % (sk['id'], _fp(sk), gear, mover, grip, lift.get('to'))
    if key in _CACHE:
        out = _CACHE[key]
        if trace is not None: trace.update(out[1])
        return out[0]
    dsk = _disk()
    if dk in dsk:
        _CACHE[key] = (dsk[dk]['w'], dsk[dk]['info'])
        if trace is not None: trace.update(dsk[dk]['info'])
        return dsk[dk]['w']
    info = {}; st_ = G['grip_step']; tol = G['curl_still_tol'] if tol is None else tol
    if gear == 'dumbbell' and mover != 'press' or gear == 'dumbbell': w = None
    elif mover == 'elbow':
        rows = [(float(w_), _best_curl(sk, L, float(w_), gear, grip, tol)) for w_ in np.arange(0.60, 1.21, st_)]; topE = max(round(b[0]) for _, (b, _w) in rows if b); w = max(w_ for w_, (b, _w) in rows if b and round(b[0]) >= topE - 0.5); info['rows'] = [(w_, (round(b[0]) if b else None), why) for w_, (b, why) in rows]; info['elbow'] = topE
    elif mover == 'shoulder_abduction':
        rows = {}
        for w_ in np.arange(0.90, G['grip_row_max'] + 1e-9, 0.1): rows[round(float(w_), 3)] = _best_row(sk, L, float(w_), gear, grip, 2.0)
        good = {k: h for k, (h, why) in rows.items() if h}; top = max(h[0] for h in good.values()) if good else None
        if good:
            k0 = min(k for k, h in good.items() if h[0] >= top - 1.0)
            for w_ in np.arange(max(0.9, k0 - 0.1) + st_, k0 + 1e-9, st_): rows[round(float(w_), 3)] = _best_row(sk, L, float(w_), gear, grip, 1.0)
            good = {k: h for k, (h, why) in rows.items() if h}; top = max(h[0] for h in good.values()); w = min(k for k, h in good.items() if h[0] >= top - 1.0); info['elbow_vs_shoulder'] = round(good[w][0], 2); info['bar_under_shoulder'] = round(-good[w][1], 1)
        else: w = float(G['grip_row_max'])
        stop = {}
        if top is None or top < -0.5: stop = next((why for k, (h, why) in sorted(rows.items(), reverse=True) if why), {})
        elif top < 0: stop = next((why for k, (h, why) in sorted(rows.items(), reverse=True) if why), {})
        info['stop'] = stop or None; info['rows'] = [(k, None if not h else round(h[0], 1)) for k, (h, why) in sorted(rows.items())]; info['elbow_top_vs_shoulder'] = None if top is None else round(top, 2)
    elif mover == 'press':          # the grip at which the forearm is vertical from the front at the rack, read from the SOLVED path (the whole-rep search, one fine_path per width; ~4 s each, then cached per body)
        rows = {}
        def front_at(w_):
            w_ = round(round(float(w_) / 0.005) * 0.005, 3)
            if w_ not in rows: rows[w_] = _rack_front(sk, L, lift, w_)
            return rows[w_]
        for w_ in np.arange(1.1, 1.71, 0.1): front_at(w_)
        ws = sorted(rows); good = [w_ for w_ in ws if rows[w_] is not None]
        for _ in range(3):
            br = [(x, y) for x, y in zip(good, good[1:]) if rows[x][0] * rows[y][0] < 0]
            if not br: break
            x, y = min(br, key=lambda p: min(abs(rows[p[0]][0]), abs(rows[p[1]][0]))); fx, fy = rows[x][0], rows[y][0]; front_at(x + (y - x) * fx / (fx - fy)); good = [w_ for w_ in sorted(rows) if rows[w_] is not None]
        ok = [w_ for w_ in good if rows[w_][1] <= 0.05] or good; w = min(ok, key=lambda w_: abs(rows[w_][0])) if ok else None; info['rows'] = [(w_, None if rows[w_] is None else (round(rows[w_][0], 1), round(rows[w_][1], 2))) for w_ in sorted(rows)]
    else:                                                       # shrug and anything else: where the fists hang
        J = sk['J']; w = 2.0 * (abs(float(J['wrist_L'][0])) + abs(float(fk.GRIP_OLD[0]))) / abs(float(J['shoulder_R'][0] - J['shoulder_L'][0]))
    if w is not None: w = round(float(w), 3)
    _CACHE[key] = (w, info); dsk = _disk(); dsk[dk] = {'w': w, 'info': json.loads(json.dumps(info, default=float))}
    try: json.dump(dsk, open(CACHE_FILE, 'w'), default=float)
    except OSError: pass
    if trace is not None: trace.update(info)
    return w

def search_P(tw=None):
    """the parameters of the whole-rep search for every arm lift: the general path-solver block, the one cost, the margin inside the limits, the 4 hand states of the hang (_arm.hangs), the forearm twist range of the grip"""
    P = dict(solve.FAMILY_RULES['_path_solver'], cost_fn=COST, margin_deg=G['margin_deg'], hangs=list(G['hangs']))
    if tw is not None: P['twist_range'] = list(tw)
    return P
def _rack_front(sk, L, lift, w):
    """(forearm lean seen from the front at the rack in deg, biggest joint-limit excess of the path in deg) of the press solved with the bar grip w; None when the path cannot be solved"""
    try:
        gf, info = plan_path(sk, L, dict(lift, width=w)); P = search_P(info['tw']); uf, fine, notes, cost = rep.fine_path(sk, gf, P)
    except Exception: return None
    R = fk.fk(sk, solve.track_pose(fine[0]), limits='off'); v = R['joints']['wrist_L'] - R['joints']['elbow_L']; v = v / np.linalg.norm(v); return (math.degrees(math.asin(max(-1.0, min(1.0, float(v[0]))))), max(float(p['lim']) for p in fine))

# ---------------------------------------------------------------- H8 the end of a pull
def elbows_level_key(sk, L, lift, x, w=None):
    """H8: the bar position on the body front at which the elbow sits (as high as the joints allow, never above the shoulder joint) at the derived grip. -> fist point"""
    w = derived_width(sk, L, lift) if w is None else w; hit, why = _best_row(sk, L, float(w), lift['gear'], grip_of(lift), 1.0); cb, bb = box(sk, 'chest'), box(sk, 'belly')
    if hit is None: raise RuntimeError('no legal elbow position on the body front at grip %.2f (%s)' % (w, why))
    z = hit[5]; front = float(cb['y'][0]) if z >= float(cb['z'][0]) else float(bb['y'][0]); return np.array([x, front - G['pull_gap'] * L['arm'], z])

# ---------------------------------------------------------------- H2, H3, H6: the fist path
def hull_path(P0, P1, cons, corner):
    """P0, P1 = (y, z). cons = [(y_c, z_c)]: the path must have y <= y_c at z_c. -> polyline (N, 2), parametrised by length; the hull corners"""
    pts = [tuple(P0)] + sorted([c for c in cons if min(P0[1], P1[1]) < c[1] < max(P0[1], P1[1])], key=lambda c: c[1]) + [tuple(P1)]; H = []
    for p in pts:                                               # lower hull in (z, y): keep the chain that turns toward +y only (most negative y envelope)
        while len(H) >= 2 and ((H[-1][1] - H[-2][1]) * (p[0] - H[-2][0]) - (H[-1][0] - H[-2][0]) * (p[1] - H[-2][1])) <= 0: H.pop()
        H.append(p)
    V = [np.array(h, float) for h in H]; out = [V[0]]
    for i in range(1, len(V) - 1):
        a, b, c = V[i - 1], V[i], V[i + 1]; la, lc = np.linalg.norm(a - b), np.linalg.norm(c - b); ca, cc = min(corner, 0.45 * la), min(corner, 0.45 * lc); p_, q_ = b + (a - b) / la * ca, b + (c - b) / lc * cc
        out += [out[-1] + (p_ - out[-1]) * t for t in np.linspace(0, 1, 20)[1:]] + [(1 - t) ** 2 * p_ + 2 * t * (1 - t) * b + t * t * q_ for t in np.linspace(0, 1, 20)[1:]]
    out += [out[-1] + (V[-1] - out[-1]) * t for t in np.linspace(0, 1, 30)[1:]]; return np.array(out), [tuple(h) for h in H]

def norm_lift(lift):
    l = dict(lift); l['from'] = l.get('from', l.get('frm')); return l
def plan_path(sk, L, lift, width=None):
    """-> goal_fn(u, elev_fn=None), info. The goals the arm search solves (fist F, handle axis a, shoulder block elev / prot, head neck, carried share s, wrist limit). lift: gear, mover, from, to, still, optional grip, width (sw), xfac."""
    lift = norm_lift(lift); J = sk['J']; S = J['shoulder_L']; arm = L['arm']; gear = lift['gear']; rg = GEAR_R[gear]; bar = gear != 'dumbbell'; sw = L['sw']; grip = grip_of(lift); mover = lift['mover']
    hb = box(sk, 'head'); ztop = float(hb['z'][1]); chin_z = float(L['pts']['chin'][2]); ff = L['face_front']
    a = axis_of(grip); tw = twist_range(grip); infl = 1.8 + G['gap']; floor = (float(hb['x'][1]) + G['db_inner'] + G['gap']) if (not bar and mover == 'press') else 0.0
    xf = lift.get('xfac', 1.0); wd = width if width is not None else lift.get('width')
    if wd is None and bar: wd = derived_width(sk, L, lift)
    w2 = wd / 2.0 * xf if bar else None
    def xk(k): return -max((w2 if bar else xf * {'rack': G['db_rack_x'], 'overhead': G['db_over_x'], 'face': G['db_face_x']}.get(k, abs(float(S[0])) / sw)) * sw, floor)
    def keypt(k):
        if k == 'elbows_level': return elbows_level_key(sk, L, lift, xk(k), wd)
        return key_point(sk, L, k, gear, grip, xk(k))[0]
    F0 = keypt(lift['from']); info = {'grip': grip, 'width': 2 * w2 if bar else None, 'tw': tw}; still = lift.get('still')
    base = dict(a=a, tw_mid=G.get('tw_over', -20.0) if grip == 'over' else 45.0, tw_w=G.get('tw_w', 0.02), plane=G['plane_abd'] if mover == 'shoulder_abduction' else None)
    if still == 'arm':                                           # shrug: only the shoulder girdle moves
        def fist(u): return F0 + np.array([0.0, 0.0, G['rise'] * u]), G['rise'] * u
    elif still == 'upper_arm':                                   # curl: the fist swings about the elbow (the elbow stays where the hang pose puts it)
        E0, still_dir, th1, r0 = curl_arc(sk, L, F0, a, gear, lift.get('th_scale', 1.0)); base['still'] = still_dir; info['E0'] = E0; info['theta_end'] = th1; info['radius'] = float(np.linalg.norm(F0 - E0))
        def fist(u): return E0 + fk.rx(-th1 * u) @ (F0 - E0), None
    elif still == 'elbow':                                       # straight-arm raise: the fist swings about the shoulder joint
        F1 = keypt(lift['to']); rad = float(np.linalg.norm(F0 - S)); v0, v1 = unit(F0 - S), unit(F1 - S); om = math.acos(max(-1.0, min(1.0, float(v0 @ v1)))); info['radius'] = rad; info['omega'] = om; info['S'] = S
        def fist(u): return S + rad * (math.sin((1 - u) * om) * v0 + math.sin(u * om) * v1) / math.sin(om), None
    else:                                                        # free arm (press, pull): the shortest way that clears the body
        F1 = keypt(lift['to'])
        if mover == 'press':
            cb_ = box(sk, 'chest'); cons = [(F0[1], float(cb_['z'][1])), (ff - infl, float(hb['z'][0])), (ff - infl, ztop + infl)]          # the bar stays as far from the chest as the rack puts it until it is over the top of the chest box, then the face
            if F0[2] + rg > float(hb['z'][0]): F0 = np.array([F0[0], min(F0[1], ff - infl), F0[2]])
        else:
            K = G['hand_gap'] * arm; cons = []
            for p in ('pelvis', 'belly', 'chest'): b = box(sk, p); cons += [(float(b['y'][0]) - K, float(b['z'][0])), (float(b['y'][0]) - K, float(b['z'][1]))]
        pts, H = hull_path((F0[1], F0[2]), (F1[1], F1[2]), cons, G['corner']); cum = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); info['hull'] = H; info['length'] = float(cum[-1]); info['F0'] = F0; info['F1'] = F1
        def fist(u):
            s_ = min(1.0, max(0.0, u)) * cum[-1]; return np.array([F0[0] + (F1[0] - F0[0]) * u if not bar else F0[0], float(np.interp(s_, cum, pts[:, 0])), float(np.interp(s_, cum, pts[:, 1]))]), None
        if not bar and floor: fist_ = fist; fist = lambda u: ((lambda F, e: (np.array([-max(abs(F[0]), floor), F[1], F[2]]), e))(*fist_(u)))
    zc = ztop + infl; zend = fist(1.0)[0][2]; za = chin_z; zb = ztop + 2 * infl
    def goal_fn(u, elev_fn=None):
        F, ev = fist(u); zF = float(F[2]); s = smooth((zF - float(S[2])) / (G['band'] * arm)); o = max(0.0, min(1.0, (zF - zc) / (zend - zc))) if zend > zc + 1 else 0.0
        guess = G['rise'] * smooth((zF - za) / (zb - za)); elev = ev if ev is not None else (s * guess + (1 - s) * (elev_fn(u) if elev_fn else 0.0))
        if still == 'elbow' and elev_fn: F = F + np.array([0.0, 0.0, elev])
        wf = G['wrist_hanging'] + (G['wrist_carried'] - G['wrist_hanging']) * s
        return dict(base, elbow_cap=(0.5 if lift['to'] == 'elbows_level' else None), u=float(u), F=F, elev=float(elev), prot=G['prot_over'] * smooth(o), neck=G['head_through'] * smooth((o - 0.5) / 0.5), s=s, o=o, wrist_lim=(wf, G['wrist_dev']))
    info['zend'] = zend; return goal_fn, info
COST = rep.arm_cost(G)                                  # H4: the one cost of the arm search

# ---------------------------------------------------------------- A4: the rep as a curve (T0 to T5)
def lever(sk, R, mover, L):
    """T3: horizontal distance from the prime-mover joint to the load / the longest it can be (press: the larger of shoulder and elbow; shrug: 1)"""
    j = R['joints']; F = R['fist']['L']; h = lambda P: float(np.hypot(F[0] - P[0], F[1] - P[1])); g = abs(float(fk.GRIP_OLD[2]))
    if mover == 'scapula': return 1.0
    if mover == 'elbow': return min(1.0, h(j['elbow_L']) / (L['FL'] + g))
    if mover == 'press': return min(1.0, max(h(j['shoulder_L']) / (L['arm'] + g), h(j['elbow_L']) / (L['FL'] + g)))
    return min(1.0, h(j['shoulder_L']) / (L['arm'] + g))
def _geo(Ra, Rb): return math.degrees(math.acos(max(-1.0, min(1.0, (np.trace(Ra.T @ Rb) - 1) / 2))))
def run_metrics(sk, poses):
    """turn (biggest world turn of upper arm / forearm / hand block per step), fist step, speed jump of a LOOPED run of poses (rep.step_metrics without the tests package)"""
    Rs = [fk.fk(sk, solve.track_pose(p), limits='off') for p in poses]; n = len(Rs); parts = ('upper_arm_L', 'forearm_L', 'hand_L'); turn = {k: [_geo(Rs[i]['parts'][k][:3, :3], Rs[(i + 1) % n]['parts'][k][:3, :3]) for i in range(n)] for k in parts}
    fist = [float(np.linalg.norm(Rs[(i + 1) % n]['fist']['L'] - Rs[i]['fist']['L'])) for i in range(n)]; ps = [sum(turn[k][i] for k in parts) for i in range(n)]; pk = max(ps) or 1.0
    return {'turn': max(max(v) for v in turn.values()), 'fist': max(fist), 'jump': max(abs(ps[(i + 1) % n] - ps[i]) for i in range(n)) / pk}, Rs
def solve_curve(sk, L, lift, goal_fn, P, eff=1.0, fine=None):
    """DIAGNOSIS section 3. -> the curve dict: knots (81 solved arm poses), time law (u over rep time: weighted motion x trapezoid, rise : fall = 1 : ecc exact, a hold only at a real peak contraction), rep_length (T2), notes"""
    if fine is not None: uf, fine, notes, cost = fine[:4]
    else: goal_fn = with_rhythm(sk, lift, goal_fn, P); uf, fine, notes, cost = rep.fine_path(sk, goal_fn, P)
    Rf = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fine]; n = len(uf)
    turn = np.array([max(_geo(Rf[i]['parts'][k][:3, :3], Rf[i + 1]['parts'][k][:3, :3]) for k in ('upper_arm_L', 'forearm_L', 'hand_L')) for i in range(n - 1)]); fist = np.array([float(np.linalg.norm(Rf[i + 1]['fist']['L'] - Rf[i]['fist']['L'])) for i in range(n - 1)])
    lv = np.array([lever(sk, R, lift['mover'], L) for R in Rf]); lm = (lv[1:] + lv[:-1]) / 2; cum = np.concatenate([[0.0], np.cumsum(np.maximum(turn / G['t_turn'], fist / G['t_fist']) * (1.0 + G['t_load'] * eff * lm))])
    top = float(lv[-1]); hold = 0.0 if (not lift.get('still') or top < G['hold_from']) else (1.0 if top < G['hold_full'] else 2.0) / 24.0; up = (1.0 - hold) / (1.0 + G['ecc'])
    c = {'knots': fine[::2], 'knot_u': [float(u) for u in uf[::2]], 'uf': [float(u) for u in uf], 'cum': [float(x) for x in cum], 'tempo': [0.0, up, hold, 1.0 - hold - up, 0.0], 'ease': G['ease'], 'ecc': G['ecc'], 'lever_top': top, 'rep_length': 1.0}
    tr = {'curve': c}; lim_f = min(0.25 * L['arm'], 10.0); N = 240; m, _ = run_metrics(sk, [rep.pose_at(tr, k / float(N)) for k in range(N)])
    c['peak_per_24'] = {'turn': m['turn'] * N / 24.0, 'fist': m['fist'] * N / 24.0, 'jump': m['jump']}; c['rep_length'] = max(1.0, m['turn'] * N / 24.0 / G['lim_turn'], m['fist'] * N / 24.0 / lim_f); c['limits'] = {'turn': G['lim_turn'], 'fist': lim_f, 'jump': G['lim_jump']}
    return c, notes, cost
def sample_curve(sk, track, twist_rng, per_rep=24):
    """the frames of a rep: 24 x rep length pictures (the page and run_lifts sample here); a frame is a pose of the curve with its fist"""
    c = track['curve']; n = int(round(per_rep * c['rep_length'])); frames = []
    for i in range(n):
        f = rep.pose_at(track, i / float(n)); R = fk.fk_arm(sk, solve.track_pose(f)); f['fist'] = [float(v) for v in R['fist']['L']]; f['fist_err'] = float(np.linalg.norm(R['fist']['L'] - np.array(f['F']))); f['lim_excess_deg'] = float(rep.frame_excess(f, twist_rng)); f['pull_px'] = 0.0; frames.append(f)
    return frames

def solve_frames(sk, L, lift, fpr=24, tempo=(0, 7, 1, 8, 0)):
    """the whole-frame run of the arm rules (A3 way: fpr frames, a typed tempo, no curve): the comparison with section 7 of DIAGNOSIS, which was made that way. Not used by the engine."""
    impl_w = lift.get('width'); goal_fn, info = plan_path(sk, L, lift, width=impl_w); P = search_P(info['tw']); T = list(tempo)
    P = dict(P, frames_up=fpr * T[1] / float(sum(T)), fpr=fpr, tempo=T, ); us = [solve.tempo_u(i / float(fpr), T) for i in range(fpr)]
    out = rep.solve_rep(sk, goal_fn, us, P); out['route_info'] = info; return out

# ---------------------------------------------------------------- A7: the shoulder rhythm (second pass for loads that hang)
def rhythm(E_deg): return G['rise'] * min(1.0, max(0.0, E_deg - 30.0) / 120.0)
def with_rhythm(sk, lift, goal_fn, P):
    """A hanging load (carried share < 1) or a straight-arm swing rides on the shoulder girdle, which follows the upper arm (scapulohumeral rhythm, `_arm.rise` px at 150 deg). Pass 1 solves the path with the shoulder where it is; pass 2 puts the shoulder block at the rhythm
    of the upper-arm angle pass 1 found (goal_fn(u, elev_fn)). A path with no hanging part, and the shrug (the girdle IS the mover), keep the first pass."""
    if lift['mover'] == 'scapula': return goal_fn
    N = P.get('samples', 41); even = [round(i / (N - 1.0), 6) for i in range(N)]; res, goals, notes, cost = rep._path_on(sk, goal_fn, even, P, None)
    if not (max(g['s'] for g in goals) < 1.0 or lift.get('still') == 'elbow'): return goal_fn
    E = rep._smooth([rhythm(math.degrees(math.acos(max(-1.0, min(1.0, float(-unit(r['E'] - r['S'])[2])))))) for r in res], 3)
    if max(E) <= 0.2: return goal_fn
    ue = np.array(even); El = np.array(E); return lambda u, elev_fn=None: goal_fn(u, lambda x: float(np.interp(x, ue, El)))

# ---------------------------------------------------------------- A8: H7 free dumbbells: ONE joint is swept, the wrist is straight
import checks
def rest_gap(sk, R, gtype, part):
    """gear against a REST part box (legs / pelvis / belly do not move in the chest-frame arm solve); sided parts: both sides"""
    b = sk['parts'][part].get('mesh_box', sk['parts'][part]['box']); lo = np.array([b['x'][0], b['y'][0], b['z'][0]]); hi = np.array([b['x'][1], b['y'][1], b['z'][1]]); best = 1e9
    for pts, rad in checks.gear_samples(R, gtype):
        for sgn in ((1, -1) if sk['parts'][part]['sides'] == 2 else (1,)):
            P = pts * np.array([sgn, 1, 1]); d = np.maximum(np.maximum(lo - P, P - hi), 0.0); o = np.linalg.norm(d, axis=1); ins = np.all((P > lo) & (P < hi), axis=1)
            if ins.any(): o[ins] = -np.min(np.minimum(P[ins] - lo, hi - P[ins]), axis=1)
            best = min(best, float((o - rad).min()))
    return best
def is_sweep(lift):
    """a free dumbbell with something still that leaves ONE joint to move (curl, hammer: the elbow; raise, y raise: the shoulder in the scapular plane). The front raise is the search's (its handle lies on the line through the fists)."""
    return lift['gear'] == 'dumbbell' and lift.get('still') in ('upper_arm', 'elbow') and lift['mover'] != 'shoulder_flexion'
def sweep_fn(sk, L, lift):
    """-> qf(u) (7 joint values, IDX order), info. curl / hammer: the upper arm hangs away from the thigh (the smallest forward-sideways swing that keeps the plates 1 px off thigh and pelvis), the elbow bends from soft to the full bend or to where the plate meets chest or head, the forearm
    turns from the hanging value (neutral) to the grip value over the WHOLE rise, later only if a plate would touch the body. raise / y raise: the arm swings in the scapular plane from the hang to level with the shoulder (y: 140 deg), the elbow soft, the shoulder block follows the rhythm."""
    grip = grip_of(lift); mover = lift['mover']; p1 = {'under': 80.0, 'neutral': 0.0, 'over': 0.0}[grip]; gaps = lambda R: min(rest_gap(sk, R, 'dumbbell', p) for p in ('thigh', 'pelvis'))
    R_of = lambda q: fk.fk(sk, solve.arm_pose(q), limits='off')
    if mover == 'elbow':
        a0 = next((a for a in np.arange(3.0, 40.0, 0.5) if gaps(R_of([0, a, 0, G['soft_elbow'], 0, 0, 0])) >= 1.0), 40.0)
        e1 = next((e for e in np.arange(G['elbow_full'], 60.0, -1.0) if min(checks.gear_gap(sk, [R_of([0, a0, 0, e, p1, 0, 0])], 'dumbbell', p)[0] for p in ('chest', 'head')) >= 0.5), 60.0)
        mk = lambda us_: (lambda u: [0.0, a0, 0.0, G['soft_elbow'] + (e1 - G['soft_elbow']) * u, p1 * smooth((u - us_) / (1 - us_)), 0.0, 0.0])
        qf = mk(0.0)
        for us_ in (0.0, 0.1, 0.2, 0.3, 0.4, 0.5):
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
    info.update(grip=grip, width=None, tw=twist_range(grip)); return qf, info
def sweep_path(sk, L, lift, N=81):
    """the sweep as fine-path poses (the same dicts rep.fine_path returns)"""
    qf, info = sweep_fn(sk, L, lift); uf = np.linspace(0.0, 1.0, N); fine = []
    for u in uf:
        q = qf(float(u)); R = fk.fk(sk, solve.arm_pose(q), limits='off')
        fine.append({'u': float(u), 'q': {k: float(q[c]) for c, k in enumerate(rep.IDXQ)}, 'neck': 0.0, 'wrist': [0.0, 0.0], 'F': [float(v) for v in R['fist']['L']], 'wl': [G['wrist_carried'], G['wrist_dev']], 'lim': 0.0})
    return uf, fine, [], 0.0, info

# ---------------------------------------------------------------- A10: a dumbbell grip the joints refuse widens to the nearest one inside them (and says so)
def feasible(sk, goal_fn, tw, M=None):
    """the smallest joint-limit excess (deg) at 5 places of the path, over every swivel and hand state: 0 = the path can be done inside the limits"""
    M = G['margin_deg'] if M is None else M; worst = 0.0
    for u in (0.0, 0.25, 0.5, 0.75, 1.0):
        g = goal_fn(u); best = 1e9
        for h_ in G['hangs']:
            B = ik.arm_ik_batch(sk, g['F'], g['a'], np.linspace(-math.pi, math.pi, 72, endpoint=False), g['elev'], g['prot'], hang=h_, e_min=G['e_min'])
            best = min([best] + [rep.limit_cost(ik.batch_entry(B, j), g['wrist_lim'], (-90.0, 90.0), tw, M)[0] + (1e3 if B['short'][j] else 0) for j in range(72)])
        worst = max(worst, best)
    return worst
def widen_dumbbells(sk, L, lift):
    """-> (lift with xfac, info): hands as close as the key positions say (xfac 1.0), wider in 4 % steps only as far as the joint limits need. The widening is reported (info['xfac'], info['feas_excess'])."""
    tried = []
    for fac in np.arange(1.0, 1.61, 0.04):
        goal_fn, info = plan_path(sk, L, dict(lift, xfac=float(fac))); ex_ = feasible(sk, goal_fn, info['tw']); tried.append((ex_, float(fac)))
        if ex_ <= 0.0: break
    fac = min(f_ for e_, f_ in tried if e_ <= min(t[0] for t in tried) + 0.25); return dict(lift, xfac=fac), {'xfac': fac, 'feas_excess': min(t[0] for t in tried)}
