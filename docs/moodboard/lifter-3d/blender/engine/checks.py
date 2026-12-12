# engine/checks.py: STEP 0.4. The automatic checks (ENGINE-PROPOSAL 2h), moved out of animate.py, plus contacts, symmetry, visible, reach report.
# Needs Blender (bvhtree) only for the mesh checks; everything else is numpy. Run inside Blender (blender -b -P ...). Meshes are posed with fk.py's part matrices (posed = P_part . rest world coordinates).
# check_frames(sk, rig, poses, ...) -> dict with the SAME keys as frames_moves/checks.json (gear_overlap_faces, arm_into_body_px, range_violations, rules, speed_jump_ratio, bar_*) + new keys
#   (engine_range_flags, contacts, symmetry, visible, reach).  Frames: fk poses (12 per rep). rules by family name, see rules_for().
import math, os, sys
import numpy as np
import fk
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
S = np.diag([-1.0, 1.0, 1.0]); ZOFF = 16.0; GRIPS = {'L': np.array([-1.5, -1.5, -4.5]), 'R': np.array([1.5, -1.5, -4.5])}
SIDEPARTS = {'upper_arm': 'upper', 'forearm': 'fore', 'hand': 'hand', 'shoulder_cap': 'shoulder', 'thigh': 'thigh', 'shin': 'shin', 'shoe': 'shoe'}
def partmap(kind):
    m = {'head': 'M04_head', 'pelvis': 'shorts'}
    if kind == 'base3': m.update({'chest': 'torso_chest', 'belly': 'torso_belly'})
    else: m.update({'chest': 'M04_torso'})
    for part, o in SIDEPARTS.items():
        for s in 'LR': m[part + '_' + s] = o + '_' + s
    return m

class Rig:
    """rest world vertices + polygons of every body part of the open blend; gear meshes (local) made by gear.py"""
    def __init__(self, kind='base3'):
        import bpy, gear
        bpy.context.view_layer.update(); self.kind = kind; self.parts = {}
        for part, on in partmap(kind).items():
            o = bpy.data.objects[on]; n = len(o.data.vertices); v = np.zeros(n * 3); o.data.vertices.foreach_get('co', v); v = v.reshape(n, 3)
            M = np.array(o.matrix_world); self.parts[part] = (v @ M[:3, :3].T + M[:3, 3], [tuple(p.vertices) for p in o.data.polygons])
        self.gear = {}
        for k, f in (('bar', gear.make_barbell), ('bar_short', gear.make_bar_short), ('dumbbell', lambda: gear.make_dumbbell('db_tmp'))):
            o = f(); n = len(o.data.vertices); v = np.zeros(n * 3); o.data.vertices.foreach_get('co', v)
            self.gear[k] = (v.reshape(n, 3), [tuple(p.vertices) for p in o.data.polygons]); bpy.data.objects.remove(o)
        self.static = {}
    def posed(self, P):
        return {k: (v @ P[k][:3, :3].T + P[k][:3, 3] if k in P else v, f) for k, (v, f) in self.parts.items()}
def bvh(v, f):
    from mathutils.bvhtree import BVHTree
    return BVHTree.FromPolygons([tuple(x) for x in v], f)
RAYS = None
def inside(t, p):
    from mathutils import Vector
    global RAYS
    if RAYS is None: RAYS = [Vector(v).normalized() for v in ((0.5774, 0.5773, 0.5772), (-0.31, 0.83, -0.47), (0.12, -0.41, 0.9))]
    votes = 0
    for RAY in RAYS:
        o = Vector(p); n = 0
        for _ in range(30):
            loc, nor, idx, dist = t.ray_cast(o, RAY)
            if loc is None: break
            n += 1; o = loc + RAY * 1e-3
        votes += n % 2
    return votes >= 2

def place_bar(gl, gr):
    ax = gr - gl; w = float(np.linalg.norm(ax)); ax = ax / w; z = np.array([0, 0, 1.0]); y = np.cross(z, ax); y /= np.linalg.norm(y); zz = np.cross(ax, y)
    M = np.eye(4); M[:3, 0] = ax; M[:3, 1] = y; M[:3, 2] = zz; M[:3, 3] = (gl + gr) / 2; return M, w
def gear_world(rig, sk, R, gtype):
    """list of (verts world, faces) of the implement"""
    out = []
    if gtype in ('bar', 'bar_short'):
        M, _ = place_bar(R['fist']['L'], R['fist']['R']); v, f = rig.gear[gtype]; out.append((v @ M[:3, :3].T + M[:3, 3], f))
    elif gtype == 'dumbbell':
        v, f = rig.gear['dumbbell']
        for s in 'LR':
            M = R['hand_frame'][s] @ fk.trans(sk['J']['wrist_' + s] + GRIPS[s]); out.append((v @ M[:3, :3].T + M[:3, 3], f))
    return out

def rows_of(pose):
    """the six channels of the old checks (rx, ry, rz, el, wx, lift) from a body-term pose (L arm)"""
    sh = pose['shoulder_L']; return (-sh.get('flexion_extension', 0.0), sh.get('abduction_adduction', 0.0), sh.get('internal_external_rotation', 0.0), -pose['elbow_L'].get('flexion', 0.0),
                                      pose['wrist_L'].get('flexion_extension', 0.0), pose['scapula_L'].get('elevation_depression', 0.0))
def speed_checks(A):
    n = len(A); sp = [sum(abs(A[(i + 1) % n][c] - A[i][c]) for c in range(6)) for i in range(n)]; pk = max(sp) or 1.0
    return max(abs(sp[(i + 1) % n] - sp[i]) for i in range(n)) / pk, sp[0] / pk

