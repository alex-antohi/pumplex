# engine/fk.py: STEP 0.2 of the lift engine (ENGINE-PROPOSAL.md 2a, 2b). Forward kinematics in plain numpy (no bpy): the app port can copy it.
# Input : a skeleton (skeletons/<body>.json, joint POSITIONS at rest) + a pose dict in BODY TERMS (joints.json axis names), degrees (px for slides).
#   pose = {'pelvis': {'translate_x': 0, ..., 'flexion_extension': 0, 'side_bend': 0, 'twist': 0}, 'j_belt': {...}, 'j_chest': {...}, 'neck': {...},
#           'scapula_L': {'elevation_depression','protraction_retraction','upward_rotation'}, 'shoulder_L': {'flexion_extension','abduction_adduction','internal_external_rotation'},
#           'elbow_L': {'flexion'}, 'forearm_twist_L': {'pronation_supination'}, 'wrist_L': {'flexion_extension','radial_ulnar_deviation'},
#           'hip_L': {...3}, 'knee_L': {'flexion'}, 'ankle_L': {'dorsiflexion_plantarflexion'}, same with _R}.   Missing = 0 (rest). The R side has the SAME values as L for a symmetric pose.
# Output (round 5 G1: hand_frame = the 4x4 of the hand the solver means, parts['hand_s'] = the hand MESH turned HAND_TURN deg about the forearm at the wrist; palm = the palm normal): fk() -> dict: 'joints' (world position of every joint), 'parts' (4x4: rest world coordinates -> posed world coordinates, per part, L/R as part_L / part_R),
#         'fist' + 'grip_axis' per hand, 'com' (centre of mass from the voxel weights), 'violations' (joint limits: clamped and listed, never silent), 'pose' (as used).
# Frame: X right (L = -X), Y back (face -Y), Z up, art px. Every joint matrix has the form M_j = M_parent . T(p) R T(-p): p = the joint's REST position, so a part keeps its
# rest-pose world coordinates and its transform is just M_j (the same as Blender's matrix_world . inverse(rest matrix)).
# Angle conventions (L side; the R side is the mirror S R S, S = diag(-1, 1, 1)):
#   spine / neck / pelvis: R = Rx(flexion) Ry(side_bend) Rz(-twist)       (flexion + = lean forward = -Y; side_bend + = toward R; twist + = turn toward L; twist innermost)
#   shoulder, hip       : R = Ry(abduction) Rx(-flexion) Rz(rotation)       (the old rig's ZXY: Ry then Rx then Rz about the limb; rotation + = internal, thumb toward the body)
#   elbow               : Rx(-flexion);  knee: Rx(+flexion);  ankle: Rx(-dorsiflexion)
#   forearm twist       : hand roll about the forearm's own z axis through the wrist = Rz(ROLL0 - p), p + = supination, p = 0 = thumb forward, ROLL0 = -90 (the old hand mesh is drawn
#                         overhand at rz 0). The forearm BLOCK takes half the twist (about the bone axis elbow -> wrist), the hand takes it all (see forearm_twist_share).
#   wrist               : R = Rz(roll) Ry(deviation) Rx(flexion)            (deviation + = ulnar = little-finger side = outward for the L hand)
#   scapula             : slide (0, -protraction, +elevation) in the chest frame, then upward_rotation = Ry(+ur) about the shoulder pivot (L)
import json, math, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
S = np.diag([-1.0, 1.0, 1.0])
GRIP_OLD = np.array([-1.5, -1.5, -4.5])      # fist centre in the L hand's own frame at rz 0 (gen_moves.py GRIP); R = S . GRIP
ROLL0 = -90.0                                 # old hand rz at engine twist 0 (thumb forward)
HAND_TURN = 90.0                              # round 5 G1: the hand MESH (drawn as a neutral hand: palm local +x, thumb edge local -y) is turned this many deg about the forearm axis at the wrist so that its palm is the solver's palm (local +y) and its thumb edge the handle axis (local +x). 0 = the old drawing
PALM = np.array([0.0, 1.0, 0.0])              # the palm normal of the hand the SOLVER means, in the L hand's own frame (left hand: palm = thumb x fingers); R = S . PALM
GRIP_AXIS = np.array([1.0, 0.0, 0.0])         # the bar runs along the hand's x axis (points toward the other hand at rest)

