# animate.py: applies moves from moves.json to a COPY of the BASE blend (never saved), keys the joints, checks every frame, and renders 12 frames per rep at 4 angles (0, 45, 90, 135)
# with light_render.render_lit + ladders (the look LIGHT + DETAILS, as render_lifter.py does for lightdetail), 176 x 176 px, 4x.
# Run: blender -b -P animate.py -- [norender] [move ...|all]       Output: frames_moves/<move>/f<frame 00..11>_<angle 000>.png, path.png, path_overlay.png, frames_moves/checks.json
import bpy, json, math, os, sys, time
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
import gear, light_render as LR
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
data = json.load(open(os.path.join(here, 'moves.json'))); FPR = data['frames_per_rep']; BASE = os.path.join(here, data['base'])
NORENDER = 'norender' in args; args = [a for a in args if a != 'norender']
names = list(data['moves']) if not args or args == ['all'] else args
art = json.load(open(os.path.join(here, 'art.json'))); rgbc = lambda g, i: tuple(art['rgb'][str(g)][i]); ink = rgbc(0, 0)
ANGLES = (0, 45, 90, 135); R = 176; ZC = -73; SC = 4; GRIPS = {'L': Vector((-1.5, -1.5, -4.5)), 'R': Vector((1.5, -1.5, -4.5))}
ZOFF = 16.0
# the palette ladders of render_lifter.py (lightdetail) + two for the gear
LADS = [{'ladder': [rgbc(1, i) for i in range(5)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [rgbc(2, i) for i in range(4)], 'mid': 2, 'tone_idx': [1, 2, 3, 3]},
        {'ladder': [rgbc(0, i) for i in (8, 13, 21, 23, 24)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [rgbc(0, i) for i in (0x06, 0x09, 0x0a, 0x10, 0x14)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [rgbc(0, i) for i in (0x03, 0x05, 0x07, 0x0c, 0x11)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [(84, 90, 108), (122, 128, 146), gear.STEEL, (212, 216, 226), (240, 242, 248)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},      # steel: bar, handle
        {'ladder': [(30, 30, 40), (44, 44, 58), gear.PLATE, (88, 88, 106), (120, 120, 140)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]             # plates, heads

def setup(mv=None):
    """scene state after (re)opening the base: rotation modes, gear, keys of the move. Safe to call once per opened file."""
    O = bpy.data.objects; root = O['M04_torso']
    for s in 'LR':
        O['upper_' + s].rotation_mode = 'ZXY'            # Ry(ry) Rx(rx) Rz(twist), see gen_moves.py
        for n in ('fore_', 'hand_', 'shoulder_'): O[n + s].rotation_mode = 'XYZ'
    O['M04_head'].rotation_mode = 'XYZ'
    g = {'root': root, 'bar': gear.make_barbell(), 'bar_short': gear.make_bar_short()}
    g['bar'].parent = root; g['bar_short'].parent = root
    for s in 'LR':
        g['db_' + s] = gear.make_dumbbell('db_' + s); g['db_' + s].parent = O['hand_' + s]; g['db_' + s].location = GRIPS[s]
    for k in ('bar', 'bar_short', 'db_L', 'db_R'): g[k].hide_render = g[k].hide_viewport = True
    if mv:
        for k in ({'bar': ('bar',), 'bar_short': ('bar_short',), 'db': ('db_L', 'db_R')}[mv['gear']]): g[k].hide_render = g[k].hide_viewport = False
    return g
def mirror(p): return {'up': [p['up'][0], -p['up'][1], -p['up'][2]], 'el': p['el'], 'wr': [p['wr'][0], -p['wr'][1]], 'lift': p['lift'], 'head': p['head']}
def apply_keys(mv, SHO_Z):
    O = bpy.data.objects; FPS = FPR
    for o in bpy.data.objects: o.animation_data_clear()
    for k in mv['keys']:
        f = k['t'] * FPS
        for s in 'LR':
            p = k if s == 'L' else mirror(k)
            O['upper_' + s].rotation_euler = [math.radians(a) for a in p['up']]; O['fore_' + s].rotation_euler = (math.radians(p['el']), 0, 0)
            O['hand_' + s].rotation_euler = (math.radians(p['wr'][0]), 0, math.radians(p['wr'][1]))
            O['shoulder_' + s].location.z = SHO_Z[s] + p['lift']
            for n, prop in (('upper_', 'rotation_euler'), ('fore_', 'rotation_euler'), ('hand_', 'rotation_euler'), ('shoulder_', 'location')):
                O[n + s].keyframe_insert(prop, frame=f)
        O['M04_head'].rotation_euler = (math.radians(k.get('head', 0.0)), 0, 0); O['M04_head'].keyframe_insert('rotation_euler', frame=f)
def grips():
    O = bpy.data.objects; return O['hand_L'].matrix_world @ GRIPS['L'], O['hand_R'].matrix_world @ GRIPS['R']
def place_bar(bar):
    gl, gr = grips(); ax = (gr - gl); w = ax.length; ax.normalize()
    z = Vector((0, 0, 1)); y = z.cross(ax); y.normalize(); zz = ax.cross(y)
    m = Matrix(((ax.x, y.x, zz.x), (ax.y, y.y, zz.y), (ax.z, y.z, zz.z))).to_4x4(); m.translation = (gl + gr) / 2
    bar.matrix_world = m
    return gl, gr, w
def set_frame(i, mv, g):
    """the pose of frame i (keys are in the file): used by the checks and by the render"""
    sc = bpy.context.scene; sc.frame_set(i); g['root'].rotation_euler = (0, 0, 0); bpy.context.view_layer.update()
    if mv['gear'] in ('bar', 'bar_short'):
        r = place_bar(g[mv['gear']]); bpy.context.view_layer.update(); return r
    return None
def bvh_now(o):
    M = o.matrix_world; return BVHTree.FromPolygons([M @ v.co for v in o.data.vertices], [tuple(p.vertices) for p in o.data.polygons])
BODYOBJ = ['M04_torso', 'M04_head', 'shorts', 'thigh_L', 'thigh_R', 'shin_L', 'shin_R', 'shoe_L', 'shoe_R', 'upper_L', 'upper_R', 'fore_L', 'fore_R', 'shoulder_L', 'shoulder_R']
RAYS = [Vector(v).normalized() for v in ((0.5774, 0.5773, 0.5772), (-0.31, 0.83, -0.47), (0.12, -0.41, 0.9))]
def inside(t, p):
    votes = 0
    for RAY in RAYS:          # ray parity along three directions, the majority decides (a ray through a voxel edge can count twice)
        o = Vector(p); n = 0
        for _ in range(30):
            loc, nor, idx, dist = t.ray_cast(o, RAY)
            if loc is None: break
            n += 1; o = loc + RAY * 1e-3
        votes += n % 2
    return votes >= 2
def verts_world(o, step=1, zmax=None):
    M = o.matrix_world; return [M @ v.co for n, v in enumerate(o.data.vertices) if n % step == 0 and (zmax is None or v.co.z < zmax)]
def rng(v): return max(v) - min(v)
def line_dots(img, pts, col, step=4.0, rad=2):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(1, int(math.hypot(x1 - x0, y1 - y0) / step))
        for k in range(n + 1):
            cx = x0 + (x1 - x0) * k / n; cy = y0 + (y1 - y0) * k / n
            for dy in range(-rad, rad + 1):
                for dx in range(-rad, rad + 1):
                    X, Y = int(cx) + dx, int(cy) + dy
                    if 0 <= Y < img.shape[0] and 0 <= X < img.shape[1] and dx * dx + dy * dy <= rad * rad: img[Y, X] = col
def side_px(p):  # world point -> pixel in the 90-degree frame (SC x): the figure turned 90 about Z: x' = -y, the camera looks along +Y
    return ((-p.y + R / 2) * SC + SC / 2, (ZC + R / 2 - p.z) * SC + SC / 2)
def save(path, a):
    img = bpy.data.images.new('o', a.shape[1], a.shape[0], alpha=True, float_buffer=False)
    img.pixels = (a[::-1].astype(np.float32) / 255.0).ravel(); img.file_format = 'PNG'; img.filepath_raw = path; img.save(); bpy.data.images.remove(img)

checks = {}
cp = os.path.join(here, 'frames_moves', 'checks.json')
if os.path.exists(cp): checks = json.load(open(cp))
for name in names:
    mv = data['moves'][name]; out = os.path.join(here, 'frames_moves', name); os.makedirs(out, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=BASE)
    O = bpy.data.objects; sc = bpy.context.scene; g = setup(mv); root = g['root']
    SHO_Z = {s: O['shoulder_' + s].location.z for s in 'LR'}; SHW = O['upper_L'].matrix_world.translation.copy()
    apply_keys(mv, SHO_Z); sc.frame_start = 0; sc.frame_end = FPR
    BODY = {}
    t0 = time.time(); widths, tilts = [], []; pen_arm = 0.0; ovl = 0; ovl_frames = []; by = {}
    ang_rows = []; arm_dirs = []; elb_w = []; gear_c = []; fist_L = []; wrist_w = []; fore_tilt = []; elb_hand_dz = []; hdiff = []; head_t = []
    def depth(p):
        d = 0.0
        for t in BODY.values():
            if inside(t, p):
                loc, nor, idx, dist = t.find_nearest(p); d = max(d, dist)
        return d
    gobj = [g[mv['gear']]] if mv['gear'] in ('bar', 'bar_short') else [g['db_L'], g['db_R']]
    for i in range(FPR):
        r = set_frame(i, mv, g); gl, gr = grips()
        if r: widths.append(r[2]); hdiff.append(abs(gr.z - gl.z)); tilts.append(math.degrees(math.atan2(abs(gr.z - gl.z), abs(gr.x - gl.x))))
        gear_c.append(((gl + gr) / 2).copy() if r else gl.copy()); fist_L.append(gl.copy())
        wrist_w.append(O['hand_L'].matrix_world.translation.copy()); elb_w.append(O['fore_L'].matrix_world.translation.copy())
        fz = O['hand_L'].matrix_world.translation - O['fore_L'].matrix_world.translation; fore_tilt.append(math.degrees(math.acos(max(-1, min(1, abs(fz.z) / max(fz.length, 1e-6))))))
        elb_hand_dz.append(elb_w[-1].z - gl.z); head_t.append(math.degrees(O['M04_head'].rotation_euler.x))
        v = O['upper_L'].matrix_world.to_3x3() @ Vector((0, 0, -1)); arm_dirs.append((math.degrees(math.atan2(-v.y, -v.z)), math.degrees(math.asin(max(-1, min(1, -v.x))))))
        e = O['upper_L'].rotation_euler; ang_rows.append((math.degrees(e.x), math.degrees(e.y), math.degrees(e.z), math.degrees(O['fore_L'].rotation_euler.x), math.degrees(O['hand_L'].rotation_euler.x), O['shoulder_L'].location.z - SHO_Z['L']))
        # (2) no clipping: the gear against EVERY body mesh (the holding hands and forearms excluded: the gear is inside the fist on purpose); arms against torso / head / hips / thighs
        gb = [bvh_now(o) for o in gobj]; n_g = 0
        for bn in [b for b in BODYOBJ if b[:5] != 'fore_']:
            bb = bvh_now(O[bn]); BODY[bn] = bb if bn in ('M04_torso', 'M04_head', 'shorts', 'thigh_L', 'thigh_R') else BODY.get(bn)
            for gg in gb:
                k_ = len(gg.overlap(bb)); n_g += k_
                if k_: by[bn] = by.get(bn, 0) + k_
        BODY = {k: v for k, v in BODY.items() if v is not None}
        ovl += n_g
        if n_g: ovl_frames.append(i)
        worst = 0.0
        for s in 'LR':
            pts = verts_world(O['fore_' + s], 7) + verts_world(O['hand_' + s], 5) + verts_world(O['upper_' + s], 9, zmax=-8.0)
            worst = max(worst, max(depth(p) for p in pts))
        pen_arm = max(pen_arm, worst)
    # (3a) joint ranges. shoulder flexion = angle of the upper arm forward from straight down (extension negative), abduction = sideways; elbow flexion = -el; wrist flex/ext = hand rx
    A = ang_rows; bad = []
    for fi, (rx, ry, rz, el, wx, lift) in enumerate(A):
        fl, ab = arm_dirs[fi]
        if -el < -0.5 or -el > 150.5: bad.append((fi, 'elbow %.0f' % -el))
        if fl > 180.5 or fl < -50: bad.append((fi, 'shoulder flexion %.0f' % fl))
        if ab < -45 or ab > 180.5: bad.append((fi, 'abduction %.0f' % ab))
        if abs(wx) > 70.5: bad.append((fi, 'wrist %.0f' % wx))
    # (3b) the move's own rules (z in the OLD frame = world - 16)
    ew = [(p - elb_w[0]).length for p in elb_w]; rules = {}; top = 6; zo = lambda z: round(z - ZOFF, 1)
    if name.startswith(('curl', 'hammer')): rules = {'elbow_drift_px (<=4)': round(max(ew), 2), 'upper-arm angle range (deg)': round(max(rng([a[0] for a in A]), rng([a[1] for a in A])), 1), 'elbow flex start..top': [round(-A[0][3]), round(-min(a[3] for a in A))]}
    if name.startswith('raise'): rules = {'elbow flex range (fixed, deg)': round(rng([a[3] for a in A]), 2), 'fist above shoulder joint px (<=0)': round(max(p.z for p in fist_L) - SHW.z, 1), 'fist above elbow px (<=0)': round(max(f.z - e.z for f, e in zip(fist_L, elb_w)), 1), 'top arm elevation from down (deg)': round(max(arm_dirs[i][0] for i in range(FPR)) if False else math.degrees(math.acos(max(-1, min(1, -((wrist_w[top] - SHW).normalized().z))))), 1)}
    if name.startswith('press'): rules = {'fist path x / y range px': [round(rng([p.x for p in gear_c]), 2), round(rng([p.y for p in gear_c]), 2)], 'forearm tilt from vertical at top (deg)': round(fore_tilt[top], 1), 'top elbow bend (<=12)': round(-A[top][3], 1), 'fist z at top (old frame)': zo(gear_c[top].z), 'head tilt at top (|x|<=3)': round(head_t[top], 1), 'head tilt back max': round(-min(head_t), 1), 'lift max': round(max(a[5] for a in A), 1)}
    if name == 'shrug': rules = {'elbow flex range (deg)': round(rng([a[3] for a in A]), 2), 'arm joint range (deg)': round(max(rng([a[i] for a in A]) for i in range(3)), 2), 'shoulder lift px': round(rng([a[5] for a in A]), 2)}
    if name == 'upright': rules = {'elbow above hand px at top (>=0)': round(elb_hand_dz[top], 1), 'elbow z at top (old frame, -63..-56)': zo(elb_w[top].z), 'start pose rx/ry/tw': [round(A[0][0]), round(A[0][1]), round(A[0][2])]}
    # (3c) smooth: joint speed per frame, the jump between neighbours, eased ends
    sp = [sum(abs(A[(i + 1) % FPR][c] - A[i][c]) for c in range(6)) for i in range(FPR)]; pk = max(sp) or 1.0
    jump = max(abs(sp[(i + 1) % FPR] - sp[i]) for i in range(FPR)) / pk
    checks[name] = {'check_seconds': round(time.time() - t0, 1), 'gear_overlap_faces': ovl, 'gear_overlap_frames': ovl_frames, 'gear_overlap_with': by, 'arm_into_body_px': round(pen_arm, 2),
                    'range_violations': bad, 'rules': rules, 'speed_jump_ratio (<0.7)': round(jump, 2), 'speed_at_loop_start_vs_peak': round(sp[0] / pk, 2),
                    'bar_width_range': [round(min(widths), 2), round(max(widths), 2)] if widths else None, 'bar_height_diff_max_px': round(max(hdiff), 2) if hdiff else None, 'bar_tilt_max_deg': round(max(tilts), 2) if tilts else None}
    print('MOVE %-14s %s' % (name, checks[name]), flush=True)
    if not NORENDER:
        t1 = time.time()
        def mk(i):
            def setter(b):
                gg = setup(mv); Oo = bpy.data.objects
                shz = {s: Oo['shoulder_' + s].location.z for s in 'LR'}; apply_keys(mv, shz); bpy.context.scene.frame_start = 0; bpy.context.scene.frame_end = FPR
                set_frame(i, mv, gg)
            return setter
        # render_lit reopens the base for every call: one call per frame (pose list of one), the setter rebuilds gear and keys each time
        st = None
        for i in range(FPR):
            st = LR.render_lit(BASE, ANGLES, out, rotate=['M04_torso'], cam={'loc': (0, -300, ZC), 'ortho': R}, res=(R, R), ramps=[], ink=ink, ladders=LADS, poses=[('f%02d' % i, mk(i))], scale=SC)
        # (4) path picture: side view (90), frames ghosted, the gear path (red) and the wrist path (blue) dotted
        N = R * SC; ghost = np.zeros((N, N, 3), np.float32); cnt = np.zeros((N, N), np.float32); ov = np.zeros((N, N, 4), np.uint8)
        for i in range(FPR):
            img = bpy.data.images.load(os.path.join(out, 'f%02d_090.png' % i)); w_, h_ = img.size
            arr = np.array(img.pixels[:], dtype=np.float32).reshape(h_, w_, 4)[::-1]; bpy.data.images.remove(img)
            m = arr[..., 3:4] > 0.5; ghost += np.where(m, arr[..., :3], 0); cnt += m[..., 0]
        comp = np.where(cnt[..., None] > 0, ghost / np.maximum(cnt[..., None], 1), 1.0); alpha = np.clip(cnt / 3.0, 0, 1)[..., None] * 0.55
        comp = (np.concatenate([comp * alpha + (1 - alpha), np.ones((N, N, 1))], axis=2) * 255).astype(np.uint8)
        gp = [side_px(p) for p in gear_c + gear_c[:1]]; wp_ = [side_px(p) for p in wrist_w + wrist_w[:1]]
        for im in (ov, comp): line_dots(im, gp, (230, 30, 30, 255)); line_dots(im, wp_, (30, 90, 230, 255), step=6.0)
        save(os.path.join(out, 'path.png'), comp); save(os.path.join(out, 'path_overlay.png'), ov)
        checks[name]['render_seconds'] = round(time.time() - t1, 1); checks[name]['frames'] = FPR * len(ANGLES)
        print('RENDER %-14s %.1fs for %d frames' % (name, time.time() - t1, FPR * len(ANGLES)), flush=True)
json.dump(checks, open(cp, 'w'), indent=1)
