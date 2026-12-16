# Blender side of run.py (ticket 14): blender -b -P solve_blender.py -- <code> [<code> ...]
# Solves lifts/curl_bar.json on style_rule/skeletons/<code>.json with the engine as it is and runs the checks of engine/run_lifts.py on every frame.
# The mesh checks use the NEW body: CubeRig makes one closed mesh of cube faces per engine part (work/<code>.npz). The old mesh is never opened.
# Pass lines: the ones of engine/build_stop1.js (the engine's own result page), checks.py (balance, frame margin) and ENGINE-PROPOSAL 2h.
import bpy, json, os, sys, time
import numpy as np
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
BLD = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'blender')
ENG = os.path.join(BLD, 'engine')
sys.path.insert(0, ENG); sys.path.insert(0, BLD)
import fk, solve, checks, arm, gear

arm.CACHE_FILE = os.path.join(HERE, 'work', 'arm_cache.json')       # the engine's grip cache would else be written inside engine/plan/runs
OUT = os.path.join(HERE, 'tracks')
LIFT = os.path.join(solve.LIFTS_DIR, 'curl_bar.json')


def cube_faces(cubes):
    """the faces of one part's cubes that no cube of the same part covers -> (vertices (n*4, 3), faces)"""
    have = {tuple(c) for c in cubes.tolist()}
    verts = []
    for c in cubes.tolist():
        for axis in range(3):
            for sign in (-1, 1):
                nb = list(c); nb[axis] += sign
                if tuple(nb) in have:
                    continue
                p = list(c); p[axis] += sign > 0
                u, v = (axis + 1) % 3, (axis + 2) % 3
                q = [list(p) for _ in range(4)]
                q[1][u] += 1; q[2][u] += 1; q[2][v] += 1; q[3][v] += 1
                verts += q if sign > 0 else q[::-1]
    return np.array(verts, float), [(i, i + 1, i + 2, i + 3) for i in range(0, len(verts), 4)]


class CubeRig(checks.Rig):
    """checks.Rig with the parts taken from the style rule body instead of the objects of an old .blend"""
    def __init__(self, path):
        self.kind = 'cubes'; self.static = {}
        with np.load(path) as z:
            self.meta = json.loads(str(z['meta']))
            self.parts = {n.split(':', 1)[1]: cube_faces(z[n]) for n in z.files if n.startswith('cubes:')}
        self.gear = {}
        for k, f in (('bar', gear.make_barbell), ('bar_short', gear.make_bar_short), ('dumbbell', lambda: gear.make_dumbbell('db_tmp'))):
            o = f(); n = len(o.data.vertices); v = np.zeros(n * 3); o.data.vertices.foreach_get('co', v)
            self.gear[k] = (v.reshape(n, 3), [tuple(p.vertices) for p in o.data.polygons]); bpy.data.objects.remove(o)


def table(ck, tr):
    """[{check, value, limit, pass}] : one line per engine check. pass None = a number without a pass line."""
    r, b = ck['rules'], ck['balance']
    n = len(tr['frames'])
    rows = []
    add = lambda check, value, limit, ok: rows.append({'check': check, 'value': value, 'limit': limit, 'pass': None if ok is None else bool(ok)})
    add('hands on their goal (px)', ck['contacts']['fist_error_max_px'], '< 0.05', ck['contacts']['fist_error_max_px'] < 0.05)
    add('joint ranges, engine (flags)', len(ck['engine_range_flags']), '0', not ck['engine_range_flags'])
    add('joint ranges, old (flags)', len(ck['range_violations']), '0', not ck['range_violations'])
    add('bar through the body (faces)', ck['gear_overlap_faces'], '0', ck['gear_overlap_faces'] == 0)
    add('arm inside the body (cubes)', ck['arm_into_body_px'], '<= 0.5', ck['arm_into_body_px'] <= 0.5)
    add('gear inside, solver clearance (px)', ck['yielded']['clearance_penetration_max_px'], '<= 0.1', ck['yielded']['clearance_penetration_max_px'] <= 0.1)
    w = round(ck['bar_width_range'][1] - ck['bar_width_range'][0], 2)
    add('bar hand distance change (px)', w, '< 0.1', w < 0.1)
    add('bar tilt (deg)', ck['bar_tilt_max_deg'], '< 0.5', ck['bar_tilt_max_deg'] < 0.5)
    add('elbow drift (px)', r['elbow_drift_px (<=4)'], '<= 4', r['elbow_drift_px (<=4)'] <= 4)
    add('smooth loop (speed jump ratio)', ck['speed_jump_ratio (<0.7)'], '< 0.7', ck['speed_jump_ratio (<0.7)'] < 0.7)
    add('biggest hand step per frame (px)', ck['fist_step_max_px (<=5)'], '<= 5', ck['fist_step_max_px (<=5)'] <= 5)
    add('grip roll error (deg)', ck['grip_roll_error_max_deg'], '<= 30', ck['grip_roll_error_max_deg'] <= 30)
    face = ck['face_visible_frames_ge_40pct']
    add('face readable from the side (frames of %d)' % n, face, '>= 75 % of frames', face >= 0.75 * n)
    add('balance (frames off the feet)', len(b['bad_frames']), '0', b['balanced_all_frames'])
    add('body lean (deg, biggest)', max(abs(x) for x in b['lean_deg_range']), '<= 6', b['lean_within_6deg'])
    add('body lean step per frame (deg)', b['lean_step_max_deg'], '<= 1', b['lean_step_ok'])
    add('toe slide (px)', b['toe_slide_px'], '< 0.000001', b['toe_slide_px'] < 1e-6)
    add('left mirrors right (px)', ck['symmetry']['fist_mirror_error_px'], '< 0.01', ck['symmetry']['fist_mirror_error_px'] < 0.01)
    add('inside the picture at 4 angles', 'yes' if ck['visible']['inside_frame_at_0_45_90_135'] else 'no', 'yes', ck['visible']['inside_frame_at_0_45_90_135'])
    add('gear to top edge (px)', ck['frame_gear_top_px_below_edge'], '>= 4', ck['frame_gear_top_px_below_edge'] >= 4)
    add('gear to side edge (px)', ck['frame_side_px_to_edge'], '>= 4', ck['frame_side_px_to_edge'] >= 4)
    add('reach (things the solver relaxed)', len(tr['report']), '0', not tr['report'])
    return rows


