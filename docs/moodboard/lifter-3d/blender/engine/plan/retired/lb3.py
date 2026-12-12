# L3: solve.balance_posture (kind load_line) called from the test with strict 1, spine_share 1, cap 10, on press_bar and press_db x 5 bodies. Compares with DIAGNOSIS "Load balance (round 4)" section 2 (within 0.3, jump 0.05):
# ankles, spine back, bar from the line, COM, head step, turn / fist. Also: arm q byte-equal to the plain track, head gap equal to L0 (0.01), toe slide < 1e-6, and with NO balance block the track equals the manual old pipeline.
import os, sys, copy; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
from load_balance import measure
T = {  # body: (bar: ankles lo, hi, spine, bar off lo, hi, COM lo, hi, head step, turn, fist, jump), (dumbbells: same)
 'M04': ((-3.9, 5.1, 9.8, -1.4, 1.7, 0.2, 5.3, 7.6, 17.7, 7.98, 0.45), (-4.8, 5.1, 9.9, -1.7, 1.7, 0.2, 6.3, 7.3, 17.5, 7.74, 0.46)),
 'F00': ((-1.6, 4.7, 9.1, -1.0, 1.1, 0.6, 3.9, 5.2, 17.6, 7.99, 0.40), (-2.0, 4.8, 9.3, -0.9, 1.2, 0.6, 4.4, 5.7, 16.4, 7.76, 0.56)),
 'M44': ((-6.0, 5.1, 10.0, -2.0, 1.8, 0.6, 6.2, 8.3, 18.2, 7.80, 0.38), (-6.9, 5.0, 10.0, -1.8, 1.9, 0.6, 7.1, 8.4, 19.4, 7.74, 0.37)),
 'M00': ((-2.0, 4.7, 9.2, -0.9, 1.3, 0.2, 4.5, 6.1, 16.8, 7.88, 0.43), (-2.0, 4.8, 9.1, -1.1, 1.3, 0.2, 4.8, 6.1, 16.5, 7.74, 0.46)),
 'F44': ((-4.4, 4.9, 9.8, -1.1, 1.7, 0.9, 5.1, 7.0, 19.6, 8.42, 0.39), (-5.3, 4.9, 9.9, -0.9, 1.7, 0.9, 5.9, 6.8, 19.3, 8.50, 0.39))}
BAL = {'kind': 'load_line', 'strict': 1.0, 'spine_share': 1.0, 'spine_max_deg': 10.0, 'over_foot': 0.5, 'line_offset': 0.0, 'ankle_limit': 7.0, 'smooth_passes': 2}
L0 = json.load(open(os.path.join(ENG, 'plan', 'runs', 'lb0.json'))); out = {}; fails = 0
for j, lid in enumerate(('press_bar', 'press_db')):
    gt = 'bar' if lid == 'press_bar' else 'dumbbell'
    for b in BODIES:
        sk = skel(b); lift = solve.load_lift(lift_path(lid), None); itype = lift['implement']['type']; share = solve.lift_share(lift)
        plain = solve.solve_lift(sk, copy.deepcopy(lift) if False else dict(lift, press_lean=dict(lift['press_lean'], deg=0.0)))
        lb = dict(lift, balance=BAL); t0 = time.time(); tr = solve.solve_lift(sk, lb); dt = time.time() - t0
        qeq = all(f['q'] == g['q'] and f['fist'] == g['fist'] and f['neck'] == g['neck'] for f, g in zip(tr['frames'], plain['frames']))
        r = measure(sk, tr, itype, gt, share); fr = tr['frames']; Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; ll = checks.load_line_check(sk, Rs, [f['u'] for f in fr]); pc = checks.posture_checks(sk, fr, Rs)
        e = T[b][j]; got = (r['ankle'][0], r['ankle'][1], max(r['spine']), ll['off_px'][0], ll['off_px'][1], r['com'][0] + 0, r['com'][1], r['head_step'], r['turn'], r['fist'], r['jump'])
        mid = checks.foot_y(sk, 0.5); com = r['com']; got = list(got); got[5] = com[0]; got[6] = com[1]
        # COM in the table is measured from mid-foot like lb_press: r['com'] is already relative to mid-foot
        tol = [0.3] * 10 + [0.05]; match = all(abs(a - c) <= t for a, c, t in zip(got, e, tol)); gap0 = L0[key(lid, None) + '_' + b]['gap']; gap_ok = abs(r['gap'] - gap0) <= 0.01
        ok = match and qeq and gap_ok and pc['lines']['toe_slide'] and not any(x['what'].startswith('balance: ankle') for x in tr['report'])
        fails += 0 if ok else 1; out[lid + '_' + b] = {'got': got, 'expect': e, 'load_line': ll, 'posture': pc, 'gap': r['gap'], 'gap_L0': gap0, 'q_equal': qeq}
        print('%s %-9s %s | ankles %+.1f..%+.1f (%+.1f..%+.1f) spine %.1f (%.1f) bar off %+.1f..%+.1f (%+.1f..%+.1f) COM %+.1f..%+.1f (%+.1f..%+.1f) head %.1f (%.1f) turn %.1f (%.1f) fist %.2f (%.2f) jump %.2f (%.2f) | gap %.2f (L0 %.2f) q equal %s slide %s | %.1fs' % ('PASS' if ok else 'FAIL', lid, b, got[0], got[1], e[0], e[1], got[2], e[2], got[3], got[4], e[3], e[4], got[5], got[6], e[5], e[6], got[7], e[7], got[8], e[8], got[9], e[9], got[10], e[10], r['gap'], gap0, qeq, pc['toe_slide_px'], dt), flush=True)
# no balance block: the plain solve_lift equals the manual old pipeline
sk = skel('M04'); lift = solve.load_lift(lift_path('press_bar'), None); a = solve.solve_lift(sk, lift); m_ = solve._solve_lift(sk, lift); solve.normalise_branch(sk, m_); solve.apply_press_lean(sk, m_, lift.get('press_lean')); solve.apply_balance(sk, m_, 'bar', solve.lift_share(lift))
same = json.dumps(a['frames'], default=float) == json.dumps(m_['frames'], default=float); fails += 0 if same else 1; print('%s no balance block: track equals the old pipeline (%s)' % ('PASS' if same else 'FAIL', same))
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'lb3.json'), 'w'), default=float); print('LB3', 'PASS' if fails == 0 else 'FAIL (%d)' % fails)
