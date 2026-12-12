# engine/check_old.py: STEP 0.4 verification. Run: blender -b -P engine/check_old.py [-- move ...]
# The 10 hand-keyed moves of moves.json (gen_moves.py), evaluated in Blender's old rig on the base they were solved on (lifter_lightdetail_L16_U2_F0.blend, arms 17+17) -> body-term poses (convert_old)
# -> engine/checks.py with M04's skeleton patched to that blend's joints -> compared with frames_moves/checks.json (what animate.py wrote).
import bpy, json, math, os, sys, time
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(HERE); sys.path.insert(0, HERE); sys.path.insert(0, BLD)
import fk, convert_old as co, checks
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
moves = co.load_moves()['moves']; ref = json.load(open(os.path.join(BLD, 'frames_moves', 'checks.json'))); FPR = 12
names = args or list(moves)
GEAR = {'bar': 'bar', 'bar_short': 'bar_short', 'db': 'dumbbell'}
def open_base():
    bpy.ops.wm.open_mainfile(filepath=os.path.join(BLD, 'lifter_lightdetail_L16_U2_F0.blend')); O = bpy.data.objects
    for s in 'LR':
        O['upper_' + s].rotation_mode = 'ZXY'
        for n in ('fore_', 'hand_', 'shoulder_'): O[n + s].rotation_mode = 'XYZ'
    O['M04_head'].rotation_mode = 'XYZ'; return O
def patched_skeleton(O):
    bpy.context.view_layer.update(); sk0 = json.load(open(os.path.join(HERE, 'skeletons', 'M04.json')))
    for s in 'LR':
        sk0['joints']['shoulder_' + s] = sk0['joints']['scapula_' + s] = [float(v) for v in O['shoulder_' + s].matrix_world.translation]
        sk0['joints']['elbow_' + s] = sk0['joints']['forearm_twist_' + s] = [float(v) for v in O['fore_' + s].matrix_world.translation]
        sk0['joints']['wrist_' + s] = [float(v) for v in O['hand_' + s].matrix_world.translation]
    return fk.prepare(sk0)
def eval_old_poses(mv, O):
    """key the old rig like animate.apply_keys (Bezier between keys, as Blender does) and read the evaluated channels at frames 0..11"""
    shz = O['shoulder_L'].location.z
    for o in bpy.data.objects: o.animation_data_clear()
    for k in mv['keys']:
        f = k['t'] * FPR
        p = k
        for s in 'LR':
            p = k if s == 'L' else co.mirror(k)
            O['upper_' + s].rotation_euler = [math.radians(a) for a in p['up']]; O['fore_' + s].rotation_euler = (math.radians(p['el']), 0, 0); O['hand_' + s].rotation_euler = (math.radians(p['wr'][0]), 0, math.radians(p['wr'][1]))
            O['shoulder_' + s].location.z = shz + p['lift']
            for n, prop in (('upper_', 'rotation_euler'), ('fore_', 'rotation_euler'), ('hand_', 'rotation_euler'), ('shoulder_', 'location')): O[n + s].keyframe_insert(prop, frame=f)
        O['M04_head'].rotation_euler = (math.radians(k.get('head', 0.0)), 0, 0); O['M04_head'].keyframe_insert('rotation_euler', frame=f)
    out = []
    for i in range(FPR):
        bpy.context.scene.frame_set(i); u = O['upper_L'].rotation_euler; h = O['hand_L'].rotation_euler
        k = {'up': [math.degrees(a) for a in u], 'el': math.degrees(O['fore_L'].rotation_euler.x), 'wr': [math.degrees(h.x), math.degrees(h.z)], 'lift': O['shoulder_L'].location.z - shz, 'head': math.degrees(O['M04_head'].rotation_euler.x)}
        out.append(co.key_to_pose(k, True))
    for o in bpy.data.objects: o.animation_data_clear()
    return out
