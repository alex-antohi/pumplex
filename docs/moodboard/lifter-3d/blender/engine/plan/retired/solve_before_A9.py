# engine/solve.py: STEP 0.3 of the lift engine (ENGINE-PROPOSAL.md 2b, 2c, 2f). numpy only (no bpy), on top of fk.py.
# A lift file (engine/lifts/*.json) is a GOAL in body landmarks and shoulder-width units (no px). solve_lift(skeleton, lift) turns it into 13 poses (12 frames per rep) of body-term angles.
#
# Lift file keys (all optional unless marked; units: sw = shoulder width, arm = upper arm + forearm, ua = upper arm length, head = head height; +fwd = toward the face, +up, +out = away from the midline):
#   id, title, family (curl | press_load | arc | row)                      the family only sets default wishes (FAMILIES below)
#   implement {type: bar | bar_short | dumbbell, grip: over | under | neutral | [[u, grip], ...], width: sw (hand centre to hand centre, bars: rigid)}
#   tempo [rest, up, hold, down, tail]  relative lengths of one rep; the rise and the fall are eased (smoothstep), the same path both ways
#   path  [{u, at: landmark, fwd, up, x: sw half spacing (default width/2), axes: "xyz" | "xy" | ...}]   fist goals of the working hand at progress u (0 rest .. 1 top), linear in u
#   elbow: number | [e0 | "clear", e1]   elbow bend, fixed by the file (curl, raise, shrug).  "clear" = the smallest bend (>= 8) that keeps the bar in front of the shorts
#   upper {flex: [a, b], out: [a, b]}   upper-arm direction fixed by the file (curl: drift forward, out)
#   arc   {from: {elev, plane}, to: {hand: landmark, up: arm units, plane}}  upper arm swinging about the shoulder (raises); elev = deg from hanging, plane = deg forward of sideways
#   elbow_wish [{u, out, fwd, up} | {u, null}]   soft wish for the elbow place, in ua, relative to the shoulder joint (elbow room, 2b)
#   lift {top: head units, from: u}   shoulder block rise (px = top * head height); head [[u, deg back], ...]; scapula_follow 0..1 (the 2:1 rhythm, elevation only)
#   variants {name: {key: overrides}}  (deep merge)
# Hard rules: fist on its goal, joint limits (joints.json + COUPLED limits: shoulder twist range shrinks as the arm rises, wrist straight under load), fixed values of the file.
# Soft wishes: natural posture (close to the family's rest pose), least twist, grip roll, elbow room, forearm under the load, small change from the last frame (no flips).
# Reach rules: a goal that cannot be reached is relaxed in a fixed order (more shoulder-block rise is a DOF already; widen a bar; move the goal to the nearest reachable point) and every relax is LISTED (report), never silent.
import json, math, os, copy
import numpy as np
import fk

HERE = os.path.dirname(os.path.abspath(__file__))
IDX = ['flex', 'abd', 'rot', 'elbow', 'twist', 'elev', 'prot']          # unknowns of ONE arm (the other mirrors it)
LIFTS_DIR = os.path.join(HERE, 'lifts')
BAR_R = 1.8                                                              # gear.py: bar radius
FAMILY_RULES = json.load(open(os.path.join(HERE, 'families.json')))      # family rules: wishes, defaults, per-implement defaults (families.json)
FAMILIES = {k: {'natural': tuple(v['wishes']['natural']), 'follow': v['wishes']['follow'], 'forearm_vertical': v['wishes']['forearm_vertical']} for k, v in FAMILY_RULES.items() if not k.startswith('_')}
FPR = 24                                                                  # frames per rep: ONE setting (the owner chooses 24 or 36 later)
GRIP_THETA = {'over': -90.0, 'under': 90.0, 'neutral': 0.0}              # hand roll about the forearm from thumb forward (fk: p)

def smooth(u): u = min(1.0, max(0.0, u)); return u * u * (3 - 2 * u)
def deep_merge(a, b):
    out = copy.deepcopy(a)
    for k, v in b.items(): out[k] = deep_merge(out[k], v) if isinstance(v, dict) and isinstance(out.get(k), dict) else copy.deepcopy(v)
    return out
def overlaps(a, b):
    """does the file set a value the family already sets? (a dict that only adds missing sub-keys is no override)"""
    if isinstance(a, dict) and isinstance(b, dict): return any(k in a and overlaps(a[k], b[k]) for k in b)
    return True
def load_lift(path_or_dict, variant=None):
    """lift file + family rules: family defaults, then by_implement[type], then the file on top. Keys the file repeats from the family are OVERRIDES and need a 'why'."""
    L = json.load(open(path_or_dict)) if isinstance(path_or_dict, str) else copy.deepcopy(path_or_dict)
    if variant and variant in L.get('variants', {}): L = deep_merge(L, L['variants'][variant]); L['variant'] = variant          # a lift file in the round 6 form has no variants
    L.pop('variants', None)
    if L.get('mover'):          # round 6, DIAGNOSIS section 4: a lift says gear / mover / from / to (still, grip, width, weight optional); everything else is the general arm rules (families.json _arm)
        L['implement'] = {'type': L['gear'], 'grip': L.get('grip') or ('under' if L['mover'] == 'elbow' else 'over')}
        if 'width' in L: L['implement']['width'] = L['width']
        L.setdefault('family', 'arm'); L['_overrides'] = []; L['path_solver'] = copy.deepcopy(FAMILY_RULES['_path_solver']); return L
    L.setdefault('family', 'curl'); L.setdefault('implement', {'type': 'dumbbell', 'grip': 'neutral'})
    fam = FAMILY_RULES[L['family']]; base = deep_merge(fam.get('defaults', {}), fam.get('by_implement', {}).get(L['implement'].get('type', 'dumbbell'), {}))
    why = L.get('why', {}); L['_overrides'] = [{'key': k, 'why': why.get(k, 'MISSING WHY')} for k in L if k in base and overlaps(base[k], L[k])]
    L = deep_merge(base, L)
    if L.get('solver') == 'path' and 'path_solver' not in L: L['path_solver'] = copy.deepcopy(FAMILY_RULES['_path_solver'])      # round 4c G7: one general path-solver block
    if isinstance(L.get('route'), dict): L['route'] = dict({k: FAMILY_RULES['_clearance'][k] for k in ('gap', 'corner')}, **L['route'])      # general clearance constants
    if 'start' in fam and not any(w['u'] <= 0 for w in L.get('path', [])): L['path'] = [dict(fam['start'])] + L.get('path', [])      # rows begin with straight arms at a reachable height
    return L

