# engine/check_fk.py: STEP 0.2 check. Run: blender -b -P engine/check_fk.py
# (1) the 8 moves of moves.json, every key, both hands: fk.py (convert_old) vs Blender's old rig (hand_X.matrix_world @ GRIP). Two bases:
#     A = lifter_lightdetail_L16_U2_F0.blend (the base moves.json was solved on; arms 17+17 px) with M04's skeleton PATCHED to that blend's joint positions
#     B = lifter_base3.blend (the final base, arms 19+19) with skeletons/M04.json as it is (the real M04 check)
# (2) random poses (wrist deviation, scapula slide + upward rotation, all in range) against the same rig, (3) coupling self-test, (4) speed, (5) all 50 skeletons run.
import bpy, json, math, os, sys, time, random
import numpy as np
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(HERE); sys.path.insert(0, HERE)
import fk, convert_old as co
GRIP = {'L': Vector((-1.5, -1.5, -4.5)), 'R': Vector((1.5, -1.5, -4.5))}
moves = co.load_moves()['moves']

def old_rig_setup():
    O = bpy.data.objects
    for s in 'LR':
        O['upper_' + s].rotation_mode = 'ZXY'
        for n in ('fore_', 'hand_', 'shoulder_'): O[n + s].rotation_mode = 'XYZ'
    return O
def rest_positions(O):
    bpy.context.view_layer.update()
    return {s: {n: np.array(O[n + s].matrix_world.translation) for n in ('shoulder_', 'fore_', 'hand_')} for s in 'LR'}
def old_fists(O, k_by_side, sho_z, slide=None):
    """pose the old rig exactly as animate.apply_keys does; return world fist centres"""
    for s in 'LR':
        p = k_by_side[s]; sl = (slide or {}).get(s, (0.0, 0.0, 0.0))
        O['upper_' + s].rotation_euler = [math.radians(a) for a in p['up']]; O['fore_' + s].rotation_euler = (math.radians(p['el']), 0, 0)
        O['hand_' + s].rotation_euler = (math.radians(p['wr'][0]), math.radians(sl[3] if len(sl) > 3 else 0.0) if False else 0, math.radians(p['wr'][1]))
        O['shoulder_' + s].location = (O['shoulder_' + s].location.x, -sl[1], sho_z[s] + p['lift'] + sl[2])
        O['shoulder_' + s].rotation_euler = (0, math.radians(sl[0]) if s == 'L' else -math.radians(sl[0]), 0)
    bpy.context.view_layer.update()
    return {s: np.array(O['hand_' + s].matrix_world @ GRIP[s]) for s in 'LR'}