def rules_for(name, A, Rs, gear_c, top=6, zo=ZOFF, SHW=None):
    """the old per-move rules of animate.py (names kept). Rs = fk results per frame."""
    rng_ = lambda v: max(v) - min(v); elb = [r['joints']['elbow_L'] for r in Rs]; wr = [r['joints']['wrist_L'] for r in Rs]; fist = [r['fist']['L'] for r in Rs]; r_ = lambda x, n=1: round(float(x), n)
    if name.startswith(('curl', 'hammer')):
        ew = [float(np.linalg.norm(p - elb[0])) for p in elb]
        return {'elbow_drift_px (<=4)': r_(max(ew), 2), 'upper-arm angle range (deg)': r_(max(rng_([a[0] for a in A]), rng_([a[1] for a in A]))), 'elbow flex start..top': [round(-A[0][3]), round(-min(a[3] for a in A))]}
    if name.startswith('raise') or name.startswith('front'):
        up = (wr[top] - SHW); up = up / np.linalg.norm(up)
        return {'elbow flex range (fixed, deg)': r_(rng_([a[3] for a in A]), 2), 'fist above shoulder joint px (<=0)': r_(max(p[2] for p in fist) - SHW[2]), 'fist above elbow px (<=0)': r_(max(f[2] - e[2] for f, e in zip(fist, elb))),
                'top arm elevation from down (deg)': r_(math.degrees(math.acos(max(-1, min(1, -up[2])))))}
    if name.startswith('press'):
        fz = wr[top] - elb[top]; tilt = math.degrees(math.acos(max(-1, min(1, abs(fz[2]) / max(np.linalg.norm(fz), 1e-6))))); head = [r['pose'].get('neck', {}).get('flexion_extension', 0.0) for r in Rs]
        return {'fist path x / y range px': [r_(rng_([p[0] for p in gear_c]), 2), r_(rng_([p[1] for p in gear_c]), 2)], 'forearm tilt from vertical at top (deg)': r_(tilt), 'top elbow bend (<=12)': r_(-A[top][3]),
                'fist z at top (old frame)': r_(gear_c[top][2] - zo), 'head tilt at top (|x|<=3)': r_(head[top]) + 0.0, 'head tilt back max': r_(-min(head)), 'lift max': r_(max(a[5] for a in A))}
    if name == 'shrug': return {'elbow flex range (deg)': r_(rng_([a[3] for a in A]), 2), 'arm joint range (deg)': r_(max(rng_([a[i] for a in A]) for i in range(3)), 2), 'shoulder lift px': r_(rng_([a[5] for a in A]), 2)}
    if name.startswith('upright'):
        return {'elbow above hand px at top (>=0)': r_(elb[top][2] - fist[top][2]), 'elbow z at top (old frame, -63..-56)': r_(elb[top][2] - zo), 'start pose rx/ry/tw': [round(A[0][0]), round(A[0][1]), round(A[0][2])]}
    return {}

def check_frames(sk, rig, poses, name, gtype=None, ranges='engine', body_mesh=True, top=6, zo=ZOFF, report=None, goals=None, wrist_open=None):
    """poses: 12 fk poses. gtype: bar | bar_short | dumbbell | None. ranges: 'legacy' (animate.py's) or 'engine' (+ joints.json clamps + the coupled limits). Returns a checks dict."""
    Rs = [fk.fk(sk, p, limits='report') for p in poses]; n = len(Rs); A = [rows_of(p) for p in poses]; out = {}
    SHW = sk['J']['shoulder_L'].copy()
    # (1) gear overlap and (2) arm into body, with real meshes
    if rig is not None and body_mesh:
        import time; t0 = time.time(); ovl = 0; frames_ovl = []; by = {}; pen = 0.0
        arm_keys = [k for k in rig.parts if k.startswith(('forearm_', 'hand_', 'upper_arm_'))]
        body_keys = [k for k in ('chest', 'belly', 'head', 'pelvis', 'thigh_L', 'thigh_R') if k in rig.parts]
        gobj_keys = [k for k in rig.parts if not k.startswith(('forearm_', 'hand_'))]
        for i, R in enumerate(Rs):
            P = rig.posed(R['parts']); cache = {}
            def B(k):
                if k not in cache: cache[k] = bvh(*P[k])
                return cache[k]
            if gtype:
                n_g = 0
                for gv, gf in gear_world(rig, sk, R, gtype):
                    gb = bvh(gv, gf)
                    for k in gobj_keys:
                        c_ = len(gb.overlap(B(k))); n_g += c_
                        if c_: by[k] = by.get(k, 0) + c_
                ovl += n_g
                if n_g: frames_ovl.append(i)
            worst = 0.0
            for s in 'LR':
                pts = []
                for pk_, step, zmax in (('forearm_', 7, None), ('hand_', 5, None), ('upper_arm_', 9, -8.0)):
                    v = P[pk_ + s][0][::step]; rv = rig.parts[pk_ + s][0][::step]; v = v[rv[:, 2] - sk['J']['shoulder_L'][2] < zmax] if zmax is not None else v; pts.append(v)   # old filter: LOCAL z of the upper arm mesh (origin = shoulder joint) < -8
                pts = np.concatenate(pts)
                for bk in body_keys:
                    bb = B(bk); bv = P[bk][0]; lo, hi = bv.min(0) - 0.5, bv.max(0) + 0.5; sel = pts[np.all((pts >= lo) & (pts <= hi), axis=1)]
                    from mathutils import Vector
                    for p in sel:
                        pv = Vector(p.tolist())
                        if inside(bb, pv):
                            loc, nor, idx, dist = bb.find_nearest(pv); worst = max(worst, dist)
            pen = max(pen, worst)
        out.update({'check_seconds': round(time.time() - t0, 1), 'gear_overlap_faces': ovl, 'gear_overlap_frames': frames_ovl, 'gear_overlap_with': by, 'arm_into_body_px': round(pen, 2)})
    # (3a) joint ranges
    bad = []
    for fi, (R, pose) in enumerate(zip(Rs, poses)):
        v = R['parts']['upper_arm_L'][:3, :3] @ np.array([0, 0, -1.0]); fl = math.degrees(math.atan2(-v[1], -v[2])); ab = math.degrees(math.asin(max(-1, min(1, -v[0])))); rx, ry, rz, el, wx, lift = A[fi]
        if -el < -0.5 or -el > 150.5: bad.append((fi, 'elbow %.0f' % -el))
        if fl > 180.5 or fl < -50: bad.append((fi, 'shoulder flexion %.0f' % fl))
        if ab < -45 or ab > 180.5: bad.append((fi, 'abduction %.0f' % ab))
        if abs(wx) > 70.5: bad.append((fi, 'wrist %.0f' % wx))
    out['range_violations'] = bad
    flags = []                                    # the engine's own, stricter, ranges: joints.json clamps + coupled limits
    import solve
    for fi, (R, pose) in enumerate(zip(Rs, poses)):
        for v in R['violations']: flags.append((fi, '%s %s %.1f outside %s..%s' % (v[0], v[1], v[2], v[3], v[4])))
        sh = pose['shoulder_L']; E = fk.arm_elevation(sh.get('flexion_extension', 0.0), sh.get('abduction_adduction', 0.0)); lo, hi = solve.rot_range(E); rot = sh.get('internal_external_rotation', 0.0)
        if rot < lo - 0.5 or rot > hi + 0.5: flags.append((fi, 'shoulder twist %.0f outside coupled range +-%.0f at elevation %.0f' % (rot, hi, E)))
        w = pose['wrist_L']
        wl = dict(solve.WRIST_LOAD)
        if wrist_open: wl = {'flexion_extension': (-max(12.0, wrist_open[0]), max(12.0, wrist_open[0])), 'radial_ulnar_deviation': (-max(8.0, wrist_open[1]), max(8.0, wrist_open[1]))}      # a lift that opens the wrist (row)
        for ax, (a, b) in wl.items():
            if w.get(ax, 0.0) < a - 0.5 or w.get(ax, 0.0) > b + 0.5: flags.append((fi, 'wrist %s %.0f not straight' % (ax, w.get(ax, 0.0))))
    out['engine_range_flags'] = flags
    # (3b) rules
    gc = []; widths = []; hd = []; tl = []
    for R in Rs:
        gl, gr = R['fist']['L'], R['fist']['R']
        if gtype in ('bar', 'bar_short'): gc.append((gl + gr) / 2); widths.append(float(np.linalg.norm(gr - gl))); hd.append(abs(gr[2] - gl[2])); tl.append(math.degrees(math.atan2(abs(gr[2] - gl[2]), abs(gr[0] - gl[0]))))
        else: gc.append(gl.copy())
    out['rules'] = rules_for(name, A, Rs, gc, top, zo, SHW)
    # (3c) smooth
    jump, s0 = speed_checks(A); out['speed_jump_ratio (<0.7)'] = round(jump, 2); out['speed_at_loop_start_vs_peak'] = round(s0, 2)
    out['bar_width_range'] = [round(min(widths), 2), round(max(widths), 2)] if widths else None
    out['bar_height_diff_max_px'] = round(max(hd), 2) if hd else None; out['bar_tilt_max_deg'] = round(max(tl), 2) if tl else None
    # new: contacts (fist on its goal), symmetry, visible, reach
    if goals is not None:
        e = [g for g in goals if g is not None]; out['contacts'] = {'fist_error_max_px': round(max(e), 3) if e else 0.0, 'feet': 'fixed (pelvis root, legs at rest): 0 px slide'}
    out['symmetry'] = {'fist_mirror_error_px': round(max(float(np.linalg.norm(S @ R['fist']['R'] - R['fist']['L'])) for R in Rs), 4)}
    vis = []
    for ang in (0, 45, 90, 135):
        a = math.radians(ang); c, s = math.cos(a), math.sin(a)
        pts = [R['fist'][k] for R in Rs for k in 'LR']
        if gtype: pts += [p for R in Rs for gv, gf in (gear_world(rig, sk, R, gtype) if rig is not None else []) for p in gv[::7]]
        for p in pts:
            x = c * p[0] - s * p[1]
            if abs(x) > 86 or p[2] > 13 or p[2] < -159: vis.append((ang, [round(float(v), 1) for v in p])); break
    out['visible'] = {'inside_frame_at_0_45_90_135': not vis, 'outside': vis}
    out['reach'] = report if report is not None else []
    return out

