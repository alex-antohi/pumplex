# Round 6 step A7: curl_bar (derived grip), front_raise and shrug on the arm search (still parts, the end by H3, the second pass for the shoulder rhythm). 5 bodies, the three lifts in section 4 form.
# PASS: no old keys in the lift file; limit excess 0.0 (frames, and 240 samples of the curve); hand within 2 deg of the handle line (bars and the front raise dumbbells held on one line; side and palm checked by grip_check); gear to thigh >= 1 px, gear to chest >= 0.5 px (curl);
# curl_bar: elbow at the top >= 125 on all five (M44 / F44 end at the chest, gap shown), wrist sideways <= 9 (6.3 / 2.7 / 8.2 / 5.8 / 2.6: the derived grip is the WIDEST the forearm twist allows, 80 to 84 deg of 85, so the wrist takes up to 8 deg in the middle of the rep and 0 at both ends;
# the A1 note "3 deg" was the scan's best state, not a path), 24-frame turn <= 20 and within +1.0 / fist +0.5 of section 7; front_raise and shrug: turn / fist within +1.0 / +0.5 of section 7, jump <= 0.6 (the shrug has no turn: not read);
# shrug fist travel 1.0 +- 0.1 (the girdle rise), front_raise: the shoulder block rises at the top (rhythm), printed.
import os, sys, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, arm, rep, checks
S7 = {'curl_bar': ([18.8, 18.8, 17.1, 19.1, 18.8], [7.72, 7.74, 7.05, 7.86, 7.68]), 'front_raise': ([11.7, 11.8, 10.1, 11.8, 10.4], [8.95, 9.85, 7.82, 9.85, 8.37]), 'shrug': ([0, 0, 0, 0, 0], [1.0] * 5)}
TH = {'curl_bar': 90.0, 'front_raise': -90.0, 'shrug': -90.0}; GT = {'curl_bar': 'bar', 'front_raise': 'dumbbell', 'shrug': 'bar'}
bad = 0; out = {}
for lid in ('curl_bar', 'front_raise', 'shrug'):
    raw = json.load(open(lift_path(lid))); clean = all(k not in raw for k in ('family', 'tempo', 'implement', 'path', 'arc', 'handle', 'variants', 'why', 'wishes'))
    for i, b in enumerate(BODIES):
        sk = skel(b); lift = solve.load_lift(lift_path(lid), None); t0 = time.time(); tr = solve._solve_lift(sk, lift); c = tr['curve']; fr = tr['frames']; poses = [solve.track_pose(f) for f in fr]; Rs = [fk.fk(sk, p, limits='off') for p in poses]
        for R_ in Rs: R_['parts']['thigh'] = R_['parts']['thigh_L']
        m = step_metrics(sk, fr, solve.track_pose); tw = arm.twist_range(lift['implement']['grip']); exc = max(f['lim_excess_deg'] for f in fr); dense = max(rep.frame_excess(rep.pose_at(tr, k / 240.0), tw) for k in range(240))
        gc = checks.grip_check(Rs, 'bar_axis', [TH[lid]] * len(Rs), poses, max(range(len(fr)), key=lambda k: fr[k]['u'])); hand = max(gc['max_deg'], gc.get('signed_max_deg', 0.0))
        th = checks.gear_gap(sk, Rs, GT[lid], 'thigh')[0]; ch = checks.gear_gap(sk, Rs, GT[lid], 'chest')[0]; top = max(fr, key=lambda f: f['u']); side = max(abs(f['wrist'][1]) for f in fr)
        ok = clean and exc <= 0.05 and dense <= 0.05 and hand <= 2.0 and th >= 1.0 and ch >= 0.5 and m['fist_step'] <= S7[lid][1][i] + 0.5
        if lid != 'shrug': ok = ok and m['turn_max'] <= S7[lid][0][i] + 1.0 and m['jump'] <= 0.6
        if lid == 'curl_bar': ok = ok and top['q']['elbow'] >= 125.0 and side <= 9.0 and m['turn_max'] <= 20.0
        if lid == 'shrug': ok = ok and abs(m['fist_step'] - 1.0) <= 0.1
        bad += 0 if ok else 1; out[lid + '|' + b] = dict(turn=m['turn_max'], fist=m['fist_step'], jump=m['jump'], hand=hand, thigh=th, chest=ch, side=side, elbow=top['q']['elbow'], rep=c['rep_length'], grip=tr['route_info'].get('width'), elev=top['q']['elev'])
        print('%s %s %s | clean %s | grip %s | elbow top %.1f | wrist side %.1f | 24-frame turn %.1f (s7 %.1f) fist %.2f (s7 %.2f) jump %.2f | hand off line %.1f deg | shoulder rise at top %.1f px | thigh %.1f chest %.1f | excess %.2f (240: %.2f) | rep length %.3f | %.0fs' % ('PASS' if ok else 'FAIL', lid, b, clean, tr['route_info'].get('width'), top['q']['elbow'], side, m['turn_max'], S7[lid][0][i], m['fist_step'], S7[lid][1][i], m['jump'], hand, top['q']['elev'], th, ch, exc, dense, c['rep_length'], time.time() - t0), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'a7.json'), 'w'), default=float); print('A7', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