def run_base(label, blend, patch):
    bpy.ops.wm.open_mainfile(filepath=os.path.join(BLD, blend)); O = old_rig_setup()
    sk0 = json.load(open(os.path.join(HERE, 'skeletons', 'M04.json')))
    rp = rest_positions(O)
    if patch:        # joint positions of THIS blend (shoulder, elbow, wrist; forearm_twist = elbow)
        for s in 'LR':
            sk0['joints']['shoulder_' + s] = sk0['joints']['scapula_' + s] = [float(v) for v in rp[s]['shoulder_']]
            sk0['joints']['elbow_' + s] = sk0['joints']['forearm_twist_' + s] = [float(v) for v in rp[s]['fore_']]
            sk0['joints']['wrist_' + s] = [float(v) for v in rp[s]['hand_']]
    sk = fk.prepare(sk0); sho_z = {s: O['shoulder_' + s].location.z for s in 'LR'}
    print('\n=== BASE %s: %s%s  (upper arm %.2f px, forearm %.2f px)' % (label, blend, ' + M04 skeleton patched to its joints' if patch else ' + skeletons/M04.json unpatched',
          np.linalg.norm(sk['J']['elbow_L'] - sk['J']['shoulder_L']), np.linalg.norm(sk['J']['wrist_L'] - sk['J']['elbow_L'])))
    worst_all = 0.0; nviol = {}
    for name, mv in moves.items():
        worst = 0.0; nk = 0
        for k in mv['keys']:
            kb = {'L': k, 'R': co.mirror(k)} if mv.get('mirror', True) else {'L': k, 'R': k['R']}
            ref = old_fists(O, kb, sho_z)
            pose = co.key_to_pose(k, mv.get('mirror', True))
            res = fk.fk(sk, pose, limits='report')                       # report only: clamping would move the fist (the old moves go past some limits)
            for s in 'LR': worst = max(worst, float(np.linalg.norm(res['fist'][s] - ref[s])))
            for v in res['violations']: nviol[(v[0], v[1])] = nviol.get((v[0], v[1]), 0) + 1
            nk += 1
        worst_all = max(worst_all, worst)
        print('  %-14s keys %2d  max fist error %.6f px' % (name, nk, worst))
    print('  ALL 8 moves max error %.6f px  (%s)' % (worst_all, 'PASS' if worst_all < 0.1 else 'FAIL'))
    print('  limit reports over all keys (joint, axis: count): %s' % (', '.join('%s %s x%d' % (a, b, c) for (a, b), c in sorted(nviol.items())) or 'none'))
    # random poses: all arm joints + wrist deviation + scapula slide and upward rotation
    random.seed(7); worst = 0.0
    for i in range(300):
        up = [random.uniform(-150, 20), random.uniform(-30, 120), random.uniform(-40, 40)]
        el = -random.uniform(0, 140); wr = [random.uniform(-50, 50), random.uniform(-180, 20)]; lift = random.uniform(-2, 6)
        prot = random.uniform(-3, 3); ur = random.uniform(-5, 40); dev = random.uniform(-15, 25)
        k = {'up': up, 'el': el, 'wr': wr, 'lift': lift, 'head': 0}
        kb = {'L': k, 'R': co.mirror(k)}
        for s in 'LR':                       # wrist deviation: hand rotation y (L: +dev; R mirror)
            pass
        for s in 'LR':
            O['hand_' + s].rotation_euler = (0, 0, 0)
        # old rig with the extras: shoulder slide (y = -prot, z = lift) and shoulder rotation y = ur, hand y = dev
        for s in 'LR':
            p = kb[s]; sg = 1 if s == 'L' else -1
            O['upper_' + s].rotation_euler = [math.radians(a) for a in p['up']]; O['fore_' + s].rotation_euler = (math.radians(p['el']), 0, 0)
            O['hand_' + s].rotation_euler = (math.radians(p['wr'][0]), math.radians(sg * dev), math.radians(p['wr'][1]))
            O['shoulder_' + s].location = (O['shoulder_' + s].location.x, -prot, sho_z[s] + lift); O['shoulder_' + s].rotation_euler = (0, math.radians(sg * ur), 0)
        bpy.context.view_layer.update()
        ref = {s: np.array(O['hand_' + s].matrix_world @ GRIP[s]) for s in 'LR'}
        pose = co.key_to_pose(k)
        for s in 'LR':
            pose['scapula_' + s].update({'protraction_retraction': prot, 'upward_rotation': ur}); pose['wrist_' + s]['radial_ulnar_deviation'] = dev
        res = fk.fk(sk, pose, limits='off')
        for s in 'LR': worst = max(worst, float(np.linalg.norm(res['fist'][s] - ref[s])))
    print('  300 random poses (+ wrist deviation, scapula slide x/up and upward rotation): max fist error %.6f px' % worst)
    for s in 'LR': O['shoulder_' + s].location.y = 0; O['shoulder_' + s].rotation_euler = (0, 0, 0)
    return sk

skA = run_base('A', 'lifter_lightdetail_L16_U2_F0.blend', True)
skB = run_base('B', 'lifter_base3.blend', False)
sk = fk.load_skeleton('M04')

