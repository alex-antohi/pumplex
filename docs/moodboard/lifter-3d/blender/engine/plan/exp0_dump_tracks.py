# read-only: print the solved tracks (current, failed round) per frame + the check numbers
import json, os, sys
H = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); T = os.path.join(H, 'tracks')
for k in ['press_bar', 'press_db', 'upright_safe', 'upright_ref', 'curl_bar', 'raise', 'shrug', 'front_raise', 'hammer', 'curl_db']:
    tr = json.load(open(os.path.join(T, k + '_M04.json'))); ck = tr.get('checks', {})
    print('=====', k, 'solve_s', tr.get('solve_seconds'), 'nfk', tr.get('nfk'), 'report', [(r['what'], r['by'], len(r['frames'])) for r in tr['report']])
    for key in ['speed_jump_ratio (<0.7)', 'grip_roll_error_max_deg', 'fist_step_max_px (<=5)', 'joint_step_max_deg', 'forearm_lean_side_deg', 'face_visible_at_90', 'face_visible_frames_ge_40pct', 'balance', 'yielded', 'gear_overlap_faces', 'gear_overlap_with', 'arm_into_body_px', 'rules', 'frame_shift_px']:
        print('  ', key, ck.get(key))
    print('   flags', len(ck.get('engine_range_flags', [])), ck.get('engine_range_flags', [])[:4])
    if k in ('press_bar', 'press_db', 'upright_safe', 'upright_ref'):
        for i, f in enumerate(tr['frames']):
            q = f['q']; print('   %2d u %.3f  flex %7.1f abd %7.1f rot %7.1f elb %6.1f tw %6.1f elev %4.1f prot %4.1f neck %5.1f wr %s fist %s err %.2f pen %.2f' % (i, f['u'], q['flex'], q['abd'], q['rot'], q['elbow'], q['twist'], q['elev'], q['prot'], f['neck'], [round(x) for x in f.get('wrist', [])], [round(x, 1) for x in f['fist']], f['fist_err'], f.get('pen', 0)))