# ---------------------------------------------------------------- round 2 checks: grip roll, forearm lean, face visible at 90, balance, frame margin (extra_checks is called by run_lifts)
FRAME_TOP, FRAME_BOT, FRAME_HALF, FRAME_MARGIN = 15.0, -161.0, 88.0, 4.0          # lift_render: ZC -73, 176 px ortho
def extra_checks(sk, rig, poses, gtype, thetas, family_rules, impl_type, load_share=None):
    import solve
    Rs = [fk.fk(sk, p, limits='off') for p in poses]; out = {}
    # grip roll: angle between the hand's bar axis and where the grip wants it (over: toward the other hand; neutral: forward; under: away)
    errs = []
    for R, th in zip(Rs, thetas):
        ax = R['grip_axis']['L']; t = math.radians(th); want = -math.sin(t) * np.array([1.0, 0, 0]) + math.cos(t) * np.array([0, -1.0, 0]); errs.append(math.degrees(math.acos(max(-1, min(1, float(ax @ want))))))
    out['grip_roll_error_deg'] = [round(e) for e in errs]; out['grip_roll_error_max_deg'] = round(max(errs))
    # no frame jump (24 fps): the fist moves at most 5 px per frame; the biggest joint step is reported too
    steps = [float(np.linalg.norm(Rs[(i + 1) % len(Rs)]['fist']['L'] - Rs[i]['fist']['L'])) for i in range(len(Rs))]; out['fist_step_max_px (<=5)'] = round(max(steps), 1)
    A_ = [rows_of(p) for p in poses]; out['joint_step_max_deg'] = round(max(abs(A_[(i + 1) % len(A_)][c_] - A_[i][c_]) for i in range(len(A_)) for c_ in range(5)), 1)
    # forearm lean seen from the side (angle from vertical in the y/z plane)
    lean = []
    for R in Rs:
        fv = R['joints']['wrist_L'] - R['joints']['elbow_L']; fv = fv / np.linalg.norm(fv); lean.append(abs(math.degrees(math.atan2(fv[1], abs(fv[2]) + 1e-9))))
    out['forearm_lean_side_deg'] = [round(x) for x in lean]; out['forearm_lean_side_max_deg'] = round(max(lean))
    # face visible from the side (angle 90: the left arm is nearest the camera): share of the head's near-front vertices not hidden by the arm or the gear
    if rig is not None:
        vis = []
        for R in Rs:
            P = rig.posed(R['parts']); hv = P['head'][0]; c = (hv.min(0) + hv.max(0)) / 2; sel = hv[(hv[:, 0] < c[0] - 3) & (hv[:, 1] < c[1])][::6]
            occ = [bvh(*P[k]) for k in ('upper_arm_L', 'forearm_L', 'hand_L', 'shoulder_cap_L') if k in P] + [bvh(gv, gf) for gv, gf in (gear_world(rig, sk, R, gtype) if gtype else [])]
            from mathutils import Vector
            hid = 0
            for p in sel:
                o = Vector((float(p[0]) - 200.0, float(p[1]), float(p[2])))
                if any((lambda h: h[0] is not None and h[3] < 199.0)(t.ray_cast(o, Vector((1.0, 0, 0)))) for t in occ): hid += 1
            vis.append(1.0 - hid / max(1, len(sel)))
        out['face_visible_at_90'] = [round(v, 2) for v in vis]; out['face_visible_frames_ge_40pct'] = sum(1 for v in vis if v >= 0.4)
    # frame margin: gear and body must stay 4 px inside the picture at 0, 45, 90, 135; the camera is moved up by 'frame_shift_px' when the top is too tight
    zmax = -1e9; zmin = 1e9; xmax = 0.0
    for R in Rs:
        pts = [R['fist'][k] for k in 'LR']
        if rig is not None and gtype: pts += [p for gv, gf in gear_world(rig, sk, R, gtype) for p in gv[::5]]
        for p in pts:
            zmax = max(zmax, p[2]); zmin = min(zmin, p[2]); xmax = max(xmax, math.hypot(p[0], p[1]))
    shift = max(0.0, zmax - (FRAME_TOP - FRAME_MARGIN)); out['frame_shift_px'] = round(shift + 0.5, 0) if shift > 0 else 0.0
    out['frame_gear_top_px_below_edge'] = round(FRAME_TOP + out['frame_shift_px'] - zmax, 1); out['frame_side_px_to_edge'] = round(FRAME_HALF - xmax, 1)
    # balance: body COM (voxel weights) + load at the hands, seen from above, inside the feet footprint minus a margin at toe and heel (hard zone; the solver leans the body about the ankles to keep it in the comfort zone: step 11)
    bal = []; shoes = np.concatenate([rig.parts['shoe_L'][0], rig.parts['shoe_R'][0]]) if rig is not None else None
    if shoes is not None:
        x0, x1, y0, y1 = shoes[:, 0].min(), shoes[:, 0].max(), shoes[:, 1].min(), shoes[:, 1].max(); m = family_rules['_balance']['margin_of_foot_length'] * (y1 - y0); sh = float(load_share or 0.0)          # total load share of the lift (round 4c: lift file load_share)
        for R in Rs:
            body = np.array(R['com'], float)[:3]; load = (R['fist']['L'] + R['fist']['R']) / 2; tot = (body + sh * load) / (1 + sh)
            bal.append((float(tot[0]), float(tot[1])))
        ok = [(x0 <= x <= x1 and y0 + m <= y <= y1 - m) for x, y in bal]; rest = bal[0][1]
        out['balance'] = {'balanced_all_frames': all(ok), 'bad_frames': [i for i, o in enumerate(ok) if not o], 'com_y_range_px': [round(min(b[1] for b in bal), 1), round(max(b[1] for b in bal), 1)], 'foot_y_range_px': [round(float(y0 + m), 1), round(float(y1 - m), 1)], 'largest_com_shift_px': round(max(abs(b[1] - rest) for b in bal), 1), 'joints_moved_for_balance': 'pelvis lean + ankles turned back (solve.apply_balance)'}
        lean = [float(R['pose'].get('pelvis', {}).get('flexion_extension', 0.0)) for R in Rs]; n_ = len(lean); r0 = fk.fk(sk, {}, limits='off')
        out['balance'].update({'lean_deg_range': [round(min(lean), 2), round(max(lean), 2)], 'lean_within_6deg': max(abs(x) for x in lean) <= 6.0 + 1e-9, 'lean_step_max_deg': round(max(abs(lean[(i + 1) % n_] - lean[i]) for i in range(n_)), 2), 'lean_step_ok': max(abs(lean[(i + 1) % n_] - lean[i]) for i in range(n_)) <= 1.0, 'toe_slide_px': round(max(float(np.linalg.norm(R['joints'][j] - r0['joints'][j])) for R in Rs for j in ('toe_L', 'ankle_L')), 9)})
    return out