# ---------------------------------------------------------------- landmarks (body, not pixels)
def landmarks(sk):
    J, LM, m, P = sk['J'], sk['LM'], sk['metrics'], sk['parts']
    sh = J['shoulder_L']; UL = float(np.linalg.norm(J['elbow_L'] - sh)); FL = float(np.linalg.norm(J['wrist_L'] - J['elbow_L']))
    cf = float(P['chest'].get('mesh_box', P['chest']['box'])['y'][0]); ff = float(P['head'].get('mesh_box', P['head']['box'])['y'][0]); sf = float(P['pelvis'].get('mesh_box', P['pelvis']['box'])['y'][0])
    neck_z, base_z = float(J['neck'][2]), float(J['j_chest'][2]); head = float(m['head_px']); top = LM['head_top']
    pt = lambda y, z: np.array([0.0, y, z])
    pts = {'head_top': np.array([0.0, float(top[1]), float(top[2])]), 'chin': pt(ff, float(top[2]) - head), 'shoulder': pt(0.0, float(sh[2])),
           'collar': pt(cf, (float(sh[2]) + neck_z) / 2), 'sternum': pt(cf, base_z + 0.43 * (neck_z - base_z)), 'lower_chest': pt(cf, base_z + 0.2 * (neck_z - base_z)),
           'crotch': pt(sf, float(J['pelvis'][2]) + 0.2 * (UL + FL)), 'thigh_top': pt(sf, float(J['pelvis'][2]))}
    return {'pts': pts, 'sw': abs(float(J['shoulder_R'][0] - sh[0])), 'UL': UL, 'FL': FL, 'arm': UL + FL, 'head': head, 'shorts_front': sf, 'chest_front': cf, 'face_front': ff, 'sh': sh.copy()}
def place_xyz(L, wp, x_half, sign=-1.0):
    """waypoint -> (target xyz of the LEFT fist, mask). x_half = half spacing in sw."""
    p = L['pts'][wp['at']].copy() if 'at' in wp else np.zeros(3)
    y = p[1] - wp.get('fwd', 0.0) * L['arm'] if 'at' in wp else None
    z = p[2] + wp.get('up', 0.0) * L['arm'] if 'at' in wp else None
    if 'y_front' in wp: y = L['shorts_front'] - wp['y_front'] * L['arm']       # a bar plane in front of the shorts
    x = sign * wp.get('x', x_half) * L['sw']
    if 'hang' in wp:                                                              # straight arm hanging: z from the arm length, so the start is always reachable
        d2 = (wp['hang'] * (L['arm'] + abs(float(fk.GRIP_OLD[2])))) ** 2 - (x - L['sh'][0]) ** 2 - (y - L['sh'][1]) ** 2; z = L['sh'][2] - math.sqrt(max(d2, 0.0))
    return np.array([x, y if y is not None else 0.0, z if z is not None else 0.0])

# ---------------------------------------------------------------- limits (joints.json + the coupled ones)
SPEC = fk.joints_spec()['joints']
def rng(joint, axis): return next(a['range'] for a in SPEC[joint]['axes'] if a['name'] == axis)
def rot_range(E):
    """step 2: the shoulder twist range is the plain joints.json range (+-90) at every elevation (the old shrinking range, +-35 overhead, pinned a normal press at -35). E is kept for the callers."""
    return tuple(rng('shoulder', 'internal_external_rotation'))
WRIST_LOAD = {'flexion_extension': (-12.0, 12.0), 'radial_ulnar_deviation': (-8.0, 8.0)}     # COUPLED: straight wrist under load (a lift may open it)
def bounds(E=0.0):
    lo = [rng('shoulder', 'flexion_extension')[0], rng('shoulder', 'abduction_adduction')[0], rot_range(E)[0], 0.0, rng('forearm_twist', 'pronation_supination')[0], rng('scapula', 'elevation_depression')[0], rng('scapula', 'protraction_retraction')[0]]
    hi = [rng('shoulder', 'flexion_extension')[1], rng('shoulder', 'abduction_adduction')[1], rot_range(E)[1], rng('elbow', 'flexion')[1], rng('forearm_twist', 'pronation_supination')[1], rng('scapula', 'elevation_depression')[1], rng('scapula', 'protraction_retraction')[1]]
    return np.array(lo, float), np.array(hi, float)

def arm_pose(q, neck=0.0, wrist=(0.0, 0.0)):
    """q (IDX order) -> body-term pose, both arms the same values (fk mirrors the right one)"""
    p = {'neck': {'flexion_extension': neck}}
    for s in 'LR':
        p['scapula_' + s] = {'elevation_depression': q[5], 'protraction_retraction': q[6]}
        p['shoulder_' + s] = {'flexion_extension': q[0], 'abduction_adduction': q[1], 'internal_external_rotation': q[2]}
        p['elbow_' + s] = {'flexion': q[3]}; p['forearm_twist_' + s] = {'pronation_supination': q[4]}
        p['wrist_' + s] = {'flexion_extension': wrist[0], 'radial_ulnar_deviation': wrist[1]}
    return p
def elevation(q): return fk.arm_elevation(q[0], q[1])
def dir_to_angles(E, P):
    """upper arm direction (E deg from hanging, P deg forward of sideways) -> shoulder (flex, abd): see fk: d = (-cos f sin a, -sin f, -cos f cos a)"""
    E, P = math.radians(E), math.radians(P); f = math.asin(math.sin(E) * math.sin(P)); a = math.atan2(math.sin(E) * math.cos(P), math.cos(E))
    return math.degrees(f), math.degrees(a)

# ---------------------------------------------------------------- tempo, goals over u
def tempo_u(t, T):
    rest, up, hold, down, tail = (list(T) + [0] * 5)[:5]; S = float(rest + up + hold + down + tail)
    a, b, c, d = rest / S, (rest + up) / S, (rest + up + hold) / S, (S - tail) / S
    if t <= a or t >= d: return 0.0
    if t < b: return smooth((t - a) / (b - a))
    if t <= c: return 1.0
    return 1.0 - smooth((t - c) / (d - c))
def pl(pairs, u, default=0.0):
    if not pairs: return default
    for (u0, v0), (u1, v1) in zip(pairs, pairs[1:]):
        if u0 <= u <= u1: return v0 if u1 == u0 else v0 + (v1 - v0) * smooth((u - u0) / (u1 - u0))
    return pairs[0][1] if u < pairs[0][0] else pairs[-1][1]