# ---------------------------------------------------------------- small matrices
def rx(a): c, s = math.cos(a), math.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a): c, s = math.cos(a), math.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a): c, s = math.cos(a), math.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def rot_axis(u, a):
    u = np.asarray(u, float) / np.linalg.norm(u); K = np.array([[0, -u[2], u[1]], [u[2], 0, -u[0]], [-u[1], u[0], 0]])
    return np.eye(3) + math.sin(a) * K + (1 - math.cos(a)) * (K @ K)
def piv(R, p, t=None):
    """4x4: rotate by R about the point p, then translate by t"""
    M = np.eye(4); M[:3, :3] = R; M[:3, 3] = p - R @ p + (0 if t is None else t); return M
def trans(t): M = np.eye(4); M[:3, 3] = t; return M
def dr(x): return math.radians(x)

# ---------------------------------------------------------------- loading
_JOINTS = None
def joints_spec():
    global _JOINTS
    if _JOINTS is None: _JOINTS = json.load(open(os.path.join(HERE, 'joints.json')))
    return _JOINTS
def load_skeleton(body='M04'):
    """a skeleton json (id like 'M04' or a path) -> dict with numpy arrays: joints, landmarks, part centres + weights"""
    path = body if os.path.exists(str(body)) else os.path.join(HERE, 'skeletons', body + '.json')
    return prepare(json.load(open(path)))
def prepare(sk):
    sk = dict(sk); sk['J'] = {k: np.array(v, float) for k, v in sk['joints'].items()}; sk['LM'] = {k: np.array(v, float) for k, v in sk['landmarks'].items()}
    cen, wt = {}, {}
    for name, p in sk['parts'].items():
        if name == 'shoulder_cap': continue                       # ball shared with upper_arm: not counted
        b = p.get('mesh_box', p['box']); c = np.array([sum(b[a]) / 2 for a in 'xyz'])
        if p['sides'] == 2: cen[name + '_L'] = c; cen[name + '_R'] = S @ c; wt[name + '_L'] = wt[name + '_R'] = float(p['voxels'])
        else: cen[name] = c; wt[name] = float(p['voxels'])
    sk['part_centre'] = cen; sk['part_weight'] = wt
    sk['com_rest_parts'] = sum(wt[k] * cen[k] for k in cen) / sum(wt.values())     # rest COM from box centres (compare sk['com'], measured from voxels)
    return sk

# ---------------------------------------------------------------- coupling rules (ENGINE-PROPOSAL 2b)
def euler_zxy(R):
    """inverse of R = Ry(a) Rx(b) Rz(c) -> (a, b, c) radians. Gimbal at b = +-90 (arm straight forward/back): c = 0 there."""
    b = math.asin(max(-1.0, min(1.0, -R[1, 2])))
    if abs(R[1, 2]) > 0.99999: return math.atan2(-R[2, 0], R[0, 0]), b, 0.0
    return math.atan2(R[0, 2], R[2, 2]), b, math.atan2(R[1, 0], R[1, 1])
def arm_elevation(flexion_deg, abduction_deg):
    """angle of the upper arm from straight down (deg), from the shoulder's ZXY angles"""
    return math.degrees(math.acos(max(-1.0, min(1.0, math.cos(dr(abduction_deg)) * math.cos(dr(flexion_deg))))))
def scapulohumeral(E, onset=30.0, ratio=1.0 / 3.0, top_px=6.0, top_deg=150.0):
    """scapulohumeral rhythm: upward rotation of the blade follows arm elevation E (deg from hanging, thorax-relative) about 1 : 2 once past `onset` (1 part blade to 2 parts arm
    of the elevation beyond the onset), and the blade rises up to `top_px` px at `top_deg`. Returns the scapula axes."""
    d = max(0.0, E - onset)
    return {'upward_rotation': d * ratio, 'elevation_depression': top_px * min(1.0, d / (top_deg - onset)), 'protraction_retraction': 0.0}
