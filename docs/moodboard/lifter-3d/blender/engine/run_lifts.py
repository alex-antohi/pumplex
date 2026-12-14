# engine/run_lifts.py: STEP 0.5. Solve every lift file of engine/lifts/ on M04 (checks with the real meshes of lifter_base3.blend) and, numbers only, on the extreme bodies.
# Run: blender -b -P engine/run_lifts.py [-- lift_id ...]    Writes engine/tracks/<lift>[_<variant>]_<body>.json (track + checks) and engine/tracks/reach_report.json
import bpy, json, math, os, sys, time
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(HERE); sys.path.insert(0, HERE); sys.path.insert(0, BLD)
import fk, solve, checks
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
EXTREME = ['F00', 'M44', 'M00', 'F44']; OUT = os.path.join(HERE, 'tracks'); os.makedirs(OUT, exist_ok=True)
GT = {'bar': 'bar', 'bar_short': 'bar_short', 'dumbbell': 'dumbbell'}
def jobs():
    for lid, path in solve.load_all().items():
        if args and lid not in args: continue
        raw = json.load(open(path))
        for v in (list(raw.get('variants', {})) or [None]): yield lid, path, v
bpy.ops.wm.open_mainfile(filepath=os.path.join(BLD, 'lifter_base3.blend')); rig = checks.Rig('base3'); sk04 = fk.load_skeleton('M04')
reach = {}; summary = []
for lid, path, v in jobs():
    key = lid + ('_' + v if v else ''); t0 = time.time(); tr = solve.solve_lift(sk04, path, v); ts = time.time() - t0
    lift = solve.load_lift(path, v); poses = [solve.track_pose(f) for f in tr['frames']]
    ck = checks.check_frames(sk04, rig, poses, lid, gtype=GT[lift['implement']['type']], ranges='engine', top=max(range(len(tr['frames'])), key=lambda i: tr['frames'][i]['u']), zo=0.0, report=tr['report'], goals=[f['fist_err'] for f in tr['frames']], wrist_open=lift.get('wrist_open'))
    ck.update(checks.extra_checks(sk04, rig, poses, GT[lift['implement']['type']], [solve.grip_theta(lift['implement'], f['u']) for f in tr['frames']], solve.FAMILY_RULES, lift['implement']['type'], solve.lift_weight(sk04, lift))); ck['yielded'] = {'head_moved_max_deg': round(max(abs(f['neck'] - f.get('neck_script', f['neck'])) for f in tr['frames']), 1), 'gear_moved_off_goal_max_px': round(max(f['fist_err'] for f in tr['frames']), 2), 'contacts_declared': lift.get('contacts', []), 'clearance_penetration_max_px': round(max(f.get('pen', 0.0) for f in tr['frames']), 2)}
    R0 = fk.fk(sk04, poses[0], limits='off'); R0['parts']['thigh'] = R0['parts']['thigh_L']; R0['parts']['shin'] = R0['parts']['shin_L']; ck['resting_contacts'] = [p_ for p_ in ('chest', 'head', 'thigh', 'shin') if checks.gear_gap(sk04, [R0], GT[lift['implement']['type']], p_)[0] <= 0.5]      # round 4c G7: derived from the rest frame (the gear within 0.5 px of a body part), not typed
    tr['checks'] = ck; tr['solve_seconds'] = round(ts, 1); json.dump(tr, open(os.path.join(OUT, key + '_M04.json'), 'w'), indent=1, default=lambda o: o.tolist() if hasattr(o, 'tolist') else float(o))
    r = ck['rules']; print('%-14s M04 solve %.1fs fist_err %.3f  overlap %s into_body %.2f ranges flags %d  jump %.2f  relax %s' % (key, ts, ck['contacts']['fist_error_max_px'], ck.get('gear_overlap_faces'), ck.get('arm_into_body_px', -1), len(ck['engine_range_flags']), ck['speed_jump_ratio (<0.7)'], [(x['what'], x['by']) for x in tr['report']]), flush=True)
    print('     resting contacts', ck['resting_contacts'], '| rules', r, '| flags', ck['engine_range_flags'][:2], '| overlap with', ck.get('gear_overlap_with'), '| visible', ck['visible']['inside_frame_at_0_45_90_135'], flush=True)
    reach[key] = {'M04': {'max_fist_err': ck['contacts']['fist_error_max_px'], 'relaxed': tr['report']}}
    for b in EXTREME:
        skb = fk.load_skeleton(b); t0 = time.time(); trb = solve.solve_lift(skb, path, v); nv = 0
        for f in trb['frames']: nv += len(fk.fk(skb, solve.track_pose(f), limits='report')['violations'])
        reach[key][b] = {'max_fist_err': round(max(f['fist_err'] for f in trb['frames']), 3), 'limit_violations': nv, 'relaxed': trb['report'], 'seconds': round(time.time() - t0, 1)}
        json.dump(trb, open(os.path.join(OUT, key + '_' + b + '.json'), 'w'), indent=1, default=lambda o: o.tolist() if hasattr(o, 'tolist') else float(o))
        print('     %s fist_err %.3f viol %d relaxed %s' % (b, reach[key][b]['max_fist_err'], nv, [(x['what'], x['by'], len(x['frames'])) for x in trb['report']]), flush=True)
    json.dump(reach[key], open(os.path.join(OUT, 'reach_' + key + '.json'), 'w'), indent=1, default=lambda o: o.tolist() if hasattr(o, 'tolist') else float(o))      # one file per lift: parallel processes never write the same file
