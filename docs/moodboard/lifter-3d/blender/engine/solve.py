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
    """a lift file (round 6, DIAGNOSIS section 4): gear, mover, from, to, optional still / grip / width / weight, plus title and id. The palm side defaults from the mover (families.json _defaults: elbow flexion = under, else over). A 'variants' block of an older file is ignored."""
    L = json.load(open(path_or_dict)) if isinstance(path_or_dict, str) else copy.deepcopy(path_or_dict); L.pop('variants', None)
    if not L.get('mover'): raise ValueError('lift %s is not in the round 6 form (gear / mover / from / to)' % L.get('id'))
    D = FAMILY_RULES['_defaults']['grip']; L['implement'] = {'type': L['gear'], 'grip': L.get('grip') or (D['elbow'] if L['mover'] == 'elbow' else D['other'])}
    if 'width' in L: L['implement']['width'] = L['width']
    L.setdefault('family', 'arm'); L['_overrides'] = []; L['path_solver'] = copy.deepcopy(FAMILY_RULES['_path_solver']); return L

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

def grip_theta(impl, u):
    g = impl.get('grip', 'neutral')
    if isinstance(g, str): return GRIP_THETA[g]
    return pl([(w[0], GRIP_THETA[w[1]]) for w in g], u)
def solve_by_arm(sk, L, lift, fpr):
    """round 6: a lift that says gear / mover / from / to is solved by the general arm rules: arm.plan_path (the fist path, H1 to H8), the one cost rep.arm_cost (H4), the whole-rep search, and (A4) the rep stored as a CURVE in time
    (knots, time law, rep length: arm.solve_curve). 'frames' are the curve sampled at 24 x rep length pictures (arm.sample_curve); the curve stays in track['curve'] for anyone who samples it at another rate (rep.pose_at)."""
    import arm, rep
    impl = lift['implement']; bar = impl.get('type') in ('bar', 'bar_short'); fine_ = None
    if arm.is_sweep(lift):          # A8, H7: a free dumbbell with something still: ONE joint is swept, no search (arm.sweep_path)
        fine_ = arm.sweep_path(sk, L, lift); goal_fn, info = None, fine_[4]
    else:
        if not bar: lift, wi = arm.widen_dumbbells(sk, L, lift)          # a dumbbell grip the joints refuse widens to the nearest legal one (reported in the track)
        else: wi = {}
        goal_fn, info = arm.plan_path(sk, L, lift, width=(impl.get('width') if bar else None)); info.update(wi)
    P = arm.search_P(info['tw']); c, notes, cost = arm.solve_curve(sk, L, lift, goal_fn, P, eff=lift_weight(sk, lift) / default_weight(sk, lift), fine=fine_); tw = tuple(P['twist_range']); tr_ = {'curve': c}; frames = arm.sample_curve(sk, tr_, tw)
    for f in frames: f['reach'] = 0.0
    report = list(notes)
    for what, key, thr in (('goal moved to the nearest reachable point', 'pull_px', 0.05), ('joint limit excess', 'lim_excess_deg', 0.05)):
        fr = [i for i, f in enumerate(frames) if f[key] > thr]
        if fr: report.append({'what': what, 'by': round(max(frames[i][key] for i in fr), 2), 'unit': 'px' if key == 'pull_px' else 'deg', 'frames': fr})
    ri = {k: (v.tolist() if isinstance(v, np.ndarray) else v) for k, v in info.items() if k in ('length', 'zend', 'width', 'grip', 'F0', 'F1', 'xfac', 'feas_excess')}
    return {'lift': lift.get('id'), 'variant': lift.get('variant'), 'body': sk['id'], 'fpr': len(frames), 'frames': frames, 'report': report, 'resolved': {}, 'nfk': 0, 'solver': 'arm', 'route_info': ri, 'curve': c, 'fine': [track_pose(k) for k in c['knots']], 'fine_u': c['knot_u']}

def _solve_lift(sk, lift, variant=None, fpr=None, relax=True):
    """-> track dict {'lift', 'body', 'frames', 'report', 'curve', ...}: every lift file is the round 6 form (gear, mover, from, to): the general arm rules (solve_by_arm). The older frame-by-frame solvers are in plan/retired/."""
    lift = load_lift(lift, variant) if not isinstance(lift, dict) or variant else copy.deepcopy(lift)
    if not lift.get('mover'): raise ValueError('lift %s is not in the round 6 form (gear / mover / from / to)' % lift.get('id'))
    return solve_by_arm(sk, landmarks(sk), lift, FPR if fpr is None else fpr)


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