# ---------------------------------------------------------------- round 3 checks (plan step 1): honest numbers from fk only (no Euler-angle steps, no meshes, no bpy)
# Everything takes the track's poses (fk body-term poses, one per frame, the rep as a closed loop) and returns plain numbers. Part boxes stand in for the meshes.
ARM_BLOCKS = ('upper_arm_L', 'forearm_L', 'hand_L')
def geo_deg(Ra, Rb):
    """angle (deg) of the turn that takes rotation Ra to Rb"""
    return math.degrees(math.acos(max(-1.0, min(1.0, (float(np.trace(Ra.T @ Rb)) - 1.0) / 2.0))))
def step_checks(sk, poses, Rs=None):
    """turn_max_deg: biggest world turn of the upper arm / forearm / hand block between two neighbour frames (loop closed); fist_step_max_px; elbow and forearm-twist step; speed jump on the block turns"""
    Rs = Rs or [fk.fk(sk, p, limits='off') for p in poses]; n = len(Rs)
    turn = {k: [geo_deg(Rs[i]['parts'][k][:3, :3], Rs[(i + 1) % n]['parts'][k][:3, :3]) for i in range(n)] for k in ARM_BLOCKS}
    fist = [float(np.linalg.norm(Rs[(i + 1) % n]['fist']['L'] - Rs[i]['fist']['L'])) for i in range(n)]
    el = [abs(poses[(i + 1) % n]['elbow_L']['flexion'] - poses[i]['elbow_L']['flexion']) for i in range(n)]
    tw = [abs(poses[(i + 1) % n]['forearm_twist_L']['pronation_supination'] - poses[i]['forearm_twist_L']['pronation_supination']) for i in range(n)]
    sp = [sum(turn[k][i] for k in ARM_BLOCKS) for i in range(n)]; pk = max(sp) or 1.0; jump = max(abs(sp[(i + 1) % n] - sp[i]) for i in range(n)) / pk
    per = [max(turn[k][i] for k in ARM_BLOCKS) for i in range(n)]
    return {'turn_max_deg': round(max(per), 1), 'turn_by_block_deg': {k: round(max(v), 1) for k, v in turn.items()}, 'turn_per_frame_deg': [round(x, 1) for x in per], 'fist_step_max_px': round(max(fist), 2), 'fist_step_per_frame_px': [round(x, 2) for x in fist],
            'elbow_step_max_deg': round(max(el), 1), 'twist_step_max_deg': round(max(tw), 1), 'speed_jump_blocks': round(jump, 2)}
