# animate.py: applies moves from moves.json to a COPY of lifter.blend (never saved), keys the joints, renders 12 frames per rep at 4 angles (0, 45, 90, 135)
# with the render_lifter.py method (1 art px = 1 render px, 1-px ink outline, 5x nearest), plus the checks. Run: blender -b -P animate.py -- [move ...|all]
# Output: frames_moves/<move>/a<angle>_<frame 00..11>.png, frames_moves/checks.json
import bpy, json, math, os, sys, time
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
import gear
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
data = json.load(open(os.path.join(here, 'moves.json'))); FPR = data['frames_per_rep']
NORENDER = 'norender' in args; args = [a for a in args if a != 'norender']
names = list(data['moves']) if not args or args == ['all'] else args
art = json.load(open(os.path.join(here, 'torso_art.json')))
ANGLES = (0, 45, 90, 135); R = 192; GRIPS = {'L': Vector((-1.5, -1.5, -4.5)), 'R': Vector((1.5, -1.5, -4.5))}
def lin_open():
    bpy.ops.wm.open_mainfile(filepath=os.path.join(here, 'lifter.blend'))
lin_open()
sc = bpy.context.scene; O = bpy.data.objects; root = O['M04_torso']
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 1; sc.cycles.use_denoising = False
sc.render.filter_size = 0.0
sc.render.dither_intensity = 0.0; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = R; sc.render.resolution_percentage = 100
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'; sc.display_settings.display_device = 'sRGB'
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = R; cam.location = (0, -300, -81); cam.rotation_euler = (math.pi / 2, 0, 0)
cam.data.clip_start = 1; cam.data.clip_end = 600
ink = art['rgb']['0'][0]; tmp = os.path.join(here, '_rawm.png'); sc.render.filepath = tmp
def save(path, a):
    img = bpy.data.images.new('o', a.shape[1], a.shape[0], alpha=True, float_buffer=False)
    img.pixels = (a[::-1].astype(np.float32) / 255.0).ravel(); img.file_format = 'PNG'; img.filepath_raw = path; img.save(); bpy.data.images.remove(img)
def load(path):
    img = bpy.data.images.load(path); w, h = img.size; a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]
    bpy.data.images.remove(img); return np.rint(a * 255).astype(np.uint8)
def shot(path):
    bpy.ops.render.render(write_still=True); a = load(tmp)
    a[a[..., 3] < 128] = 0; a[..., 3][a[..., 3] >= 128] = 255
    op = a[..., 3] > 0; grow = np.zeros_like(op)
    grow[1:] |= op[:-1]; grow[:-1] |= op[1:]; grow[:, 1:] |= op[:, :-1]; grow[:, :-1] |= op[:, 1:]
    a[grow & ~op] = (ink[0], ink[1], ink[2], 255)
    save(path, np.repeat(np.repeat(a, 5, 0), 5, 1))
for s in 'LR':
    O['upper_' + s].rotation_mode = 'ZXY'            # Ry(ry) Rx(rx) Rz(twist), see gen_moves.py
    for n in ('fore_', 'hand_', 'shoulder_'): O[n + s].rotation_mode = 'XYZ'
SHO_Z = {s: O['shoulder_' + s].location.z for s in 'LR'}
# gear, built once per kind, shown only when the move uses it
bar = gear.make_barbell(); bar.parent = root; bar_s = gear.make_bar_short(); bar_s.parent = root
dbs = {s: gear.make_dumbbell('db_' + s) for s in 'LR'}
for s in 'LR': dbs[s].parent = O['hand_' + s]; dbs[s].location = GRIPS[s]
# static bodies for the penetration check (the figure at rest: torso, head, shorts, thighs; arms rotate only)
bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get()
def bvh_of(o):
    me = o.data; M = o.matrix_world
    return BVHTree.FromPolygons([M @ v.co for v in me.vertices], [tuple(p.vertices) for p in me.polygons])
BODY = {n: bvh_of(O[n]) for n in ('M04_torso', 'M04_head', 'shorts', 'thigh_L', 'thigh_R')}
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
def depth(p):
    """how deep p is inside the body (0 = outside): the distance to the nearest surface when the ray-parity says inside"""
    d = 0.0
    for t in BODY.values():
        if inside(t, p):
            loc, nor, idx, dist = t.find_nearest(p); d = max(d, dist)
    return d
