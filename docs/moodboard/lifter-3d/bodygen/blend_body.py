# bodygen/blend_body.py: spec 4.6 steps 2 and 3. tubes.npz -> one smooth closed mesh + skeleton (Blender, headless).
# run: blender.exe -b -P blend_body.py -- <code>[,<code>...]      (<code> = folder name in out/)
# writes out/<code>/body.blend (mesh object 'body' + armature 'rig') and mesh.npz (v in mm, t triangles).
# Prints the T5 checks and the fusing found (thighs, arm to trunk); exit 1 on a FAIL. Constants: params.json "blend".
import json, math, os, sys, time, traceback
import bmesh, bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'params.json'), encoding='utf-8') as f:
    P = json.load(f)['blend']


def add_object(name, data):
    ob = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    return ob


def apply(ob, kind, **settings):
    mod = ob.modifiers.new(kind, kind)
    for k, v in settings.items():
        setattr(mod, k, v)
    bpy.ops.object.modifier_apply(modifier=mod.name)


def build_mesh(path):
    """fused.npz (round 2: fuse.py, one closed triangle surface in mm) -> one object 'body': voxel remeshed, smoothed, mirrored about X = 0 (metres)"""
    d = np.load(path)
    me = bpy.data.meshes.new('body')
    me.from_pydata((d['v'] / 1000).tolist(), [], d['f'].tolist())
    me.update()
    ob = add_object('body', me)
    ob.data.remesh_voxel_size = P['voxel_mm'] / 1000
    ob.data.remesh_voxel_adaptivity = 0
    bpy.ops.object.voxel_remesh()
    apply(ob, 'SMOOTH', factor=P['smooth_factor'], iterations=P['smooth_repeats'])
    apply(ob, 'MIRROR', use_axis=(True, False, False), use_bisect_axis=(True, False, False),
          use_mirror_merge=True, merge_threshold=P['merge_mm'] / 1000, bisect_threshold=P['bisect_mm'] / 1000)
    ob.data.polygons.foreach_set('use_smooth', np.ones(len(ob.data.polygons), bool))
    ob.data.update()
    return ob


def arrays(me):
    """vertices in mm, triangles"""
    v = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get('co', v)
    me.calc_loop_triangles()
    t = np.empty(len(me.loop_triangles) * 3, np.int32)
    me.loop_triangles.foreach_get('vertices', t)
    return v.reshape(-1, 3).astype(float) * 1000, t.reshape(-1, 3)


def build_rig(joints):
    """one bone per joint: head on the joint, tail on the first child that is on the midline or the same side"""
    arm = bpy.data.armatures.new('rig')
    ob = add_object('rig', arm)
    bpy.ops.object.mode_set(mode='EDIT')
    at = {j['name']: Vector((j['x'], j['y'], j['z'])) / 1000 for j in joints}
    parent = {j['name']: j['parent'] for j in joints}
    bones = {}
    for name in at:
        bone = arm.edit_bones.new(name)
        bone.head = at[name]
        kids = [c for c in at if parent[c] == name]
        kids.sort(key=lambda c: c.endswith(('_L', '_R')) and not name.endswith(c[-2:]))    # pelvis -> j_belt
        if kids:
            bone.tail = at[kids[0]]
        else:    # leaf (head, wrists, ankles): carry on the way the parent points
            bone.tail = at[name] + (at[name] - at[parent[name]]).normalized() * (P['leaf_bone_mm'] / 1000)
        bones[name] = bone
    for name, bone in bones.items():
        if parent[name]:
            bone.parent = bones[parent[name]]
    bpy.ops.object.mode_set(mode='OBJECT')
    return ob


def pieces(n, edges):
    """number of connected pieces (vertices with no edge count as pieces)"""
    label = np.arange(n)
    while True:
        low = np.minimum(label[edges[:, 0]], label[edges[:, 1]])
        new = label.copy()
        np.minimum.at(new, edges[:, 0], low)
        np.minimum.at(new, edges[:, 1], low)
        new = new[new]
        if np.array_equal(new, label):
            return len(np.unique(label))
        label = new