def flat(d, pre=''):
    r = {}
    for k, v in d.items():
        if isinstance(v, dict): r.update(flat(v, pre + k + '.'))
        else: r[pre + k] = v
    return r
def cmp(a, b):
    """max abs difference of the numbers shared by two check dicts, and the keys that differ in kind"""
    fa, fb = flat(a), flat(b); worst = 0.0; bad = []
    for k in fb:
        if k.endswith('seconds'): continue
        if k not in fa: bad.append(k + ' missing'); continue
        x, y = fa[k], fb[k]
        if isinstance(y, list) and y and isinstance(y[0], (int, float)):
            if len(x) != len(y) or any(abs(p - q) > 0.051 for p, q in zip(x, y)): bad.append('%s %s != %s' % (k, x, y))
            else: worst = max(worst, max(abs(p - q) for p, q in zip(x, y)))
        elif isinstance(y, (int, float)) and not isinstance(y, bool) and isinstance(x, (int, float)):
            d = abs(x - y); worst = max(worst, d)
            if d > 0.051: bad.append('%s %s != %s' % (k, x, y))
        elif x != y and not k.endswith('seconds') and k not in ('frames',) and not k.endswith('check_seconds'): bad.append('%s %s != %s' % (k, x, y))
    return worst, bad
fk.forearm_twist_share = lambda t: (0.0, t)      # legacy: the old rig turns only the hand, not the forearm block
O = open_base(); sk = patched_skeleton(O); rig = checks.Rig('A')
print('M04 skeleton patched to the old base: upper arm %.2f forearm %.2f' % (np.linalg.norm(sk['J']['elbow_L'] - sk['J']['shoulder_L']), np.linalg.norm(sk['J']['wrist_L'] - sk['J']['elbow_L'])))
# part matrices vs Blender's own evaluated meshes, one pose of press_bar_v2
mv = moves['press_bar_v2']; poses = eval_old_poses(mv, O)
R = fk.fk(sk, poses[11], limits='off'); P = rig.posed(R['parts']); worst = 0.0
dg = bpy.context.evaluated_depsgraph_get()
for part in ('upper_arm_L', 'forearm_L', 'hand_L', 'shoulder_cap_L', 'head', 'upper_arm_R', 'hand_R'):
    o = bpy.data.objects[checks.partmap('A')[part]]; eo = o.evaluated_get(dg); n = len(eo.data.vertices); v = np.zeros(n * 3); eo.data.vertices.foreach_get('co', v); v = v.reshape(n, 3); M = np.array(eo.matrix_world)
    w = v @ M[:3, :3].T + M[:3, 3]; d_ = float(np.abs(w - P[part][0]).max()); print('   ', part, round(d_, 5)); worst = max(worst, d_)
print('part meshes: max vertex difference engine fk vs Blender old rig (press_bar_v2, frame 11, 7 parts): %.5f px' % worst)
allw = 0.0; fails = 0
for name in names:
    mv = moves[name]; t0 = time.time(); poses = eval_old_poses(mv, O)
    got = checks.check_frames(sk, rig, poses, name, gtype=GEAR[mv['gear']], ranges='legacy', top=6, zo=16.0)
    w, bad = cmp(got, ref[name]); allw = max(allw, w); fails += bool(bad)
    print('%-13s %5.1fs  max numeric difference %.3f   %s' % (name, time.time() - t0, w, 'SAME NUMBERS' if not bad else 'DIFFERENT: ' + '; '.join(bad)))
    print('     new checks: engine flags %d (e.g. %s) | contacts %s | symmetry %s | visible %s' % (len(got['engine_range_flags']), got['engine_range_flags'][:1], got.get('contacts'), got['symmetry'], got['visible']['inside_frame_at_0_45_90_135']))
print('RESULT: %d of %d moves give the same check numbers as frames_moves/checks.json (max difference %.3f)' % (len(names) - fails, len(names), allw))