def shoulder_both_sets(pose):
    """the shoulder pose has two equal answers (flex, abd, rot) and (-(180 - ...), abd + 180, rot + 180): both, as (flex, abd, rot) in degrees"""
    sh = pose['shoulder_L']; R = fk.ry(math.radians(sh.get('abduction_adduction', 0.0))) @ fk.rx(-math.radians(sh.get('flexion_extension', 0.0))) @ fk.rz(math.radians(sh.get('internal_external_rotation', 0.0)))
    a, b, c = fk.euler_zxy(R); d = math.degrees; w = lambda x: (x + 180.0) % 360.0 - 180.0
    return (-d(b), d(a), d(c)), (w(-(180.0 - d(b))), w(d(a) + 180.0), w(d(c) + 180.0))
def _over(v, lo, hi): return max(0.0, lo - v, v - hi)
def _sh_excess(st, rot_rng):
    """same reading as rep.sh_excess: with flexion past 90 (second shoulder answer) abduction (-90, 45)"""
    spec = fk.joints_spec()['joints']; fl = next(x['range'] for x in spec['shoulder']['axes'] if x['name'] == 'flexion_extension'); ab = (-90.0, 45.0) if st[0] > 90.0 else next(x['range'] for x in spec['shoulder']['axes'] if x['name'] == 'abduction_adduction')
    return _over(st[0], *fl) + _over(st[1], *ab) + _over(st[2], *rot_rng)
def limit_excess(poses, wrist_lim=None):
    """per frame: degrees outside the joints.json ranges, the shoulder tested on BOTH angle sets (the better one counts). wrist_lim (flex, dev) = the wrist limits of the family (default: the ranges of joints.json). -> (list per frame, worst frame excess, list of (frame, what, excess))"""
    spec = fk.joints_spec()['joints']; rg = lambda j, a: next(x['range'] for x in spec[j]['axes'] if x['name'] == a); out = []; worst = []
    for i, p in enumerate(poses):
        sets = shoulder_both_sets(p); ex = []
        for st in sets: ex.append((_sh_excess(st, rg('shoulder', 'internal_external_rotation')), st))
        e_sh = min(ex)[0]; items = [('shoulder', e_sh), ('elbow', _over(p['elbow_L']['flexion'], *rg('elbow', 'flexion'))), ('forearm_twist', _over(p['forearm_twist_L']['pronation_supination'], *rg('forearm_twist', 'pronation_supination')))]
        wf, wd = p['wrist_L'].get('flexion_extension', 0.0), p['wrist_L'].get('radial_ulnar_deviation', 0.0)
        wl = wrist_lim or (rg('wrist', 'flexion_extension'), rg('wrist', 'radial_ulnar_deviation'))
        items += [('wrist_flexion', _over(wf, *wl[0])), ('wrist_deviation', _over(wd, *wl[1]))]
        out.append(round(sum(v for _, v in items), 1)); worst += [(i, k, round(v, 1)) for k, v in items if v > 0.05]
    return out, max(out), worst
def grip_check(Rs, rule, thetas=None, poses=None, top=None):
    """handle rule bar_axis: the hand's handle axis must lie on the line through the two fists (deg between them, both hands); with thetas (round 5 G4) also its SIDE: signed axis (over = toward the other hand, under = away, neutral = across) and the palm. handle rule forearm: the forearm twist within 10 deg of the grip value (joint range), the wrist straight (flexion 12, deviation 8).
    -> {'rule', 'max_deg' (bar_axis: angle to the bar; forearm: twist error), 'per_frame', 'pass'}"""
    top = top if top is not None else 0           # index of the top frame (u = 1): the numbers of the DIAGNOSIS are read there; max_deg is over all frames (step 9 asks for every frame)
    if rule == 'bar_axis':
        er = []; sg = []; pe = []; ang = lambda x, y: math.degrees(math.acos(max(-1.0, min(1.0, float(x @ y)))))
        for i, R in enumerate(Rs):
            line = R['fist']['R'] - R['fist']['L']; line = line / np.linalg.norm(line); er.append(max(math.degrees(math.acos(min(1.0, abs(float(R['grip_axis'][s] @ line))))) for s in 'LR'))
            if thetas is not None:                      # round 5 G4: the handle rule has a SIDE: over (theta -90): the thumb axis points toward the other hand, under (+90): away from it, neutral (0): across the line. The palm is the hand's own (fk 'palm'): palm = thumb x fingers (L), the reverse on R
                side = -math.sin(math.radians(thetas[i])); e_ = 0.0; p_ = 0.0
                for s in 'LR':
                    ax = R['grip_axis'][s]; toward = line if s == 'L' else -line
                    e_ = max(e_, ang(ax, (1.0 if side >= 0 else -1.0) * toward) if abs(side) > 0.5 else abs(90.0 - ang(ax, toward)))
                    fing = R['hand_frame'][s][:3, :3] @ np.array([0.0, 0.0, -1.0]); pw = np.cross(ax, fing) * (1.0 if s == 'L' else -1.0); p_ = max(p_, ang(R['palm'][s], pw / np.linalg.norm(pw)))
                sg.append(e_); pe.append(p_)
        out = {'rule': rule, 'max_deg': round(max(er), 1), 'top_deg': round(er[top], 1), 'per_frame': [round(x, 1) for x in er], 'pass': max(er) <= 2.0, 'pass_top': er[top] <= 2.0}
        if sg: out.update({'signed_max_deg': round(max(sg), 1), 'signed_top_deg': round(sg[top], 1), 'palm_err_max_deg': round(max(pe), 3), 'signed_pass': max(sg) <= 2.0 and max(pe) <= 0.05})
        return out
    spec = fk.joints_spec()['joints']; tr_ = next(x['range'] for x in spec['forearm_twist']['axes'] if x['name'] == 'pronation_supination'); er = []; wr = []
    for p, th in zip(poses, thetas):
        er.append(abs(p['forearm_twist_L']['pronation_supination'] - min(max(th, tr_[0]), tr_[1]))); w = p['wrist_L']; wr.append(max(0.0, abs(w.get('flexion_extension', 0.0)) - 12.0, abs(w.get('radial_ulnar_deviation', 0.0)) - 8.0))
    return {'rule': rule, 'max_deg': round(max(er), 1), 'top_deg': round(er[top], 1), 'per_frame': [round(x, 1) for x in er], 'wrist_excess_deg': round(max(wr), 1), 'pass': max(er) <= 10.0 and max(wr) <= 0.5, 'pass_top': er[top] <= 10.0 and wr[top] <= 0.5}