def scapula_protraction(flexion, reach_from=60.0, max_px=3.0):
    """reaching forward (arm flexion past `reach_from`) slides the blade forward, up to max_px; pulling back (flexion < 0, row end) slides it back"""
    if flexion >= 0: return max_px * min(1.0, max(0.0, flexion - reach_from) / (120.0 - reach_from))
    return -max_px * min(1.0, -flexion / 30.0)
def forearm_twist_share(total):
    """the twist is shared: half on the forearm block, half more on the hand (the hand block ends at the full twist, no snapped wrist). Returns (forearm_block, hand_extra). Round 5 G3 (default now): the forearm block turns the SAME way as the hand (the old sign turned it against the hand): rot_axis(bone, -half) below, so half = -total/2."""
    return -total / 2.0, -total / 2.0
def carrying_angle(sk):
    """the elbow carrying angle is a CONSTANT of the body, not an axis. In these skeletons it is in the rest geometry (the elbow sits 0.5 px outside the shoulder-wrist line):
    returns (deg of the rest geometry, textbook deg from joints.json for this sex). fk() uses the rest geometry unless carrying='textbook' (adds the difference as a fixed turn at the elbow)."""
    v = sk["J"]["wrist_L"] - sk["J"]["elbow_L"]
    geom = math.degrees(math.atan2(abs(v[0]), abs(v[2])))
    return geom, joints_spec()['joints']['elbow']['constants']['carrying_angle_deg'][sk['sex']]
def apply_coupling(sk, pose, rhythm=True, protraction=True):
    """fill the dependent values of a pose. The shoulder angles you pass are read as the arm's direction relative to the CHEST (humerothoracic). The scapula values are filled from
    the rhythm, and the shoulder angles are re-expressed relative to the turned blade, so the upper arm points where you asked. Returns a new pose."""
    out = {k: dict(v) for k, v in pose.items()}
    for s in 'LR':
        sh = out.get('shoulder_' + s, {}); fl = sh.get('flexion_extension', 0.0); ab = sh.get('abduction_adduction', 0.0); ro = sh.get('internal_external_rotation', 0.0)
        sc = out.setdefault('scapula_' + s, {})
        E = arm_elevation(fl, ab)
        if rhythm:
            r = scapulohumeral(E)
            sc['upward_rotation'] = r['upward_rotation']; sc['elevation_depression'] = r['elevation_depression']
            # the blade turn is Ry(ur) on the LEFT of the shoulder's ZXY product, so it is taken off the abduction angle exactly: Ry(ab) Rx(-fl) Rz(ro) = Ry(ur) Ry(ab - ur) Rx(-fl) Rz(ro)
            out.setdefault('shoulder_' + s, {})['abduction_adduction'] = ab - r['upward_rotation']
        if protraction: sc['protraction_retraction'] = scapula_protraction(fl)
    return out

# ---------------------------------------------------------------- limits
def apply_limits(pose, mode='clamp'):
    """mode 'clamp' (default): clamp to joints.json ranges and list every clamp; 'report': list only; 'off'. Returns (pose, violations); violation = (joint, axis, value, lo, hi)."""
    spec = joints_spec()['joints']; viol = []; out = {}
    for jn, vals in pose.items():
        base = jn[:-2] if jn[-2:] in ('_L', '_R') else jn
        ax = {a['name']: a for a in spec[base]['axes']} if base in spec else {}
        o = {}
        for an, v in vals.items():
            a = ax.get(an)
            if a is not None and mode != 'off' and base != 'pelvis':
                lo, hi = a['range']
                if v < lo - 1e-9 or v > hi + 1e-9:
                    viol.append((jn, an, v, lo, hi)); v = min(max(v, lo), hi) if mode == 'clamp' else v
            o[an] = v
        out[jn] = o
    return out, viol