def lin(a, b, u): return a + (b - a) * u
def val_u(v, u):
    if isinstance(v, (int, float)): return float(v)
    return lin(float(v[0]), float(v[1]), u)

class Goal:
    """everything the solver needs at one u"""
    def __init__(self): self.fixed = {}; self.fist = None; self.mask = (1, 1, 1); self.theta = 0.0; self.elbow_wish = None; self.lift_px = None; self.neck = 0.0; self.widen = 0.0; self.keep_x = False; self.fv = 0.0; self.lock = 0.0; self.scw = 6.0

def grip_theta(impl, u):
    g = impl.get('grip', 'neutral')
    if isinstance(g, str): return GRIP_THETA[g]
    return pl([(w[0], GRIP_THETA[w[1]]) for w in g], u)
def make_goal(sk, L, lift, u, widen=0.0):
    g = Goal(); impl = lift.get('implement', {}); bar = impl.get('type') in ('bar', 'bar_short'); width = impl.get('width', 0.0)
    g.theta = grip_theta(impl, u); fam = FAMILIES[lift['family']]; g.fv = fam['forearm_vertical'] * (1 - smooth(u / 0.8))
    x_half = width / 2.0 + widen / (2 * L['sw'])
    # fixed values of the file
    if 'upper' in lift:
        up_ = lift['upper']; g.fixed[0] = val_u(up_.get('flex', 0.0), u)
        if 'out' in up_: g.fixed[1] = val_u(up_['out'], u)
    if 'elbow' in lift:
        e = lift['elbow']
        if isinstance(e, list): e0 = lift.get('_elbow0_clear') if e[0] == 'clear' else float(e[0]); g.fixed[3] = lin(e0, float(e[1]), u)
        else: g.fixed[3] = float(e)
    if 'arc' in lift:
        a = lift['arc']; fr, to = a['from'], a['to']; E0, P0 = fr['elev'], fr['plane']; E1 = lift['_arc_top_elev'] if 'hand' in to else to['elev']; P1 = to['plane']
        f, ab = dir_to_angles(lin(E0, E1, u), lin(P0, P1, u)); g.fixed[0] = f; g.fixed[1] = ab
    # fist goals
    wps = lift.get('path')
    if wps:
        pts = [(w["u"], place_xyz(L, w, w.get("x", x_half)), w.get("axes", "xyz")) for w in wps]
        smooth_ok = len(pts) >= 3 and len(set(p[2] for p in pts)) == 1
        for (u0, p0, m0), (u1, p1, m1) in zip(pts, pts[1:]):
            if u0 <= u <= u1:
                s = 0.0 if u1 == u0 else (u - u0) / (u1 - u0); g.fist = p0 + (p1 - p0) * s; g.mask = tuple(1 if (c in m0 and c in m1) or (m0 == m1 and c in m0) else 0 for c in 'xyz'); break
        else:
            g.fist = (pts[0][1] if u < pts[0][0] else pts[-1][1]).copy(); g.mask = tuple(1 if c in (pts[0][2] if u < pts[0][0] else pts[-1][2]) else 0 for c in 'xyz')
        if smooth_ok and pts[0][0] <= u <= pts[-1][0]:                 # Catmull-Rom through the waypoints: no kink in the speed at a waypoint (smooth loop check)
            k = max(i for i in range(len(pts) - 1) if pts[i][0] <= u or i == 0); k = min(k, len(pts) - 2)
            P0, P1 = pts[k], pts[k + 1]; Pm = pts[k - 1] if k > 0 else None; Pp = pts[k + 2] if k + 2 < len(pts) else None; h = P1[0] - P0[0]; s = (u - P0[0]) / h if h else 0.0
            m0_ = ((P1[1] - Pm[1]) / (P1[0] - Pm[0]) if Pm else (P1[1] - P0[1]) / h) * h; m1_ = ((Pp[1] - P0[1]) / (Pp[0] - P0[0]) if Pp else (P1[1] - P0[1]) / h) * h
            g.fist = (2*s**3 - 3*s**2 + 1) * P0[1] + (s**3 - 2*s**2 + s) * m0_ + (-2*s**3 + 3*s**2) * P1[1] + (s**3 - s**2) * m1_
    elif bar and width and 'upper' in lift:
        g.fist = np.array([-x_half * L['sw'], 0.0, 0.0]); g.mask = (1, 0, 0)          # curl with a bar: the bar keeps its width (rigid), the arm goes out as much as needed
        g.fixed.pop(1, None)
    # elbow wish
    ew = [w for w in lift.get('elbow_wish', [])]
    if ew:
        pre = [(w['u'], w) for w in ew]; w_ = None
        for (u0, a0), (u1, a1) in zip(pre, pre[1:]):
            if u0 <= u <= u1 and a0.get('out') is not None and a1.get('out') is not None:
                s = 0.0 if u1 == u0 else smooth((u - u0) / (u1 - u0)); g.elbow_wish = np.array([lin(a0[k], a1[k], s) if (a0.get(k) is not None and a1.get(k) is not None) else np.nan for k in ("out", "fwd", "up")])
        if g.elbow_wish is None and len(pre) == 1 and ew[0].get('out') is not None: g.elbow_wish = np.array([ew[0][k] if ew[0].get(k) is not None else np.nan for k in ("out", "fwd", "up")])
    lf = lift.get('lift')
    if lf: g.lift_px = lf['top'] * L['head'] * smooth((u - lf.get('from', 0.0)) / max(1e-6, 1.0 - lf.get('from', 0.0)))
    g.scw = 1.2 if lift.get('scapula_free') else 6.0
    g.lock = lift.get('lockout', 0.0) * smooth((u - 0.7) / 0.3)
    g.neck = -pl([tuple(h) for h in lift.get('head', [])], u)
    return g