BAR_RADIUS, DB_HANDLE_R, DB_PLATE_R = 1.8, 1.6, 3.8
def _box_dist(sk, R, part, pts):
    """distance of world points to the posed part box (box in the part's rest coordinates: rigid, so exact)"""
    b = sk['parts'][part].get('mesh_box', sk['parts'][part]['box']); M = R['parts'][part]; inv = np.linalg.inv(M); P = (inv[:3, :3] @ pts.T).T + inv[:3, 3]
    lo = np.array([b['x'][0], b['y'][0], b['z'][0]]); hi = np.array([b['x'][1], b['y'][1], b['z'][1]]); d = np.maximum(np.maximum(lo - P, P - hi), 0.0); out = np.linalg.norm(d, axis=1)
    inside = np.all((P > lo) & (P < hi), axis=1)
    if inside.any(): out[inside] = -np.min(np.minimum(P[inside] - lo, hi - P[inside]), axis=1)
    return out
def gear_samples(R, gtype):
    """list of (world points, radius) of the implement: a bar = points along the line between the fists (radius 1.8); a dumbbell = handle (radius 1.6, +-9 along the hand axis) and the plates (3.8, 9..14), each hand"""
    if gtype in ('bar', 'bar_short'):
        a, b = R['fist']['L'], R['fist']['R']; return [(np.array([a + (b - a) * t for t in np.linspace(0, 1, 41)]), BAR_RADIUS)]
    out = []
    for s in 'LR':
        c, ax = R['fist'][s], R['grip_axis'][s]; out.append((np.array([c + ax * t for t in np.linspace(-9, 9, 7)]), DB_HANDLE_R)); out.append((np.array([c + ax * t for t in list(np.linspace(9, 14, 3)) + list(np.linspace(-14, -9, 3))]), DB_PLATE_R))
    return out
def gear_gap(sk, Rs, gtype, part):
    """smallest gap (px, negative = inside) between the implement and a body part box over the frames: -> (min, per frame)"""
    per = []
    for R in Rs:
        per.append(min(float((_box_dist(sk, R, part, pts) - rad).min()) for pts, rad in gear_samples(R, gtype)))
    return round(min(per), 2), [round(x, 2) for x in per]
def _hit_ellipse(o, d, lo, hi):
    """rays o + t d (local frame of a part) against the ELLIPTIC cylinder inscribed in the part box (axis z): True where a ray hits it at some 0 < t < 299"""
    c = np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2]); ax = np.array([(hi[0] - lo[0]) / 2, (hi[1] - lo[1]) / 2]); oo = (o[:, :2] - c) / ax; dd = d[:2] / ax
    A = float(dd @ dd); B = 2 * (oo @ dd); C = (oo * oo).sum(1) - 1.0; disc = B * B - 4 * A * C
    with np.errstate(divide='ignore', invalid='ignore'):
        r = np.sqrt(np.maximum(disc, 0)); e1 = (-B - r) / (2 * A) if A > 1e-12 else np.full(len(o), -np.inf); e2 = (-B + r) / (2 * A) if A > 1e-12 else np.full(len(o), np.inf)
        if A <= 1e-12: e1 = np.where(C <= 0, -np.inf, np.inf); e2 = np.where(C <= 0, np.inf, -np.inf)
        z1 = (lo[2] - o[:, 2]) / d[2] if abs(d[2]) > 1e-12 else np.where((o[:, 2] >= lo[2]) & (o[:, 2] <= hi[2]), -np.inf, np.inf); z2 = (hi[2] - o[:, 2]) / d[2] if abs(d[2]) > 1e-12 else np.where((o[:, 2] >= lo[2]) & (o[:, 2] <= hi[2]), np.inf, -np.inf)
    tn = np.maximum(e1, np.minimum(z1, z2)); tf = np.minimum(e2, np.maximum(z1, z2)); return (disc > 0) & (tn <= tf) & (tf > 0) & (tn < 299.0)
def face_free(sk, R, plate=None, forearm='box'):
    """share of the near front half of the head side (camera at -X) that the near (left) arm boxes, shoulder cap and the plate disc (radius) on the bar do not hide. Boxes, no meshes."""
    hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); ys = np.arange(hb['y'][0] + 0.5, (hb['y'][0] + hb['y'][1]) / 2, 1.0); zs = np.arange(hb['z'][0] + 2.5, hb['z'][1] - 2.0, 1.0)
    P = np.array([[hb['x'][0], y, z, 1.0] for y in ys for z in zs]); P = (R['parts']['head'] @ P.T).T[:, :3]; hid = np.zeros(len(P), bool)
    for k in ('upper_arm_L', 'forearm_L', 'hand_L', 'shoulder_cap_L'):
        nm = k[:-2]; b = sk['parts'][nm].get('mesh_box', sk['parts'][nm]['box']); M = R['parts'][k]; Rm = M[:3, :3]; t = M[:3, 3]
        o = (P - np.array([300.0, 0, 0]) - t) @ Rm; d = Rm.T @ np.array([1.0, 0, 0]); lo = np.array([b['x'][0], b['y'][0], b['z'][0]]); hi = np.array([b['x'][1], b['y'][1], b['z'][1]])
        if forearm == 'ellipse' and nm == 'forearm': hid |= _hit_ellipse(o, d, lo, hi); continue
        with np.errstate(divide='ignore', invalid='ignore'):
            t1 = (lo - o) / d; t2 = (hi - o) / d
        tn = np.nanmax(np.minimum(t1, t2), axis=1); tf = np.nanmin(np.maximum(t1, t2), axis=1); hid |= (tn <= tf) & (tf > 0) & (tn < 299.0)
    if plate is not None:
        f = R['fist']['L']; hid |= ((P[:, 1] - f[1]) ** 2 + (P[:, 2] - f[2]) ** 2 <= plate ** 2)
    return float(1.0 - hid.mean())
def face_checks(sk, Rs, us, plate=None):
    """face free (0..1) per frame (round 5: the forearm is the ELLIPSE inscribed in its box: a twisted box sticks its corners out, the drawn forearm is round); at the lockout frames (u >= 0.97), in the low half of the rep (u < 0.5: worst frame), frames under 40 % free"""
    f = [face_free(sk, R, plate, forearm='ellipse') for R in Rs]; top = [x for x, u in zip(f, us) if u >= 0.97]; low = [x for x, u in zip(f, us) if u < 0.5]
    return {'face_free_per_frame': [round(x, 2) for x in f], 'face_free_lockout_min': round(min(top), 2) if top else None, 'face_free_low_half_min': round(min(low), 2) if low else None, 'frames_under_40pct': sum(1 for x in f if x < 0.4)}