# ---------------------------------------------------------------- forward kinematics
def fk(sk, pose, limits='clamp', carrying='skeleton'):
    pose, viol = apply_limits(pose, limits)
    J = sk['J']; LM = sk['LM']
    g = lambda j, a: dr(pose.get(j, {}).get(a, 0.0))
    G = lambda j, a: pose.get(j, {}).get(a, 0.0)
    def spine(j): return rx(g(j, 'flexion_extension')) @ ry(g(j, 'side_bend')) @ rz(-g(j, 'twist'))
    M = {}; W = {}
    t = np.array([G('pelvis', 'translate_x'), G('pelvis', 'translate_y'), G('pelvis', 'translate_z')])
    M['pelvis'] = piv(spine('pelvis'), J['pelvis'], t)
    M['j_belt'] = M['pelvis'] @ piv(spine('j_belt'), J['j_belt'])
    M['j_chest'] = M['j_belt'] @ piv(spine('j_chest'), J['j_chest'])
    M['neck'] = M['j_chest'] @ piv(spine('neck'), J['neck'])
    W['pelvis'] = M['pelvis'] @ np.append(J['pelvis'], 1)
    W['j_belt'] = M['pelvis'] @ np.append(J['j_belt'], 1); W['j_chest'] = M['j_belt'] @ np.append(J['j_chest'], 1); W['neck'] = M['j_chest'] @ np.append(J['neck'], 1)
    W['head_top'] = M['neck'] @ np.append(LM['head_top'], 1)
    fist = {}; axis = {}; parts = {}; hand_frame = {}; palm = {}
    for s in 'LR':
        cj = (lambda R: R) if s == 'L' else (lambda R: S @ R @ S)          # L-convention rotation -> this side
        sg = np.eye(3) if s == 'L' else S                                    # world vector -> L-convention vector
        n = lambda b: b + '_' + s
        sc = n('scapula'); sh = n('shoulder'); el = n('elbow'); ft = n('forearm_twist'); wr = n('wrist')
        slide = np.array([0.0, -G(sc, 'protraction_retraction'), G(sc, 'elevation_depression')])
        M[sc] = M['j_chest'] @ piv(cj(ry(g(sc, 'upward_rotation'))), J[sc], slide)
        M[sh] = M[sc] @ piv(cj(ry(g(sh, 'abduction_adduction')) @ rx(-g(sh, 'flexion_extension')) @ rz(g(sh, 'internal_external_rotation'))), J[sh])
        er = rx(-g(el, 'flexion'))
        if carrying == 'textbook':                                           # carrying angle as a fixed turn: textbook value minus what the rest geometry already has
            geom, tb = carrying_angle(sk); er = ry(dr(tb - geom)) @ er
        M[el] = M[sh] @ piv(cj(er), J[el])
        p = G(ft, 'pronation_supination'); half, _ = forearm_twist_share(p)
        bone = sg @ (J[wr] - J[el])
        M[ft] = M[el] @ piv(cj(rot_axis(bone, dr(-half))), J[el])          # forearm block: half the twist about the bone (elbow -> wrist)
        roll = dr(ROLL0 - p)                                                 # hand: all of it, about the forearm z axis through the wrist
        M[wr] = M[el] @ piv(cj(rz(roll) @ ry(g(wr, 'radial_ulnar_deviation')) @ rx(g(wr, 'flexion_extension'))), J[wr])
        grip = (GRIP_OLD if s == 'L' else S @ GRIP_OLD)
        fist[s] = (M[wr] @ np.append(J[wr] + grip, 1))[:3]
        axis[s] = M[wr][:3, :3] @ (GRIP_AXIS if s == 'L' else S @ GRIP_AXIS)
        W[sh] = M[sc] @ np.append(J[sh], 1); W[el] = M[sh] @ np.append(J[el], 1); W[wr] = M[el] @ np.append(J[wr], 1)
        W['fingertip_' + s] = M[wr] @ np.append(LM['fingertip_' + s], 1)
        hp, kn, an = n('hip'), n('knee'), n('ankle')
        M[hp] = M['pelvis'] @ piv(cj(ry(g(hp, 'abduction_adduction')) @ rx(-g(hp, 'flexion_extension')) @ rz(g(hp, 'internal_external_rotation'))), J[hp])
        M[kn] = M[hp] @ piv(cj(rx(g(kn, 'flexion'))), J[kn])
        M[an] = M[kn] @ piv(cj(rx(-g(an, 'dorsiflexion_plantarflexion'))), J[an])
        W[hp] = M['pelvis'] @ np.append(J[hp], 1); W[kn] = M[hp] @ np.append(J[kn], 1); W[an] = M[kn] @ np.append(J[an], 1); W['toe_' + s] = M[an] @ np.append(LM['toe_' + s], 1)
        hand_frame[s] = M[wr]; palm[s] = M[wr][:3, :3] @ (PALM if s == 'L' else S @ PALM)         # the hand the SOLVER means (gear, grip) ...
        Mh = M[wr] @ piv(cj(rz(dr(HAND_TURN))), J[wr]) if HAND_TURN else M[wr]                        # ... and the hand MESH, turned to match it (G1)
        parts.update({'shoulder_cap_' + s: M[sc], 'upper_arm_' + s: M[sh], 'forearm_' + s: M[ft], 'hand_' + s: Mh, 'thigh_' + s: M[hp], 'shin_' + s: M[kn], 'shoe_' + s: M[an]})
    parts.update({'head': M['neck'], 'chest': M['j_chest'], 'belly': M['j_belt'], 'pelvis': M['pelvis']})
    wt = sk['part_weight']; cen = sk['part_centre']; tot = sum(wt.values())
    com = sum(wt[k] * (parts[k] @ np.append(cen[k], 1))[:3] for k in wt) / tot
    return {'joints': {k: v[:3] for k, v in W.items()}, 'parts': parts, 'fist': fist, 'grip_axis': axis, 'hand_frame': hand_frame, 'palm': palm, 'com': com, 'violations': viol, 'pose': pose}