# ---------------------------------------------------------------- one frame
class FrameSolver:
    def __init__(self, sk, L, lift):
        self.sk, self.L, self.lift = sk, L, lift; self.fam = FAMILIES[lift['family']]; self.follow = lift.get('scapula_follow', self.fam['follow']); self.nat = self.fam['natural']
        self.shoulder = sk['J']['shoulder_L']; self.nfk = 0; self.neck = 0.0
    def run(self, q):
        self.nfk += 1; return fk.fk_arm(self.sk, arm_pose(q, self.neck))
    def resid(self, q, g, qprev):
        R = self.run(q); r = []
        if g.fist is not None:
            e = (R['fist']['L'] - g.fist) * np.array(g.mask, float); r.append(e * 15.0)
        # grip roll: the hand axis x component = -sin(theta)  (over +1, neutral 0, under -1); the roll about the forearm (twist) is wished near the grip value
        ax = R['grip_axis']['L']; fvec = R['joints']['wrist_L'] - R['joints']['elbow_L']; fvec = fvec / np.linalg.norm(fvec)
        wx = 3.0 * math.sqrt(max(0.0, 1.0 - fvec[0] ** 2)) if abs(g.theta) < 1 else 3.0
        th_ = math.radians(g.theta); a_ = np.array([1.0, 0.0, 0.0]) - fvec[0] * fvec; na = float(np.linalg.norm(a_))
        if na > 0.2:                                  # the whole bar axis, not only its X part: a_ = toward the other hand, perpendicular to the forearm; b_ = thumb forward. over = a_, neutral = b_, under = -a_ (no wrong branch when the forearm leans in)
            a_ = a_ / na; b_ = np.cross(fvec, a_); r.append(3.0 * (ax - (-math.sin(th_) * a_ + math.cos(th_) * b_)))
        else: r.append(np.array([wx * (ax[0] + math.sin(th_)) * 1.0]))
        tw = max(-75.0, min(80.0, g.theta)); r.append(np.array([0.04 * (q[4] - tw), 0.05 * q[2], 0.02 * (q[0] - self.nat[0]), 0.02 * (q[1] - self.nat[1])]))
        if g.elbow_wish is not None:
            ex = R['joints']['elbow_L']; rel = ex - self.shoulder; out = -(rel[0]); fwd = -rel[1]; up = rel[2]; w = g.elbow_wish * self.L["UL"]; dm = np.array([out - w[0], fwd - w[1], up - w[2]]); dm = dm[~np.isnan(dm)]      # a part the family leaves out is not wished (step 0)
            if len(dm): r.append(0.5 * dm)
        if g.lock > 0: r.append(np.array([g.lock * q[3]]))
        if g.fv > 0:
            r.append(g.fv * 6.0 * np.array([fvec[0], fvec[1]]))
        # scapula: rise wish = explicit lift + the rhythm (elevation only), weak protraction wish 0
        E = elevation(q); tgt = (g.lift_px if g.lift_px is not None else 0.0) + self.follow * 6.0 * min(1.0, max(0.0, E - 30.0) / 120.0)
        r.append(np.array([g.scw * (q[5] - min(tgt, 6.0)), 2.0 * q[6]]))
        if qprev is not None: r.append(0.04 * (q - qprev))
        return np.concatenate(r)
    def solve(self, g, q0, qprev=None, iters=80):
        self.neck = g.neck; lo, hi = bounds(); q = np.array(q0, float)
        for k, v in g.fixed.items(): q[k] = v
        free = [i for i in range(7) if i not in g.fixed]
        lo, hi = bounds(elevation(q)); q = np.clip(q, lo, hi)
        for k, v in g.fixed.items(): q[k] = v
        lam = 0.5; r = self.resid(q, g, qprev); c = float(r @ r); slow = 0
        for it in range(iters):
            c_before = c
            J = np.zeros((len(r), len(free)))
            for j, i in enumerate(free):
                y = q.copy(); y[i] += 0.1; J[:, j] = (self.resid(y, g, qprev) - r) / 0.1
            A = J.T @ J; b = J.T @ r; ok = False
            for _try in range(6):
                dq = -np.linalg.solve(A + lam * np.eye(len(free)), b); m = np.abs(dq).max()
                if m > 15.0: dq *= 15.0 / m
                y = q.copy(); y[free] += dq; lo, hi = bounds(elevation(y)); y = np.clip(y, lo, hi)
                for k, v in g.fixed.items(): y[k] = v
                ry = self.resid(y, g, qprev); cy = float(ry @ ry)
                if cy < c: q, r, c, lam, ok = y, ry, cy, max(lam * 0.4, 1e-4), True; break
                lam *= 4.0
            slow = slow + 1 if c_before - c < 1e-6 * (1.0 + c_before) else 0           # stalled on a limit: stop after 4 rounds with no real gain (step 0, time)
            if not ok or m < 2e-4 or slow >= 4: break
        return q, c
    def fist_error(self, q, g):
        R = self.run(q)
        if g.fist is None: return 0.0
        return float(np.linalg.norm((R['fist']['L'] - g.fist) * np.array(g.mask, float)))

SEEDS = [[0, 4, 0, 10, 0, 0, 0], [30, 10, 0, 105, 0, 0, 0], [20, 55, 0, 110, 0, 0, 0], [80, 30, 0, 100, 0, 0, 0], [45, 25, 0, 40, 0, 0, 0], [15, 80, 0, 20, 0, 0, 0], [120, 20, 0, 20, 0, 0, 0]]
def prepare_lift(sk, L, lift):
    """derived numbers that depend on the body: the elbow bend that clears the shorts, the raise's top elevation"""
    fs = FrameSolver(sk, L, lift)
    impl = lift.get('implement', {}); bar = impl.get('type') in ('bar', 'bar_short')
    if isinstance(lift.get('elbow'), list) and lift['elbow'][0] == 'clear':
        up0 = lift.get('upper', {}); f0 = val_u(up0.get('flex', 0.0), 0.0); a0 = val_u(up0.get('out', 0.0), 0.0); th = grip_theta(impl, 0.0); lim = L['shorts_front'] - BAR_R - lift.get('clear_gap', 1.5)
        fs.neck = 0.0
        for e in np.arange(8.0, 80.0, 0.5):
            q = np.array([f0, a0, 0, e, max(-75, min(80, th)), 0, 0]); R = fs.run(q)
            if R['fist']['L'][1] <= lim: break
        lift['_elbow0_clear'] = float(e)
    if 'arc' in lift and 'hand' in lift['arc']['to']:
        to = lift['arc']['to']; zt = L['pts'][to['hand']][2] + to.get('up', 0.0) * L['arm']; P1 = to['plane']; e_fix = lift.get('elbow', 0.0); e_fix = e_fix if isinstance(e_fix, (int, float)) else e_fix[1]
        lo, hi = 20.0, 120.0
        for _ in range(40):
            mid = (lo + hi) / 2; f, a = dir_to_angles(mid, P1); q = np.array([f, a, 0, e_fix, 0, 0, 0]); z = fs.run(q)['fist']['L'][2]
            lo, hi = (mid, hi) if z < zt else (lo, mid)
        lift['_arc_top_elev'] = (lo + hi) / 2
    return lift