def round3_checks(sk, poses, us, gtype=None, rule=None, thetas=None, wrist_lim=None, plate=None, head_part='head'):
    """the whole new set for one track. us = progress u per frame (0 rest .. 1 top)."""
    Rs = [fk.fk(sk, p, limits='off') for p in poses]; out = step_checks(sk, poses, Rs)
    per, worst, items = limit_excess(poses, wrist_lim); out['limit_excess_max_deg'] = worst; out['limit_excess_items'] = items[:8]
    if rule: out['grip'] = grip_check(Rs, rule, thetas, poses, top=max(range(len(us)), key=lambda i: us[i]))
    if gtype: g, per_g = gear_gap(sk, Rs, gtype, head_part); out['gear_to_head_gap_px'] = g; c, _ = gear_gap(sk, Rs, gtype, 'chest'); out['gear_to_chest_gap_px'] = c
    out.update(face_checks(sk, Rs, us, plate)); return out

# ---------------------------------------------------------------- load balance (round 4, step L1): numbers only, from fk. Not wired into any solver.
def foot_y(sk, over_foot=0.5):
    """y of the world vertical line over the foot: toe + over_foot x foot length (0.5 = mid-foot; the toe has the smaller y)"""
    sh = sk['parts']['shoe'].get('mesh_box', sk['parts']['shoe']['box']); return float(sh['y'][0]) + over_foot * float(sh['y'][1] - sh['y'][0])
def load_y(R): return float((R['fist']['L'][1] + R['fist']['R'][1]) / 2)
def load_line_check(sk, Rs, us, over_foot=0.5, strict=1.0, upright_dist=None, tol=2.0, lock_tol=2.0):
    """the load (middle of the two fists) against the world vertical line over the foot. Limit: (1 - strict) x the largest distance an upright body would have + tol (strict 1: tol). Lockout stack (u >= 0.97): the load within lock_tol of the line.
    -> {'off_px': [min, max], 'max_abs_px', 'limit_px', 'ok', 'lockout_off_px', 'lockout_ok'}"""
    line = foot_y(sk, over_foot); off = [load_y(R) - line for R in Rs]; lim = (1.0 - strict) * (upright_dist or 0.0) + tol; top = [o for o, u in zip(off, us) if u >= 0.97]
    return {'off_px': [round(min(off), 2), round(max(off), 2)], 'max_abs_px': round(max(abs(o) for o in off), 2), 'limit_px': round(lim, 2), 'ok': max(abs(o) for o in off) <= lim,
            'lockout_off_px': round(max(abs(o) for o in top), 2) if top else None, 'lockout_ok': (max(abs(o) for o in top) <= lock_tol) if top else True}
def posture_checks(sk, frames, Rs, ankle_limit=7.0, ankle_step=2.0, spine_cap=10.0, spine_step=3.0, head_step=9.0, lockout_spine=0.5):
    """the posture of a track (frame['lean'] ankles, frame['spine'] belly + chest): ranges and steps (the loop closed), spine never forward and within its cap, head-top step, toe and ankle slide, lockout spine lean.
    -> dict of numbers + 'ok' (all lines)"""
    n = len(frames); th = [(f.get('lean') or {}).get('theta', 0.0) for f in frames]; sp = [-((f.get('spine') or {}).get('j_belt', 0.0) + (f.get('spine') or {}).get('j_chest', 0.0)) for f in frames]
    ht = [R['joints']['head_top'] for R in Rs]; r0 = fk.fk(sk, {}, limits='off'); us = [f['u'] for f in frames]
    st = lambda a: max(abs(a[(i + 1) % n] - a[i]) for i in range(n)); hs = max(float(np.linalg.norm(ht[(i + 1) % n] - ht[i])) for i in range(n)); sl = max(float(np.linalg.norm(R['joints'][j] - r0['joints'][j])) for R in Rs for j in ('toe_L', 'ankle_L', 'toe_R', 'ankle_R'))
    top = [s for s, u in zip(sp, us) if u >= 0.97]; out = {'ankle_deg': [round(min(th), 2), round(max(th), 2)], 'ankle_step_deg': round(st(th), 2), 'spine_back_deg': [round(min(sp), 2), round(max(sp), 2)], 'spine_step_deg': round(st(sp), 2),
        'head_step_px': round(hs, 2), 'toe_slide_px': float('%.2e' % sl), 'lockout_spine_deg': round(max(abs(s) for s in top), 2) if top else None}
    ok = {'ankle_limit': max(abs(x) for x in th) <= ankle_limit + 1e-9, 'ankle_step': st(th) <= ankle_step, 'spine_never_forward': min(sp) >= -0.05, 'spine_cap': max(sp) <= spine_cap + 0.2, 'spine_step': st(sp) <= spine_step, 'head_step': hs <= head_step, 'toe_slide': sl < 1e-6, 'lockout_spine': (max(abs(s) for s in top) <= lockout_spine) if top else True}
    out['lines'] = ok; out['ok'] = all(ok.values()); return out