def fk_arm(sk, pose, s='L'):
    """the same numbers as fk() for ONE arm only (no legs, no parts, no centre of mass, no limit handling): 'fist', 'grip_axis' and the joints shoulder / elbow / wrist of side s. The solver's inner loop (about 5x faster)."""
    J = sk['J']; LM = sk['LM']
    g = lambda j, a: dr(pose.get(j, {}).get(a, 0.0)); G = lambda j, a: pose.get(j, {}).get(a, 0.0)
    def spine(j): return rx(g(j, 'flexion_extension')) @ ry(g(j, 'side_bend')) @ rz(-g(j, 'twist'))
    t = np.array([G('pelvis', 'translate_x'), G('pelvis', 'translate_y'), G('pelvis', 'translate_z')])
    Mp = piv(spine('pelvis'), J['pelvis'], t); Mb = Mp @ piv(spine('j_belt'), J['j_belt']); Mc = Mb @ piv(spine('j_chest'), J['j_chest'])
    cj = (lambda R: R) if s == 'L' else (lambda R: S @ R @ S); n = lambda b: b + '_' + s
    sc = n('scapula'); sh = n('shoulder'); el = n('elbow'); ft = n('forearm_twist'); wr = n('wrist')
    slide = np.array([0.0, -G(sc, 'protraction_retraction'), G(sc, 'elevation_depression')])
    Msc = Mc @ piv(cj(ry(g(sc, 'upward_rotation'))), J[sc], slide)
    Msh = Msc @ piv(cj(ry(g(sh, 'abduction_adduction')) @ rx(-g(sh, 'flexion_extension')) @ rz(g(sh, 'internal_external_rotation'))), J[sh])
    Mel = Msh @ piv(cj(rx(-g(el, 'flexion'))), J[el])
    p = G(ft, 'pronation_supination'); Mwr = Mel @ piv(cj(rz(dr(ROLL0 - p)) @ ry(g(wr, 'radial_ulnar_deviation')) @ rx(g(wr, 'flexion_extension'))), J[wr])
    grip = (GRIP_OLD if s == 'L' else S @ GRIP_OLD)
    return {'fist': {s: (Mwr @ np.append(J[wr] + grip, 1))[:3]}, 'grip_axis': {s: Mwr[:3, :3] @ (GRIP_AXIS if s == 'L' else S @ GRIP_AXIS)},
            'joints': {sh: (Msc @ np.append(J[sh], 1))[:3], el: (Msh @ np.append(J[el], 1))[:3], wr: (Mel @ np.append(J[wr], 1))[:3]}}