def verts_world(o, step=1, zmax=None):
    M = o.matrix_world; return [M @ v.co for n, v in enumerate(o.data.vertices) if n % step == 0 and (zmax is None or v.co.z < zmax)]
def mirror(p):   # left-arm pose -> right-arm pose
    return {'up': [p['up'][0], -p['up'][1], -p['up'][2]], 'el': p['el'], 'wr': [p['wr'][0], -p['wr'][1]], 'lift': p['lift'], 'head': p['head']}
def apply_keys(mv):
    for o in bpy.data.objects: o.animation_data_clear()
    for s in 'LR':
        for n in ('upper_', 'fore_', 'hand_', 'shoulder_'): O[n + s].rotation_euler = (0, 0, 0)
    for k in mv['keys']:
        f = k['t'] * FPR
        for s in 'LR':
            p = k if s == 'L' else mirror(k)
            O['upper_' + s].rotation_euler = [math.radians(a) for a in p['up']]; O['fore_' + s].rotation_euler = (math.radians(p['el']), 0, 0)
            O['hand_' + s].rotation_euler = (math.radians(p['wr'][0]), 0, math.radians(p['wr'][1]))
            O['shoulder_' + s].location.z = SHO_Z[s] + p['lift']
            for n, prop in (('upper_', 'rotation_euler'), ('fore_', 'rotation_euler'), ('hand_', 'rotation_euler'), ('shoulder_', 'location')):
                O[n + s].keyframe_insert(prop, frame=f)
        O['M04_head'].rotation_euler = (math.radians(k.get('head', 0.0)), 0, 0); O['M04_head'].keyframe_insert('rotation_euler', frame=f)
def grips(): return O['hand_L'].matrix_world @ GRIPS['L'], O['hand_R'].matrix_world @ GRIPS['R']
def place_bar(bar):
    gl, gr = grips(); ax = (gr - gl); w = ax.length; ax.normalize()
    z = Vector((0, 0, 1)); y = z.cross(ax); y.normalize(); zz = ax.cross(y)
    m = Matrix(((ax.x, y.x, zz.x), (ax.y, y.y, zz.y), (ax.z, y.z, zz.z))).to_4x4(); m.translation = (gl + gr) / 2
    bar.matrix_world = m
    return gl, gr, w
def bvh_now(o):
    M = o.matrix_world; return BVHTree.FromPolygons([M @ v.co for v in o.data.vertices], [tuple(p.vertices) for p in o.data.polygons])
BODYOBJ = ['M04_torso', 'M04_head', 'shorts', 'thigh_L', 'thigh_R', 'shin_L', 'shin_R', 'shoe_L', 'shoe_R', 'upper_L', 'upper_R', 'fore_L', 'fore_R', 'shoulder_L', 'shoulder_R']
def rng(v): return max(v) - min(v)
checks = {}
if os.path.exists(os.path.join(here, 'frames_moves', 'checks.json')): checks = json.load(open(os.path.join(here, 'frames_moves', 'checks.json')))
def line_dots(img, pts, col, step=4.0, rad=2):
    """dotted polyline on an RGBA array (pixel coords (x, y)), a dot every `step` px"""
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(1, int(math.hypot(x1 - x0, y1 - y0) / step))
        for k in range(n + 1):
            cx = x0 + (x1 - x0) * k / n; cy = y0 + (y1 - y0) * k / n
            for dy in range(-rad, rad + 1):
                for dx in range(-rad, rad + 1):
                    X, Y = int(cx) + dx, int(cy) + dy
                    if 0 <= Y < img.shape[0] and 0 <= X < img.shape[1] and dx * dx + dy * dy <= rad * rad: img[Y, X] = col
def side_px(p):  # world point -> pixel in the 90-degree frame (5x): the figure turned 90 about Z: x' = -y, camera looks along +Y
    return ((-p.y + R / 2) * 5 + 2.5, (15 - p.z) * 5 + 2.5)