# ---------------------------------------------------------------- step 8b: one smooth branch of the shoulder numbers along each track
NORMALISE = True
STACK = True                  # K2 / K3 of the lockout stack (the test switches it off to compare with before)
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
    e = clearance offset (a load held out beyond the face front needs no layback: it fades over face_band x arm) = s x (load in front of the shoulder joint: shoulder y - load y, >= 0) x (1 - smooth((load z - head top z) / margin)).
    -> {s, g, e, load_y, load_z, com_y, P, ref}"""
    S = S or FAMILY_RULES['_standing']; L = L or landmarks(sk); J = sk['J']; zsh = float(J['shoulder_L'][2]); ysh = float(J['shoulder_L'][1]); hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); ztop = float(hb['z'][1]); yface = float(hb['y'][0])          # the face front (forward = smaller y)
    sh = sk['parts']['shoe'].get('mesh_box', sk['parts']['shoe']['box']); mid = (float(sh['y'][0]) + float(sh['y'][1])) / 2; lo, hi = balance_zone(sk, FAMILY_RULES['_balance'])
    def upright(f):
        R = fk.fk(sk, _tech_pose(sk, f, k=S['knee']), limits='off'); return float((R['fist']['L'][1] + R['fist']['R'][1]) / 2), float((R['fist']['L'][2] + R['fist']['R'][2]) / 2), float(total_com(R, None, share)[1])
    yl, zl, yc = upright(frame); c0 = upright(frame0 or frame)[2]; cref = min(hi, max(lo, c0)); s = smooth((zl - zsh) / (S['band'] * L['arm'])); g = share / (share + S['k0'])
    return {'s': s, 'g': g, 'e': max(0.0, ysh - yl) * s * (1.0 - smooth((zl - ztop) / S['margin'])) * (1.0 - smooth((yface - yl) / (S.get('face_band', 0.1) * L['arm']))), 'lock': s * smooth((zl - ztop) / S['margin']), 'load_y': yl, 'load_z': zl, 'com_y': yc, 'P': s * yl + (1 - s) * yc, 'ref': s * mid + (1 - s) * cref}
def balance_posture(sk, tr, S=None, share=None):
    """round 4c: the general standing rules (families.json _standing) for ONE track of a standing lift. Per frame (standing_inputs: s, g, e, support point P, reference): the support point P = s x load + (1 - s) x centre of mass needs a shift c toward
    target = reference + (1 - g) x (P - reference). R4 the spine leans back only for clearance: it takes min(back shift, e): the upper back first (soft cap thoracic_cap), then the lower back (lumbar_cap); never forward. R3 the rest: the ankles (leg lean) take 1 - hip of it
    (soft cap ankle_cap), the hip hinge closes the shift exactly (Newton, 6 rounds; the levers are measured on fk). The five posture numbers (leg lean, hinge, lumbar, thoracic; the knee is the constant knee) get smooth_passes of 1-2-1 round the loop.
    Writes frame['legs'], frame['lean'] (theta = hinge, translate = pelvis move that plants the feet), frame['spine']. The arm solve is not touched."""
    S = S or FAMILY_RULES['_standing']; L = landmarks(sk); fr = tr['frames']; kn = float(S['knee']); share = float(share); out = []; locks = []; ytop = []; Ss = []
    for f in fr:
        I = standing_inputs(sk, f, share, fr[0], S, L); s = I['s']; ref = I['ref']; P = I['P']; g = I['g']; locks.append(I['lock']); Ss.append(s)
        def val(**a):
            R = fk.fk(sk, _tech_pose(sk, f, k=kn, **a), limits='off'); return s * float((R['fist']['L'][1] + R['fist']['R'][1]) / 2) + (1 - s) * float(total_com(R, None, share)[1])
        yt = ref + (1 - g) * (P - ref); ytop.append(yt); c = yt - P; a = dict(t=0.0, H=0.0, Lb=0.0, Lt=0.0)
        if c > 0 and I['e'] > 0:
            cc = min(c, I['e']); lev = val(Lt=1.0) - P; a['Lt'] = _softcap(cc / lev, S['thoracic_cap']); got = val(**a) - P; lev2 = val(**dict(a, Lb=1.0)) - val(**a); a['Lb'] = _softcap(max(0.0, cc - got) / lev2, S['lumbar_cap'])
        v = val(**a); lev = val(**dict(a, t=-1.0)) - v; a['t'] = -_softcap((1 - S['hip']) * (yt - v) / lev, S['ankle_cap']) if abs(lev) > 0.05 else 0.0
        for _ in range(6):
            v = val(**a); v2 = val(**dict(a, H=a['H'] + 0.1)); a['H'] += (yt - v) / ((v2 - v) / 0.1)
        out.append(a)
    if STACK and max(locks) > 1e-3:          # K2 / K3 (DIAGNOSIS 'Lockout stack'): ONE correction found at the lockout frame, faded in with lock (the factor that already fades the layback); a lift whose load never rises over the head has lock 0 and is untouched
        top = max(range(len(fr)), key=lambda i: fr[i]['u']); ft = fr[top]; st = float(Ss[top]); b = dict(out[top]); b['Lb'] = b['Lt'] = 0.0; yt = ytop[top]
        def pose(**a): return fk.fk(sk, _tech_pose(sk, ft, k=kn, **a), limits='off')
        def val(**a):
            R = pose(**a); return st * float((R['fist']['L'][1] + R['fist']['R'][1]) / 2) + (1 - st) * float(total_com(R, None, share)[1])
        def off(**a):
            R = pose(**a); return float((R['fist']['L'][1] + R['fist']['R'][1]) / 2) - float(R['joints']['hip_L'][1])
        for _ in range(4):
            for _ in range(4):
                o = off(**b); o2 = off(**dict(b, H=b['H'] + 0.1)); b['H'] -= o / ((o2 - o) / 0.1)          # K2: the load straight over the hip joints
            v = val(**b)
            if v > yt + 1e-6: v2 = val(**dict(b, t=b['t'] + 0.1)); b['t'] = min(S.get('ankle_lock', 6.0), b['t'] + (yt - v) / ((v2 - v) / 0.1))          # K3: only when the stack is further behind mid-foot than g allows, the legs lean it forward
        dH = b['H'] - out[top]['H']; dt = b['t'] - out[top]['t']
        lt_ = _smooth_loop([lk * dt for lk in locks], int(S.get('leg_fade_passes', 16)))          # S3: the LEG part fades in over a wider ramp (extra 1-2-1 passes: it starts earlier than lock, s does not work: s is 1 from the rack on), so a heavy lockout keeps the leg step
        for o, lk, l_ in zip(out, locks, lt_): o['H'] += lk * dH; o['t'] += l_
        tr['stack'] = dict(dH=float(dH), dt=float(dt), lock_top=float(locks[top]))
    n_ = int(S.get('smooth_passes', 2)); Sm = {q: _smooth_loop([o[q] for o in out], n_) for q in ('t', 'H', 'Lb', 'Lt')}
    for i, f in enumerate(fr):
        f.update(leg_pose(sk, Sm['t'][i], kn, Sm['H'][i])); f['spine'] = {'j_belt': -Sm['Lb'][i], 'j_chest': -Sm['Lt'][i]}; f.pop('hips_deg', None)
    tr['lean_max_deg'] = max(abs(f['lean']['theta']) for f in fr); return tr
def solve_lift(sk, lift, variant=None, fpr=None, relax=True):
    tr = _solve_lift(sk, lift, variant, fpr, relax)
    if NORMALISE: normalise_branch(sk, tr)
    ld = load_lift(lift, variant) if not isinstance(lift, dict) or variant else lift
    if BALANCE:
        balance_posture(sk, tr, None, lift_weight(sk, ld))      # round 4c: every lift is a standing lift: the general rules (families.json _standing)
        level_head(sk, tr, ld['implement']['type'])
    return tr
def level_head(sk, tr, gtype=None, gap_min=1.0):
    """N1 eyes level (fix round): the neck turns the chest's tilt (hinge + belly + chest) back, so the head stays level on every frame: neck = the arm track's neck (a real reason to move the head; 0 on most lifts) - a x tilt, a = 1 (level) unless the implement needs the room:
    a is the largest fraction (0..1, bisection) that keeps the implement gap_min px off the head box (a = 0 is the head following the chest, which the arm path was planned for); a is the 3-frame minimum so it never jumps. The arm part stays in frame['neck_arm'].
    Without this the head followed the chest: it tipped back 9 deg at the top of the front raise. Inside the neck range."""
    import checks
    lo, hi = rng('neck', 'flexion_extension'); fr = tr['frames']; n = len(fr); tilt = []
    for f in fr:
        sp = f.get('spine') or {}; tilt.append((f.get('lean') or {}).get('theta', 0.0) + sp.get('j_belt', 0.0) + sp.get('j_chest', 0.0)); f['neck_arm'] = f['neck']
    neck = lambda i, a: float(min(hi, max(lo, fr[i]['neck_arm'] - a * tilt[i])))
    gap = lambda i, a: checks.gear_gap(sk, [fk.fk(sk, track_pose(dict(fr[i], neck=neck(i, a))), limits='off')], gtype, 'head')[0] if gtype else 9.0
    A = []
    for i in range(n):
        if gap(i, 1.0) >= gap_min: A.append(1.0); continue
        a0, a1 = 0.0, 1.0
        for _ in range(7):
            m = (a0 + a1) / 2
            if gap(i, m) >= gap_min: a0 = m
            else: a1 = m
        A.append(a0)
    A = [min(A[(i - 1) % n], A[i], A[(i + 1) % n]) for i in range(n)]
    for i, f in enumerate(fr): f['neck'] = neck(i, A[i])
    tr['head_level_a'] = [round(x, 3) for x in A]; return tr