def path_goal(sk, L, lift, u, P):
    """the goal of the file at progress u as the path solver wants it: fist goal, handle axis (a bar: along x), shoulder rise, head script"""
    g = make_goal(sk, L, lift, u); return {'u': float(u), 'F': g.fist.copy(), 'a': np.array([1.0, 0.0, 0.0]), 'elev': float(min(6.0, g.lift_px or 0.0)), 'prot': 0.0, 'neck': float(g.neck), 'hang': float(P.get('hang', 0.0))}
def solve_by_path(sk, L, lift, fpr):
    import rep
    P = lift['path_solver']; T = lift.get('tempo', [0, 7, 1, 8, 0]); us = [tempo_u(i / fpr, T) for i in range(fpr)]
    P = dict(P, frames_up=fpr * T[1] / float(sum(T)), fpr=fpr, tempo=list(T))
    if lift.get('route'): goal_fn, info = press_route(sk, L, lift, lift['route'], P.get('e_min', 0.0), lift['implement'].get('width', 0.0))
    else: goal_fn, info = (lambda u: path_goal(sk, L, lift, u, P)), {}
    out = rep.solve_rep(sk, goal_fn, us, P); out['route_info'] = info
    return {'lift': lift.get('id'), 'variant': lift.get('variant'), 'body': sk['id'], 'fpr': fpr, 'frames': out['frames'], 'report': out['report'], 'resolved': {k: lift[k] for k in lift if k.startswith('_')}, 'nfk': 0, 'solver': 'path', 'route_info': out['route_info'], 'fine': out.get('fine')}

def solve_by_arm(sk, L, lift, fpr):
    """round 6: a lift that says gear / mover / from / to is solved by the general arm rules: arm.plan_path (the fist path, H1 to H8), the one cost rep.arm_cost (H4), the whole-rep search, and (A4) the rep stored as a CURVE in time
    (knots, time law, rep length: arm.solve_curve). 'frames' are the curve sampled at 24 x rep length pictures (arm.sample_curve); the curve stays in track['curve'] for anyone who samples it at another rate (rep.pose_at)."""
    import arm, rep
    impl = lift['implement']; bar = impl.get('type') in ('bar', 'bar_short'); fine_ = None
    if arm.is_sweep(lift):          # A8, H7: a free dumbbell with something still: ONE joint is swept, no search (arm.sweep_path)
        fine_ = arm.sweep_path(sk, L, lift); goal_fn, info = None, fine_[4]
    else: goal_fn, info = arm.plan_path(sk, L, lift, width=(impl.get('width') if bar else None))
    P = arm.search_P(info['tw']); c, notes, cost = arm.solve_curve(sk, L, lift, goal_fn, P, eff=lift_weight(sk, lift) / default_weight(sk, lift), fine=fine_); tw = tuple(P['twist_range']); tr_ = {'curve': c}; frames = arm.sample_curve(sk, tr_, tw)
    for f in frames: f['reach'] = 0.0
    report = list(notes)
    for what, key, thr in (('goal moved to the nearest reachable point', 'pull_px', 0.05), ('joint limit excess', 'lim_excess_deg', 0.05)):
        fr = [i for i, f in enumerate(frames) if f[key] > thr]
        if fr: report.append({'what': what, 'by': round(max(frames[i][key] for i in fr), 2), 'unit': 'px' if key == 'pull_px' else 'deg', 'frames': fr})
    ri = {k: (v.tolist() if isinstance(v, np.ndarray) else v) for k, v in info.items() if k in ('length', 'zend', 'width', 'grip', 'F0', 'F1')}
    return {'lift': lift.get('id'), 'variant': lift.get('variant'), 'body': sk['id'], 'fpr': len(frames), 'frames': frames, 'report': report, 'resolved': {}, 'nfk': 0, 'solver': 'arm', 'route_info': ri, 'curve': c, 'fine': [track_pose(k) for k in c['knots']], 'fine_u': c['knot_u']}

def _solve_lift(sk, lift, variant=None, fpr=None, relax=True):
    """-> track dict {'lift', 'body', 'frames': [{'t','u','q':{IDX},'neck','fist':[L],'fist_err'}], 'report': [...]}"""
    lift = load_lift(lift, variant) if not isinstance(lift, dict) or variant else copy.deepcopy(lift)
    fpr = FPR if fpr is None else fpr
    L = landmarks(sk)
    if lift.get('mover'): return solve_by_arm(sk, L, lift, fpr)          # round 6: the general arm rules (families.json _arm)
    lift = prepare_lift(sk, L, lift)
    if lift.get('solver') == 'path': return solve_by_path(sk, L, lift, fpr)          # step 4: the whole rep as one path (rep.py), not frame by frame
    fs = FrameSolver(sk, L, lift); T = lift.get('tempo', [2, 6, 2, 11, 1])
    us = [tempo_u(i / fpr, T) for i in range(fpr)]; uniq = sorted(set(round(u, 6) for u in us)); sol = {}; report = []; qprev = None; widen = 0.0
    for u in uniq:
        g = make_goal(sk, L, lift, u)
        if qprev is None:         # first frame: several seeds, the cheapest natural pose wins
            best = None
            for s in SEEDS:
                q, c = fs.solve(g, s, None)
                if best is None or c < best[1] - 1e-9: best = (q, c)
            q, c = best
        else: q, c = fs.solve(g, qprev, qprev)
        err = fs.fist_error(q, g)
        for _p in range(3):
            if err <= 0.02 or g.fist is None: break
            q, c = fs.solve(g, q, qprev, iters=30); e_new = fs.fist_error(q, g); stuck = e_new > err - 1e-3; err = e_new
            if stuck: break                                                  # no progress: more passes only cost time (step 0)
        if relax and err > 0.05 and g.fist is not None:
            note = None
            impl = lift.get('implement', {})
            if impl.get('type') in ('bar', 'bar_short') and g.mask[0]:           # 2. widen the bar
                g2 = make_goal(sk, L, lift, u, widen=10.0); q2, c2 = fs.solve(g2, q, qprev, iters=30); widen_ok = fs.fist_error(q2, g2) <= 0.05      # 10 px does not help -> no smaller widening does (saves 9 solves)
                for wid in (np.arange(1.0, 10.01, 1.0) if widen_ok else []):
                    g2 = make_goal(sk, L, lift, u, widen=wid); q2, c2 = fs.solve(g2, q, qprev, iters=30); e2 = fs.fist_error(q2, g2)
                    if e2 <= 0.05: q, g, err = q2, g2, e2; note = {'what': 'grip widened', 'by': float(wid), 'unit': 'px'}; break
            if note is None:                                                       # 3. move the goal to the nearest reachable point
                note = {'what': 'goal moved to the nearest reachable point', 'by': round(err, 2), 'unit': 'px'}
            report.append(dict(u=u, **note))
        sol[u] = (q.copy(), g, err); qprev = q
    frames = []
    for i in range(fpr):
        u = round(us[i], 6); q, g, err = sol[u]; R = fk.fk(sk, arm_pose(q, g.neck), limits='report')
        frames.append({'t': i / fpr, 'u': u, 'q': {k: float(q[j]) for j, k in enumerate(IDX)}, 'neck': g.neck, 'fist': [float(v) for v in R['fist']['L']], 'fist_err': float(err), 'lim': R['violations']})
    # the reach report: relax notes per u are listed once with the frames they apply to
    for rp in report: rp['frames'] = [i for i, f in enumerate(frames) if abs(f['u'] - rp['u']) < 1e-5]
    return {'lift': lift.get('id'), 'variant': lift.get('variant'), 'body': sk['id'], 'fpr': fpr, 'frames': frames, 'report': report, 'resolved': {k: lift[k] for k in lift if k.startswith('_')}, 'nfk': fs.nfk}