def run(code):
    t0 = time.time()
    sk = fk.load_skeleton(os.path.join(os.path.dirname(HERE), 'skeletons', code + '.json'))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rig = CubeRig(os.path.join(HERE, 'work', code + '.npz'))
    lid = 'curl_bar'
    # the same calls as engine/run_lifts.py
    tr = solve.solve_lift(sk, LIFT, None)
    lift = solve.load_lift(LIFT, None)
    impl = lift['implement']['type']
    poses = [solve.track_pose(f) for f in tr['frames']]
    ck = checks.check_frames(sk, rig, poses, lid, gtype='bar', ranges='engine', top=max(range(len(tr['frames'])), key=lambda i: tr['frames'][i]['u']), zo=0.0, report=tr['report'],
                             goals=[f['fist_err'] for f in tr['frames']], wrist_open=lift.get('wrist_open'))
    ck.update(checks.extra_checks(sk, rig, poses, 'bar', [solve.grip_theta(lift['implement'], f['u']) for f in tr['frames']], solve.FAMILY_RULES, impl, solve.lift_weight(sk, lift)))
    ck['yielded'] = {'head_moved_max_deg': round(max(abs(f['neck'] - f.get('neck_script', f['neck'])) for f in tr['frames']), 1), 'gear_moved_off_goal_max_px': round(max(f['fist_err'] for f in tr['frames']), 2),
                     'contacts_declared': lift.get('contacts', []), 'clearance_penetration_max_px': round(max(f.get('pen', 0.0) for f in tr['frames']), 2)}
    R0 = fk.fk(sk, poses[0], limits='off'); R0['parts']['thigh'] = R0['parts']['thigh_L']; R0['parts']['shin'] = R0['parts']['shin_L']
    ck['resting_contacts'] = [p for p in ('chest', 'head', 'thigh', 'shin') if checks.gear_gap(sk, [R0], 'bar', p)[0] <= 0.5]
    tr['checks'] = ck
    tr['solve_seconds'] = round(time.time() - t0, 1)
    dump = lambda o: o.tolist() if hasattr(o, 'tolist') else float(o)
    with open(os.path.join(OUT, code + '.json'), 'w') as f:
        json.dump(tr, f, indent=1, default=dump)
    res = {'body': code, 'frames': len(tr['frames']), 'skeleton_file_matches_body': rig.meta['skeleton_file_matches_body'], 'weight': round(float(solve.lift_weight(sk, lift)), 3),
           'grip_width_sw': tr['route_info'].get('width'), 'seconds': tr['solve_seconds'], 'checks': table(ck, tr),
           'more': {'elbow_flex_start_top': ck['rules']['elbow flex start..top'], 'overlap_with': ck['gear_overlap_with'], 'overlap_frames': ck['gear_overlap_frames'], 'resting_contacts': ck['resting_contacts'],
                    'relaxed': tr['report'], 'range_flags': ck['engine_range_flags'][:6]}}
    with open(os.path.join(OUT, code + '.result.json'), 'w') as f:
        json.dump(res, f, indent=1, default=dump)
    print('RESULT', code, 'frames', res['frames'], 'seconds', res['seconds'], 'FAIL:', [(x['check'], x['value']) for x in res['checks'] if x['pass'] is False], flush=True)


os.makedirs(OUT, exist_ok=True)
for code in sys.argv[sys.argv.index('--') + 1:]:
    run(code)
everything = []
for f in sorted(os.listdir(OUT)):
    if f.endswith('.result.json'):
        with open(os.path.join(OUT, f)) as fh:
            everything.append(json.load(fh))
with open(os.path.join(HERE, 'results.json'), 'w') as fh:
    json.dump({'lift': 'curl_bar', 'bodies': everything}, fh, indent=1)