# ---------------------------------------------------------------- round 4b, step T2: the leg lines of the posture (knee, joints, shoe flat, hip drop, steps, the lower body moves less than the upper body)
def leg_checks(sk, frames, Rs, press=False, knee_lo=5.0, knee_hi=15.0, leg_step=1.5, hinge_step=2.5, thoracic_step=2.1, drop_max=0.5):
    """frame['legs'] = {knee, hip, ankle} (deg; none = knee 0, hip 0, ankle = lean theta as before). Lines: knee inside knee_lo..knee_hi (a soft knee, never 0); hip / knee / ankle joints inside joints.json; shoe flat (toe - ankle vector unchanged, < 1e-6);
    hip drop <= drop_max px; steps per frame (leg lean, hinge, thoracic); press: hip travel <= 0.5 x shoulder travel (y). -> dict of numbers + 'lines' + 'ok'"""
    import solve
    n = len(frames); lg = [f.get('legs') or {'knee': 0.0, 'hip': 0.0, 'ankle': (f.get('lean') or {}).get('theta', 0.0)} for f in frames]; kn = [l['knee'] for l in lg]
    t = [l['ankle'] - l['knee'] / 2 for l in lg]; H = [(f.get('lean') or {}).get('theta', 0.0) for f in frames]; Lt = [-(f.get('spine') or {}).get('j_chest', 0.0) for f in frames]; r0 = fk.fk(sk, {}, limits='off')['joints']
    st = lambda a: max(abs(a[(i + 1) % n] - a[i]) for i in range(n))
    lim = {'hip': solve.rng('hip', 'flexion_extension'), 'knee': solve.rng('knee', 'flexion'), 'ankle': solve.rng('ankle', 'dorsiflexion_plantarflexion')}
    flat = max(float(np.linalg.norm((R['joints']['toe_' + s] - R['joints']['ankle_' + s]) - (r0['toe_' + s] - r0['ankle_' + s]))) for R in Rs for s in 'LR'); drop = max(float(r0['pelvis'][2] - R['joints']['pelvis'][2]) for R in Rs)
    hip_y = [float(R['joints']['pelvis'][1]) for R in Rs]; sh_y = [float(R['joints']['shoulder_L'][1]) for R in Rs]; hip_tr = max(hip_y) - min(hip_y); sh_tr = max(sh_y) - min(sh_y)
    out = {'knee_deg': [round(min(kn), 2), round(max(kn), 2)], 'leg_lean_deg': [round(min(t), 2), round(max(t), 2)], 'hinge_deg': [round(min(H), 2), round(max(H), 2)], 'leg_step_deg': round(st(t), 2), 'hinge_step_deg': round(st(H), 2), 'thoracic_step_deg': round(st(Lt), 2),
           'hip_joint_deg': [round(min(l['hip'] for l in lg), 2), round(max(l['hip'] for l in lg), 2)], 'ankle_joint_deg': [round(min(l['ankle'] for l in lg), 2), round(max(l['ankle'] for l in lg), 2)], 'shoe_flat': float('%.2e' % flat), 'hip_drop_px': round(drop, 2),
           'hip_travel_px': round(hip_tr, 2), 'shoulder_travel_px': round(sh_tr, 2)}
    ok = {'knee_5_15': min(kn) >= knee_lo - 1e-9 and max(kn) <= knee_hi + 1e-9, 'hip_joint': lim['hip'][0] <= min(l['hip'] for l in lg) and max(l['hip'] for l in lg) <= lim['hip'][1], 'knee_joint': lim['knee'][0] <= min(kn) and max(kn) <= lim['knee'][1],
          'ankle_joint': lim['ankle'][0] <= min(l['ankle'] for l in lg) and max(l['ankle'] for l in lg) <= lim['ankle'][1], 'shoe_flat': flat < 1e-6, 'hip_drop': drop <= drop_max, 'leg_step': st(t) <= leg_step, 'hinge_step': st(H) <= hinge_step, 'thoracic_step': st(Lt) <= thoracic_step}
    if press: ok['lower_body_moves_less'] = hip_tr <= 0.5 * sh_tr + 1e-9
    out['lines'] = ok; out['ok'] = all(ok.values()); return out

# ---------------------------------------------------------------- round 5, step G2: is the drawn hand the hand the solver means?
def hand_mesh_bump(body):
    """the thumb bump of the drawn L hand, from the voxel faces of live/<body>_voxels.bin (rest pose, relative to the wrist joint): the mean (x, y) of the faces in the most forward (min y) layer of the hand, minus the hand centre.
    The drawing is a neutral hand: the bump sits on the INNER side (+x) at the front (-y). -> (dx, dy) or None when there is no voxel file"""
    import struct, json
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'live', body + '_voxels.bin'); mp = p[:-4] + '.json'
    if not os.path.exists(p): return None
    b = open(p, 'rb').read(); meta = json.load(open(mp)); nparts, npal = struct.unpack_from('<HH', b, 4); off = 8 + 3 * npal; parts = []
    for i in range(nparts):
        name = b[off:off + 16].split(b'\0')[0].decode(); ox, oy, oz, nf = struct.unpack_from('<fffI', b, off + 16); parts.append((np.array([ox, oy, oz]), nf)); off += 32
    N = sum(q[1] for q in parts); ix = np.frombuffer(b, np.uint8, N, off); iy = np.frombuffer(b, np.uint8, N, off + N); iz = np.frombuffer(b, np.uint8, N, off + 2 * N); s = 0
    for (o, nf), pm in zip(parts, meta['parts']):
        if pm.get('fk_part') == 'hand_L':
            P = np.stack([ix[s:s + nf], iy[s:s + nf], iz[s:s + nf]], 1).astype(float) + o; front = P[P[:, 1] <= P[:, 1].min() + 1.0]; c = P.mean(0)
            return float(front[:, 0].mean() - c[0]), float(front[:, 1].mean() - c[1])
        s += nf
    return None
def hand_art_check(sk, Rs, body=None, tol_deg=0.05):
    """round 5 G2. Per frame, both hands: the DRAWN palm (hand part rotation x the mesh's palm, local +x on L, mirrored on R) must be the palm the solver means (R['palm']), the DRAWN thumb edge (mesh local -y) the handle axis (R['grip_axis']);
    the palm is perpendicular to the axis; at rest the L and R palms are mirrors; the thumb bump of the mesh is on the inner side (+x). -> numbers + 'ok'"""
    ang = lambda a, b_: math.degrees(math.acos(max(-1.0, min(1.0, float(a @ b_)))))
    pe = te = pp = 0.0
    for R in Rs:
        for s in 'LR':
            H = R['parts']['hand_' + s][:3, :3]; mp = np.array([1.0, 0, 0]) if s == 'L' else S @ np.array([1.0, 0, 0]); pe = max(pe, ang(H @ mp, R['palm'][s])); te = max(te, ang(H @ np.array([0, -1.0, 0]), R['grip_axis'][s])); pp = max(pp, abs(90.0 - ang(R['palm'][s], R['grip_axis'][s])))
    r0 = fk.fk(sk, {}, limits='off'); mir = float(np.abs(r0['palm']['R'] - S @ r0['palm']['L']).max()); bump = hand_mesh_bump(body) if body else None
    out = {'drawn_palm_err_deg': round(pe, 3), 'drawn_thumb_err_deg': round(te, 3), 'palm_axis_perp_err_deg': round(pp, 3), 'rest_mirror_err': float('%.1e' % mir), 'thumb_bump_dx_dy': None if bump is None else [round(bump[0], 2), round(bump[1], 2)]}
    ok = pe <= tol_deg and te <= tol_deg and pp <= tol_deg and mir < 1e-9 and (bump is None or (bump[0] > 0 and bump[1] < 0)); out['ok'] = bool(ok); return out