def track_pose(frame):
    """a track frame -> the full body-term pose for fk.fk"""
    q = [frame['q'][k] for k in IDX]; p = arm_pose(q, frame['neck'], tuple(frame.get('wrist', (0.0, 0.0))))
    sp = frame.get('spine')
    if sp:                                                    # press_lean: the torso leans back (belly and chest joints), the arms ride on the chest: the arm goals stay in the body frame
        p['j_belt'] = {'flexion_extension': sp['j_belt']}; p['j_chest'] = {'flexion_extension': sp['j_chest']}
    ln = frame.get('lean')
    if ln:                                                    # step 11: the whole body leans about the ankle line, the shoes stay flat
        t = ln['translate']; p['pelvis'] = {'translate_x': t[0], 'translate_y': t[1], 'translate_z': t[2], 'flexion_extension': ln['theta']}
        for s_ in 'LR': p['ankle_' + s_] = {'dorsiflexion_plantarflexion': ln['theta']}
    lg = frame.get('legs')
    if lg:                                                    # round 4b: the leg chain (soft knee, hip and ankle joints); `lean` then holds the hip hinge (pelvis flexion) and the pelvis translate that plants the feet
        for s_ in 'LR': p['hip_' + s_] = {'flexion_extension': lg['hip']}; p['knee_' + s_] = {'flexion': lg['knee']}; p['ankle_' + s_] = {'dorsiflexion_plantarflexion': lg['ankle']}
    return p
def leg_pose(sk, t, k, H):
    """round 4b, the leg chain. t = leg lean (the line ankle -> hip turns about the ankle, + forward, deg), k = soft knee (deg), H = hip hinge (pelvis and everything above turn about the hip joints, + forward, deg).
    Shin leans forward t + k/2, thigh t - k/2 (thigh and shin are equally long, so soft knees alone keep the hip over the ankle): hip joint flexion = H - t + k/2, knee = k, ankle dorsiflexion = t + k/2 (the shoe stays flat).
    The pelvis moves so that the ankle joint stays on its rest place (closed form on three joints). -> {'legs': {knee, hip, ankle}, 'lean': {theta: H, translate}}"""
    J = sk['J']; hp, kn, an, pv = J['hip_L'], J['knee_L'], J['ankle_L'], J['pelvis']; r = math.radians; hipw = pv + fk.rx(r(H)) @ (hp - pv); Rt = fk.rx(r(H)) @ fk.rx(-r(H - t + k / 2))
    knw = hipw + Rt @ (kn - hp); anw = knw + Rt @ fk.rx(r(k)) @ (an - kn); tr_ = an - anw
    return {'legs': {'knee': float(k), 'hip': float(H - t + k / 2), 'ankle': float(t + k / 2)}, 'lean': {'theta': float(H), 'translate': [0.0, float(tr_[1]), float(tr_[2])]}}
def load_all(dir_=LIFTS_DIR): return {f[:-5]: os.path.join(dir_, f) for f in sorted(os.listdir(dir_)) if f.endswith('.json')}

# ---------------------------------------------------------------- step 6: the press bar routed round the head, built from landmarks of the body (families.json: press_load / bar / route)
def press_route(sk, L, lift, R, e_min, width):
    """-> goal_fn(u): the bar's fist path of a press, a polyline of three legs, parametrised by its length (u = share of the length; the timing is the re-timing's job).
    1 start on the collar (a little in front of the chest); 2 straight up in front of the face (never closer than bar radius + gap to the face); 3 a round corner over the brow; 4 back and up to the lockout:
    `lock_behind` px behind the shoulder joint, as high as the arm reaches with `e_min` deg left in the elbow (the height is the REACH of this body, not a typed number). Also returns an info dict."""
    hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); J = sk['J']; import ik; gap = BAR_R + R['gap']; xs = [tuple(w) for w in R['x']] if R.get('x') else [(0.0, width / 2.0), (1.0, width / 2.0)]          # x: the half spacing of the hands in sw units over u (a bar: constant; a dumbbell: out, then in)
    floor = (float(hb['x'][1]) + R['inner_reach'] + R['gap']) if R.get('inner_reach') else 0.0          # a dumbbell: its inner plate never closer to the head than gap (thin bodies: the hands go wider than the waypoints)
    def xat(u): return -max(float(np.interp(u, [w[0] for w in xs], [w[1] for w in xs])) * L['sw'], floor)
    x = xat(1.0)
    y0 = L['chest_front'] - R['start_fwd'] * L['arm']; yf = min(y0, L['face_front'] - gap); z0 = L['pts']['collar'][2] + R['start_up'] * L['arm']; z1 = float(hb['z'][1]) + gap
    rise = R['rise']; S = J['shoulder_L'] + np.array([0.0, -R.get('prot_top', 0.0), rise]); yl = float(S[1]) + R['lock_behind']; lo_, hi_ = float(S[2]), float(S[2]) + 2.5 * L['arm']
    for _ in range(40):                                                                         # the highest fist the arm reaches with e_min left in the elbow
        mid = (lo_ + hi_) / 2; lo_, hi_ = (lo_, mid) if ik.arm_ik(sk, np.array([x, yl, mid]), np.array([1.0, 0, 0]), 0.0, rise, R.get('prot_top', 0.0), e_min=R.get('lock_e_min', e_min), iters=3)['short'] else (mid, hi_)
    z2 = lo_
    def unit2(v): return v / np.linalg.norm(v)
    P0, P1, P2 = np.array([yf, z0]), np.array([yf, z1]), np.array([yl, z2]); c = R['corner']
    a_, b_ = P1 + unit2(P0 - P1) * c, P1 + unit2(P2 - P1) * min(c, 0.45 * np.linalg.norm(P2 - P1))                       # round the corner over the brow (quadratic Bezier)
    pts = [P0 + (a_ - P0) * t for t in np.linspace(0, 1, 30)] + [(1 - t) ** 2 * a_ + 2 * t * (1 - t) * P1 + t * t * b_ for t in np.linspace(0, 1, 30)[1:]] + [b_ + (P2 - b_) * t for t in np.linspace(0, 1, 30)[1:]]
    pts = np.array(pts); cum = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    def goal_fn(u):
        s = min(1.0, max(0.0, u)) * cum[-1]; y = float(np.interp(s, cum, pts[:, 0])); z = float(np.interp(s, cum, pts[:, 1]))
        return {'u': float(u), 'F': np.array([xat(u), y, z]), 'a': np.array([1.0, 0.0, 0.0]), 'elev': rise * smooth((u - R['rise_from']) / (R['rise_to'] - R['rise_from'])), 'prot': R.get('prot_top', 0.0) * smooth((u - R.get('prot_from', 0.6)) / (1.0 - R.get('prot_from', 0.6))),
                'neck': R.get('head_fwd', 0.0) * smooth((u - R.get('head_from', 0.8)) / max(1e-6, 1.0 - R.get('head_from', 0.8))), 'hang': 0.0}
    return goal_fn, {'P0': P0, 'P1': P1, 'P2': P2, 'length': float(cum[-1]), 'lockout_z': float(z2), 'head_top_z': float(hb['z'][1]), 'face_front': float(L['face_front'])}