print('\n=== rest pose of M04: parts identity? joints equal skeleton? COM')
r0 = fk.fk(sk, {}, limits='report')
print('  max |joint - rest| %.2e   fist L %s   com %s   (skeleton com %s, box-centre estimate %s)' % (
    max(float(np.abs(r0['joints'][k] - sk['J'][k]).max()) for k in r0['joints'] if k in sk['J']), np.round(r0['fist']['L'], 3), np.round(r0['com'], 2), sk['com'], np.round(sk['com_rest_parts'], 2)))
print('  carrying angle of M04: rest geometry %.2f deg, textbook %.1f deg (fk uses the geometry; carrying="textbook" adds the difference)' % fk.carrying_angle(sk))

print('\n=== coupling self-test: arm raised sideways by E (abduction), thorax-relative; scapula values + the blade-relative shoulder angle')
for E in (0, 30, 90, 150):
    p = fk.apply_coupling(sk, {'shoulder_L': {'abduction_adduction': E}, 'shoulder_R': {'abduction_adduction': E}})
    sc, sh = p['scapula_L'], p['shoulder_L']
    r = fk.fk(sk, p); r_ref = fk.fk(sk, {'shoulder_L': {'abduction_adduction': E}, 'shoulder_R': {'abduction_adduction': E}})
    print('  E %3d: upward_rotation %5.1f deg  elevation %4.2f px  protraction %4.2f px  shoulder abd %6.1f (rel. blade)  elbow moved by the coupling %.2f px  elbow z %.2f' % (
        E, sc['upward_rotation'], sc['elevation_depression'], sc['protraction_retraction'], sh['abduction_adduction'], float(np.linalg.norm(r['joints']['elbow_L'] - r_ref['joints']['elbow_L'])), r['joints']['elbow_L'][2]))
for fl in (0, 90, 150):
    p = fk.apply_coupling(sk, {'shoulder_L': {'flexion_extension': fl}}); print('  flexion %3d: upward_rotation %5.1f  protraction %4.2f  shoulder (flex, abd, rot) rel. blade = %s' % (
        fl, p['scapula_L']['upward_rotation'], p['scapula_L']['protraction_retraction'], tuple(round(p['shoulder_L'].get(k, 0.0), 1) for k in ('flexion_extension', 'abduction_adduction', 'internal_external_rotation'))))
print('  forearm twist 60 -> (forearm block, hand extra) = %s' % (fk.forearm_twist_share(60.0),))
lim = fk.fk(sk, {'elbow_L': {'flexion': 170}, 'knee_L': {'flexion': -10}, 'shoulder_L': {'flexion_extension': 200}})
print('  limits clamp+report demo: %s' % lim['violations'])

print('\n=== speed (numpy, one pose at a time)')
pose = co.key_to_pose(moves['press_bar_v1']['keys'][3]); n = 2000; t0 = time.perf_counter()
for i in range(n): fk.fk(sk, pose)
dt = time.perf_counter() - t0; print('  full fk (31 matrices, parts, COM, limits): %.0f poses/s (%.3f ms/pose)' % (n / dt, dt / n * 1000))
ids = sorted(f[:-5] for f in os.listdir(os.path.join(HERE, 'skeletons')) if f.endswith('.json')); bad = 0; t0 = time.perf_counter()
for b in ids:
    s_ = fk.load_skeleton(b); r = fk.fk(s_, pose)
    if not np.all(np.isfinite(r['fist']['L'])) or float(np.linalg.norm(fk.fk(s_, {})['com'] - np.array(s_['com']))) > 3.0: bad += 1; print('  ', b, 'com off by', np.round(fk.fk(s_, {})['com'] - np.array(s_['com']), 2))
print('  %d skeletons loaded and posed OK in %.2f s; rest COM (box centres) within 3 px of the stored voxel COM: %s' % (len(ids), time.perf_counter() - t0, 'all' if not bad else '%d off' % bad))
