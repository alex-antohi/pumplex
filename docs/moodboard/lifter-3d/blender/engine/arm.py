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
    if name == 'rack': return np.array([x, cf - rg - 0.1, float(L['pts']['collar'][2]) + rg + 2.0]), 0.0, 0.0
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

_CACHE = {}
def derived_width(sk, L, lift, tol=None, trace=None):
    """the grip width (hand centre to hand centre, in shoulder widths) the joints decide (DIAGNOSIS section 5), or None (no bar / free dumbbells: spacing is a key-position rule).
    curl (elbow, bar): the widest grip at which the whole bend is inside the joints with the upper arm still. row / pull (shoulder_abduction, to elbows_level): the narrowest grip at which the elbow reaches shoulder height
    (scan on to grip_row_max; when no grip gets there: the widest tried, and trace['stop'] names the joint that stops it). press: the grip at which the forearm is vertical from the front at the rack. shrug: where the fists hang."""
    gear, mover, grip = lift['gear'], lift['mover'], grip_of(lift); key = (sk['id'], gear, mover, grip, lift.get('to'))
    if key in _CACHE: out = _CACHE[key]; (trace or {}).update(out[1]); return out[0]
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
    elif mover == 'press':
        rows = []
        for w_ in np.arange(0.90, 1.5 + 1e-9, st_):
            x = -float(w_) / 2.0 * L['sw']; a = axis_of(grip); F = key_point(sk, L, 'rack', gear, grip, x)[0]; ok = [r for r in states(sk, F, a, 0.0, 0.0, twist_range(grip), G['wrist_carried']) if r['exc'] <= 0]
            if not ok: rows.append((float(w_), None)); continue
            side = lambda r: math.degrees(math.atan2(abs(unit(r['W'] - r['E'])[1]), max(1e-6, unit(r['W'] - r['E'])[2]))); smin = min(side(r) for r in ok); r = min((r for r in ok if side(r) <= smin + 2.0), key=lambda r: abs(unit(r['W'] - r['E'])[0])); f = unit(r['W'] - r['E']); rows.append((float(w_), (math.degrees(math.asin(f[0])), side(r))))
        good = [(abs(v[0]), w_) for w_, v in rows if v]; w = min(good)[1] if good else None; info['rows'] = [(w_, None if not v else round(v[0], 1)) for w_, v in rows[::2]]
    else:                                                       # shrug and anything else: where the fists hang
        J = sk['J']; w = 2.0 * (abs(float(J['wrist_L'][0])) + abs(float(fk.GRIP_OLD[0]))) / abs(float(J['shoulder_R'][0] - J['shoulder_L'][0]))
    if w is not None: w = round(float(w), 3)
    _CACHE[key] = (w, info); (trace or {}).update(info); return w