# ---------------------------------------------------------------- step 8b: one smooth branch of the shoulder numbers along each track
NORMALISE = True
def normalise_branch(sk, tr, tol=1e9):
    """the shoulder pose has two equal Euler answers (flex, abd, rot) and (-(180 - flex), abd + 180, rot + 180). Walk the frames and keep, of the answers inside the limits as well as the best one (within tol deg; default: any, because the limit sets the branch near rot +-90 and that is what makes the numbers jump), the one nearest the previous frame, so the stored numbers change smoothly. The pose does not change (same rotation); frame 0 is the start."""
    import ik, rep
    w = lambda x: (x + 180.0) % 360.0 - 180.0; prev = None
    for f in tr['frames']:
        q = f['q']; R = fk.ry(math.radians(q['abd'])) @ fk.rx(-math.radians(q['flex'])) @ fk.rz(math.radians(q['rot'])); A, B = ik.euler_both(R)
        c = [(float(q['flex']), float(q['abd']), float(q['rot'])), tuple(A), tuple(B)]; ex = [rep.sh_excess(b, (-90.0, 90.0)) for b in c]; lim = min(ex) + tol; ok = [b for b, e in zip(c, ex) if e <= lim]
        if prev is None: br = ok[0]
        else: br = min(ok, key=lambda b: sum(abs(w(x - y)) for x, y in zip(b, prev)))
        f['q']['flex'], f['q']['abd'], f['q']['rot'] = [float(x) for x in br]; prev = br
    return tr
# ---------------------------------------------------------------- step 11: balance. After the arm solve the whole body leans about the ankle line (the arm goals live in the body's frame: the arm solve is untouched)
BALANCE = True
def lean_of(sk, theta):
    """-> (pelvis translate, theta): the pelvis root turns by theta (deg, + = forward) about the line through the ankles"""
    J = sk['J']; A = np.array([0.0, J['ankle_L'][1], J['ankle_L'][2]]); t = (fk.rx(math.radians(theta)) - np.eye(3)) @ (J['pelvis'] - A); return [float(v) for v in t]
def balance_zone(sk, B):
    """comfort zone on the foot (y of the feet: toe is the smallest y): toe + zone_toe .. heel - zone_heel of the foot length"""
    sh = sk['parts']['shoe'].get('mesh_box', sk['parts']['shoe']['box']); y0, y1 = float(sh['y'][0]), float(sh['y'][1]); L_ = y1 - y0
    return y0 + B['zone_toe'] * L_, y1 - B['zone_heel'] * L_
def soft_excess(e, soft):
    """distance outside the zone with a soft edge: 0 inside, grows smoothly over `soft` px (no kink), then equals the distance"""
    a = abs(e); return e if a >= soft else e * (1.0 - (1.0 - a / soft) ** 2)
def default_weight(sk, lift):
    """round 6 section 6: the load of a lift as a share of the body weight, both hands together, when nobody says: base of the mover (a straight-arm raise = a shoulder mover with the elbow still) x 0.85 for dumbbells x the body factor
    (0.6 + 0.1 x muscle level) x (1 male, 0.75 female) x (1 - 0.05 x fat level). The numbers are in families.json _defaults."""
    D = FAMILY_RULES['_defaults']; m = lift['mover']; kind = 'raise' if (m in ('shoulder_abduction', 'shoulder_flexion') and lift.get('still') == 'elbow') else ('pull' if m in ('shoulder_abduction', 'shoulder_flexion') else m)
    body = (D['body_base'] + D['body_muscle'] * sk['muscle']) * (1.0 if sk['sex'] == 'M' else D['body_female']) * (1.0 - D['body_fat'] * sk['fat'])
    return D['weight_base'][kind] * (D['weight_dumbbell'] if lift['gear'] == 'dumbbell' else 1.0) * body
def lift_weight(sk, lift):
    """the weight the balance and the timing use: the lift file's (or the app's) 'weight', else the default of this body"""
    return float(lift['weight']) if lift.get('weight') is not None else default_weight(sk, lift)
def lift_share(lift, sk=None):
    """kept for the tests: the load of a lift as a share of the body weight (round 6: lift_weight; None without a body for a lift that says nothing)"""
    return lift_weight(sk, lift) if sk is not None else (float(lift['weight']) if lift.get('weight') is not None else None)
def total_com(R, itype, total=None):
    load = (R['fist']['L'] + R['fist']['R']) / 2; k = float(total)          # the load share of the lift (lift file load_share)
    return (R['com'] + k * load) / (1 + k)
def _smooth_loop(x, passes):
    x = np.array(x, float)
    for _ in range(passes): x = 0.25 * np.roll(x, 1) + 0.5 * x + 0.25 * np.roll(x, -1)
    return [float(v) for v in x]