def closed_and_whole(v, t):
    e = np.sort(np.stack((t, np.roll(t, -1, axis=1)), axis=2).reshape(-1, 2), axis=1)
    edges, count = np.unique(e, axis=0, return_counts=True)
    return pieces(len(v), edges), int((count != 2).sum()), len(edges)


def waist_breadth(v, z):
    """breadth of the trunk at z: the vertices in the band, from the midline out to the first gap (the arm)"""
    x = np.sort(np.abs(v[np.abs(v[:, 2] - z) <= P['waist_band_mm'], 0]))
    gap = np.where(np.diff(x) > P['arm_gap_mm'])[0]
    return 2 * float(x[gap[0]] if len(gap) else x[-1])


def loops(v, t, z):
    """outlines of the horizontal cut at height z: list of (points, n x 2)"""
    above = v[t, 2] > z
    cut = t[(above.any(axis=1)) & (~above.all(axis=1))]
    parent, point = {}, {}

    def root(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    for tri in cut.tolist():
        ends = []
        for a, b in ((tri[0], tri[1]), (tri[1], tri[2]), (tri[2], tri[0])):
            za, zb = v[a, 2], v[b, 2]
            if (za > z) != (zb > z):
                key = (a, b) if a < b else (b, a)
                if key not in point:
                    point[key] = v[a, :2] + (v[b, :2] - v[a, :2]) * ((z - za) / (zb - za))
                    parent[key] = key
                ends.append(key)
        parent[root(ends[0])] = root(ends[1])
    out = {}
    for key in point:
        out.setdefault(root(key), []).append(point[key])
    return [np.array(p) for p in out.values()]


def fusing(v, t, body):
    """where the remesh joined parts that the tubes keep apart or only touch.
    thighs: cuts under the crotch cap whose outline crosses x = 0.
    arm: cuts under the axilla whose middle outline reaches out to the arm's axis."""
    L = body['landmarks']
    joint = {j['name']: j for j in body['joints']}
    arm = [joint[n] for n in ('wrist_L', 'elbow_L', 'shoulder_L')]
    cap_z = next(s['z'] for s in body['sections'] if s['name'] == 'crotch')
    step = P['slice_step_mm']
    thigh, web, gaps = [], [], []
    sh = joint['shoulder_L']; tip = next(x for x in body['sections'] if x['name'] == 'fingertip')
    z_tip = sh['z'] + (tip['z'] - sh['z']) * math.cos(math.radians(body['rest_abduction_deg']))   # the rigid turn
    for z in np.arange(L['knee'], L['axilla'], step):
        cut = loops(v, t, z)
        mid = [p for p in cut if p[:, 0].min() < 0 < p[:, 0].max()]
        if not mid:
            continue
        mid = max(mid, key=len)
        if z < cap_z - step:
            near = mid[np.abs(mid[:, 0]) <= P['voxel_mm']]
            thigh.append((z, float(np.ptp(near[:, 1])) if len(near) else 0.0))
        axis_x = np.interp(z, [j['z'] for j in arm], [j['x'] for j in arm])
        if arm[0]['z'] <= z and mid[:, 0].max() >= axis_x:
            web.append(z)
        if z_tip <= z <= joint['elbow_L']['z']:   # round 2: the gap between the arm outline and every other outline, elbow down to the fingertip
            rest = [p for p in cut if p is not mid]
            arm_loop = max(rest, key=lambda p: p[:, 0].mean()) if rest else None
            if arm_loop is None or mid[:, 0].max() >= axis_x: gaps.append((z, 0.0))
            else:
                other = np.vstack([p for p in cut if p is not arm_loop])
                gaps.append((z, float(np.linalg.norm(arm_loop[:, None, :] - other[None, :, :], axis=2).min())))
    out = []
    if thigh:
        z = [a[0] for a in thigh]
        out.append(f'thighs fused over {len(z) * step:.0f} mm of height (z {min(z):.0f}..{max(z):.0f}, '
                   f'{cap_z - min(z):.0f} mm below the crotch cap), up to {max(a[1] for a in thigh):.0f} mm front to back')
    else:
        out.append('thighs apart')
    if web:
        out.append(f'arm joined to trunk/leg below the axilla over {len(web) * step:.0f} mm of height '
                   f'(z {min(web):.0f}..{max(web):.0f}, lowest {L["axilla"] - min(web):.0f} mm under the axilla)')
    else:
        out.append('arms free below the axilla')
    gap = min(gaps, key=lambda a: a[1]) if gaps else (0.0, float('nan'))
    out.append(f'arm gap from the elbow down {gap[1]:.1f} mm at z {gap[0]:.0f}')
    info = dict(web_lowest_z=float(min(web)) if web else None, web_count=len(web), gap_min_mm=gap[1], gap_z=float(gap[0]), step=step)
    return '; '.join(out), info


def make(code):
    folder = os.path.join(HERE, os.environ.get('BODYGEN_OUT', 'out'), code)
    with open(os.path.join(folder, 'body.json'), encoding='utf-8') as f:
        body = json.load(f)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ob = build_mesh(os.path.join(folder, 'fused.npz'))
    v, t = arrays(ob.data)
    np.savez_compressed(os.path.join(folder, 'mesh.npz'), v=v.astype(np.float32), t=t)
    build_rig(body['joints'])
    blend = os.path.join(folder, 'body.blend')
    bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)

    # checks, on the files just written
    bpy.ops.wm.open_mainfile(filepath=blend)
    d = np.load(os.path.join(folder, 'mesh.npz'))
    v, t = d['v'].astype(float), d['t']
    parts, open_edges, edges = closed_and_whole(v, t)
    waist = next(s for s in body['sections'] if s['name'] == 'waist')
    got = waist_breadth(v, waist['z'])
    off = 100 * (got / waist['b'] - 1)
    rig = bpy.data.objects['rig']
    bones = {b.name: rig.matrix_world @ b.head_local for b in rig.data.bones}
    miss = [j['name'] for j in body['joints'] if j['name'] not in bones]
    worst = max(((bones[j['name']] * 1000 - Vector((j['x'], j['y'], j['z']))).length
                 for j in body['joints'] if j['name'] in bones), default=float('inf'))
    ok = [parts == 1 and open_edges == 0,
          abs(off) <= P['waist_tol_pct'],
          len(bones) == P['bones'] and not miss and worst <= P['joint_tol_mm']]
    word = ['PASS' if x else 'FAIL' for x in ok]
    print(f'T5.1 {word[0]} {code}: {parts} piece(s), {open_edges} of {edges} edges not in 2 faces, '
          f'{len(v)} vertices, {len(t)} triangles')
    print(f'T5.2 {word[1]} {code}: waist breadth {got:.1f} mm vs {waist["b"]:.1f} mm ({off:+.2f} %)')
    print(f'T5.3 {word[2]} {code}: {len(bones)} bones, worst head {worst:.4f} mm from its joint')
    fuse, info = fusing(v, t, body)
    print(f'FUSE {code}: {fuse}', flush=True)
    with open(os.path.join(folder, 'fuse.json'), 'w', encoding='utf-8') as fh:
        json.dump(info, fh)
    with open(os.path.join(folder, 'fuse.txt'), 'w', encoding='utf-8') as fh:
        fh.write(fuse)
    return ok


def main():
    t0 = time.time()
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    codes = [c.strip() for a in args for c in a.split(',') if c.strip()]
    if not codes:
        raise SystemExit('usage: -- <code>[,<code>...]')
    results = []
    for code in codes:
        t1 = time.time()
        results.append(make(code))
        print(f'TIME {code}: {time.time() - t1:.1f} s', flush=True)
    for i, name in enumerate(('one closed piece', 'waist breadth', 'rig')):
        bad = [c for c, ok in zip(codes, results) if not ok[i]]
        print(f'T5.{i + 1} {"FAIL " + ", ".join(bad) if bad else "PASS"} ({name}, {len(codes)} bodies)')
    total = time.time() - t0
    fast = total <= P['run_target_s']
    print(f'T5.4 {"PASS" if fast else "FAIL"} run time {total:.1f} s for {len(codes)} bodies (target {P["run_target_s"]} s)')
    if not (fast and all(all(r) for r in results)):
        sys.exit(1)


try:
    main()
except Exception:
    traceback.print_exc()
    sys.exit(1)          # Blender exits 0 on a script error otherwise