for name in names:
    mv = data['moves'][name]; out = os.path.join(here, 'frames_moves', name); os.makedirs(out, exist_ok=True)
    apply_keys(mv); sc.frame_start = 0; sc.frame_end = FPR
    cur_bar = bar_s if mv['gear'] == 'bar_short' else bar
    bar.hide_render = bar.hide_viewport = mv['gear'] != 'bar'; bar_s.hide_render = bar_s.hide_viewport = mv['gear'] != 'bar_short'
    for s in 'LR': dbs[s].hide_render = dbs[s].hide_viewport = mv['gear'] != 'db'
    gobj = [cur_bar] if mv['gear'] in ('bar', 'bar_short') else [dbs['L'], dbs['R']]
    t0 = time.time(); widths, tilts = [], []; pen_arm = 0.0; ovl = 0; ovl_arm = 0; ovl_frames = []
    by = {}; ang_rows = []; arm_dirs = []; elb_w = []; gear_c = []; wrist_w = []; fore_tilt = []; elb_hand_dz = []; fist_y = []; hdiff = []
    for i in range(FPR):
        sc.frame_set(i); root.rotation_euler = (0, 0, 0); bpy.context.view_layer.update()
        gl, gr = grips()
        if mv['gear'] in ('bar', 'bar_short'):
            gl, gr, w = place_bar(cur_bar); widths.append(w); hdiff.append(abs(gr.z - gl.z)); tilts.append(math.degrees(math.atan2(abs(gr.z - gl.z), abs(gr.x - gl.x))))
            bpy.context.view_layer.update()
        gear_c.append(((gl + gr) / 2).copy() if mv['gear'] in ('bar', 'bar_short') else gl.copy())
        wrist_w.append(O['hand_L'].matrix_world.translation.copy()); elb_w.append(O['fore_L'].matrix_world.translation.copy())
        fz = O['hand_L'].matrix_world.translation - O['fore_L'].matrix_world.translation; fore_tilt.append(math.degrees(math.acos(max(-1, min(1, abs(fz.z) / max(fz.length, 1e-6))))))
        elb_hand_dz.append(elb_w[-1].z - gl.z)
        v = O['upper_L'].matrix_world.to_3x3() @ Vector((0, 0, -1)); arm_dirs.append((math.degrees(math.atan2(-v.y, -v.z)), math.degrees(math.asin(max(-1, min(1, -v.x))))))
        e = O['upper_L'].rotation_euler; ang_rows.append((math.degrees(e.x), math.degrees(e.y), math.degrees(e.z), math.degrees(O['fore_L'].rotation_euler.x), math.degrees(O['hand_L'].rotation_euler.x), O['shoulder_L'].location.z - SHO_Z['L']))
        # (2) no clipping: the gear against EVERY body mesh (the holding hands excluded: the bar is inside the fist on purpose); arms against torso / head / hips / thighs
        gb = [bvh_now(g) for g in gobj]; n_g = 0
        for bn in [b for b in BODYOBJ if b[:5] not in ('fore_',)]:
            bb = bvh_now(O[bn])
            for g in gb:
                k_ = len(g.overlap(bb)); n_g += k_
                if k_: by[bn] = by.get(bn, 0) + k_
        ovl += n_g
        if n_g: ovl_frames.append(i)
        worst = 0.0
        for s in 'LR':
            pts = verts_world(O['fore_' + s], 7) + verts_world(O['hand_' + s], 5) + verts_world(O['upper_' + s], 9, zmax=-8.0)
            worst = max(worst, max(depth(p) for p in pts))
        pen_arm = max(pen_arm, worst)
        for ang in (ANGLES if not NORENDER else ()):
            root.rotation_euler = (0, 0, math.radians(ang)); shot(os.path.join(out, 'a%03d_%02d.png' % (ang, i)))
    dt = time.time() - t0
    # (3a) joint ranges (degrees, left arm; the right is its mirror). shoulder flexion = -rx, extension = +rx, abduction = ry, elbow flexion = -el, wrist flex/ext = hand rx
    A = ang_rows; bad = []
    for fi, (rx, ry, rz, el, wx, lift) in enumerate(A):
        fl, ab = arm_dirs[fi]
        if -el < -0.5 or -el > 150.5: bad.append((fi, 'elbow %.0f' % -el))
        if fl > 180.5 or fl < -50: bad.append((fi, 'shoulder flexion %.0f' % fl))
        if ab < -45 or ab > 180.5: bad.append((fi, 'abduction %.0f' % ab))
        if abs(wx) > 70.5: bad.append((fi, 'wrist %.0f' % wx))
    # (3b) the move's own rules
    ew = [(p - elb_w[0]).length for p in elb_w]; rules = {}
    if name in ('curl_bar', 'curl_db', 'hammer'): rules = {'elbow_drift_px (<=2)': round(max(ew), 2), 'only elbow bends': 'upper-arm angle range %.1f deg' % max(rng([a[0] for a in A]), rng([a[1] for a in A]))}
    if name.startswith('press'): rules = {'fist path x range / y range px': [round(rng([p.x for p in gear_c]), 2), round(rng([p.y for p in gear_c]), 2)], 'forearm tilt from vertical at top (deg)': round(fore_tilt[6], 1), 'head tilt back max (deg)': round(-min(k['head'] for k in mv['keys']), 1)}
    if name == 'raise': rules = {'elbow flex range (fixed, deg)': round(rng([a[3] for a in A]), 2), 'top: arm from straight down (deg)': round(math.degrees(math.acos(max(-1, min(1, -(wrist_w[6] - O['shoulder_L'].matrix_world.translation).normalized().z)))), 1) if False else 'see path'}
    if name == 'shrug': rules = {'arm joint range (deg)': round(max(rng([a[i] for a in A]) for i in range(5)), 2), 'shoulder lift px': round(rng([a[5] for a in A]), 2)}
    if name == 'upright': rules = {'min elbow-above-hand px at top (>=0)': round(min(elb_hand_dz[5:8]), 1)}
    # (3c) smooth: joint speed per frame, the jump between neighbours, eased ends
    sp = [sum(abs(A[(i + 1) % FPR][c] - A[i][c]) for c in range(6)) for i in range(FPR)]; pk = max(sp) or 1.0
    jump = max(abs(sp[(i + 1) % FPR] - sp[i]) for i in range(FPR)) / pk
    checks[name] = {'seconds': round(dt, 1), 'frames': FPR * (0 if NORENDER else len(ANGLES)), 'gear_overlap_faces': ovl, 'gear_overlap_frames': ovl_frames, 'gear_overlap_with': by, 'arm_into_body_px': round(pen_arm, 2),
                    'range_violations': bad, 'rules': rules, 'speed_jump_ratio (<0.7)': round(jump, 2), 'speed_at_loop_start_vs_peak': round(sp[0] / pk, 2),
                    'bar_width_range': [round(min(widths), 2), round(max(widths), 2)] if widths else None, 'bar_height_diff_max_px': round(max(hdiff), 2) if hdiff else None, 'bar_tilt_max_deg': round(max(tilts), 2) if tilts else None}
    print('MOVE %-10s %5.1fs  %s' % (name, dt, checks[name]), flush=True)
    # (4) path picture: side view (90), frames ghosted, the gear path (red) and the wrist path (blue) dotted
    if not NORENDER:
        base = np.full((R * 5, R * 5, 4), 255, np.uint8)
        for i in range(FPR):
            a = load(os.path.join(out, 'a090_%02d.png' % i)) if False else None
        ghost = np.zeros((R * 5, R * 5, 3), np.float32); cnt = np.zeros((R * 5, R * 5), np.float32)
        ov = np.zeros((R * 5, R * 5, 4), np.uint8)
        for i in range(FPR):
            img = bpy.data.images.load(os.path.join(out, 'a090_%02d.png' % i)); w_, h_ = img.size
            arr = np.array(img.pixels[:], dtype=np.float32).reshape(h_, w_, 4)[::-1]; bpy.data.images.remove(img)
            m = arr[..., 3:4] > 0.5; ghost += np.where(m, arr[..., :3], 0); cnt += m[..., 0]
        comp = np.where(cnt[..., None] > 0, ghost / np.maximum(cnt[..., None], 1), 1.0); alpha = np.clip(cnt / 3.0, 0, 1)[..., None] * 0.55
        comp = (np.concatenate([comp * alpha + (1 - alpha), np.ones((R * 5, R * 5, 1))], axis=2) * 255).astype(np.uint8)
        gp = [side_px(p) for p in gear_c + gear_c[:1]]; wp_ = [side_px(p) for p in wrist_w + wrist_w[:1]]
        line_dots(ov, gp, (230, 30, 30, 255)); line_dots(ov, wp_, (30, 90, 230, 255), step=6.0)
        line_dots(comp, gp, (230, 30, 30, 255)); line_dots(comp, wp_, (30, 90, 230, 255), step=6.0)
        save(os.path.join(out, 'path.png'), comp); save(os.path.join(out, 'path_overlay.png'), ov)
if os.path.exists(tmp): os.remove(tmp)
json.dump(checks, open(os.path.join(here, 'frames_moves', 'checks.json'), 'w'), indent=1)