# ---------------------------------------------------------------- round 4b, step T3: the technique yield (a weighted multi-joint yield; port of plan/load_balance/lb_tech.py solve_track + tech_pose)
def _tech_pose(sk, f, t=0.0, k=0.0, H=0.0, Lb=0.0, Lt=0.0):
    ff = dict(f, **leg_pose(sk, t, k, H)); ff['spine'] = {'j_belt': -Lb, 'j_chest': -Lt}; return track_pose(ff)
def _softcap(v, cap): return cap * math.tanh(v / cap) if cap else v
# ---------------------------------------------------------------- round 4c, step G4: the general standing rules, inputs (FAMILY_RULES['_standing'])
def standing_inputs(sk, frame, share, frame0=None, S=None, L=None):
    """pure function. For ONE frame of a standing lift, the soft-kneed UPRIGHT body (no hinge, no lean): where the load is carried and where it must be.
    s = how much the load is carried ON the skeleton: smooth((load z - shoulder joint z) / (band x arm length)) (0 hangs, 1 carried);  g = share / (share + k0) (strictness: a heavier load is held closer);
    support point P = s x load y + (1 - s) x centre of mass y (body + load); reference = s x mid-foot + (1 - s) x the centre of mass y of the rest frame (frame0, default this frame) pulled into the comfort zone;
    e = clearance offset = s x (load in front of the shoulder joint: shoulder y - load y, >= 0) x (1 - smooth((load z - head top z) / margin)).
    -> {s, g, e, load_y, load_z, com_y, P, ref}"""
    S = S or FAMILY_RULES['_standing']; L = L or landmarks(sk); J = sk['J']; zsh = float(J['shoulder_L'][2]); ysh = float(J['shoulder_L'][1]); hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); ztop = float(hb['z'][1])
    sh = sk['parts']['shoe'].get('mesh_box', sk['parts']['shoe']['box']); mid = (float(sh['y'][0]) + float(sh['y'][1])) / 2; lo, hi = balance_zone(sk, FAMILY_RULES['_balance'])
    def upright(f):
        R = fk.fk(sk, _tech_pose(sk, f, k=S['knee']), limits='off'); return float((R['fist']['L'][1] + R['fist']['R'][1]) / 2), float((R['fist']['L'][2] + R['fist']['R'][2]) / 2), float(total_com(R, None, share)[1])
    yl, zl, yc = upright(frame); c0 = upright(frame0 or frame)[2]; cref = min(hi, max(lo, c0)); s = smooth((zl - zsh) / (S['band'] * L['arm'])); g = share / (share + S['k0'])
    return {'s': s, 'g': g, 'e': max(0.0, ysh - yl) * s * (1.0 - smooth((zl - ztop) / S['margin'])), 'load_y': yl, 'load_z': zl, 'com_y': yc, 'P': s * yl + (1 - s) * yc, 'ref': s * mid + (1 - s) * cref}
def balance_posture(sk, tr, S=None, share=None):
    """round 4c: the general standing rules (families.json _standing) for ONE track of a standing lift. Per frame (standing_inputs: s, g, e, support point P, reference): the support point P = s x load + (1 - s) x centre of mass needs a shift c toward
    target = reference + (1 - g) x (P - reference). R4 the spine leans back only for clearance: it takes min(back shift, e): the upper back first (soft cap thoracic_cap), then the lower back (lumbar_cap); never forward. R3 the rest: the ankles (leg lean) take 1 - hip of it
    (soft cap ankle_cap), the hip hinge closes the shift exactly (Newton, 6 rounds; the levers are measured on fk). The five posture numbers (leg lean, hinge, lumbar, thoracic; the knee is the constant knee) get smooth_passes of 1-2-1 round the loop.
    Writes frame['legs'], frame['lean'] (theta = hinge, translate = pelvis move that plants the feet), frame['spine']. The arm solve is not touched."""
    S = S or FAMILY_RULES['_standing']; L = landmarks(sk); fr = tr['frames']; kn = float(S['knee']); share = float(share); out = []
    for f in fr:
        I = standing_inputs(sk, f, share, fr[0], S, L); s = I['s']; ref = I['ref']; P = I['P']; g = I['g']
        def val(**a):
            R = fk.fk(sk, _tech_pose(sk, f, k=kn, **a), limits='off'); return s * float((R['fist']['L'][1] + R['fist']['R'][1]) / 2) + (1 - s) * float(total_com(R, None, share)[1])
        yt = ref + (1 - g) * (P - ref); c = yt - P; a = dict(t=0.0, H=0.0, Lb=0.0, Lt=0.0)
        if c > 0 and I['e'] > 0:
            cc = min(c, I['e']); lev = val(Lt=1.0) - P; a['Lt'] = _softcap(cc / lev, S['thoracic_cap']); got = val(**a) - P; lev2 = val(**dict(a, Lb=1.0)) - val(**a); a['Lb'] = _softcap(max(0.0, cc - got) / lev2, S['lumbar_cap'])
        v = val(**a); lev = val(**dict(a, t=-1.0)) - v; a['t'] = -_softcap((1 - S['hip']) * (yt - v) / lev, S['ankle_cap']) if abs(lev) > 0.05 else 0.0
        for _ in range(6):
            v = val(**a); v2 = val(**dict(a, H=a['H'] + 0.1)); a['H'] += (yt - v) / ((v2 - v) / 0.1)
        out.append(a)
    n_ = int(S.get('smooth_passes', 2)); Sm = {q: _smooth_loop([o[q] for o in out], n_) for q in ('t', 'H', 'Lb', 'Lt')}
    for i, f in enumerate(fr):
        f.update(leg_pose(sk, Sm['t'][i], kn, Sm['H'][i])); f['spine'] = {'j_belt': -Sm['Lb'][i], 'j_chest': -Sm['Lt'][i]}; f.pop('hips_deg', None)
    tr['lean_max_deg'] = max(abs(f['lean']['theta']) for f in fr); return tr
def solve_lift(sk, lift, variant=None, fpr=None, relax=True):
    tr = _solve_lift(sk, lift, variant, fpr, relax)
    if NORMALISE: normalise_branch(sk, tr)
    ld = load_lift(lift, variant) if not isinstance(lift, dict) or variant else lift
    if BALANCE: balance_posture(sk, tr, None, lift_weight(sk, ld))      # round 4c: every lift is a standing lift: the general rules (families.json _standing)
    return tr
