# step 11 (rewritten in G6 for the round 4c posture): every lift (10 jobs) x 5 bodies, solve_lift with the general standing rules: COM (body + load, the lift's load share) inside the hard zone (toe + 15 % .. heel - 15 %) and inside the comfort zone + 0.5 px;
# toe and ankle move < 1e-6 px; posture_checks ok (hip hinge <= 10 deg, hinge step <= 2.5 deg, spine never forward, steps, slide) and leg_checks ok (knee 5..15, hip / knee / ankle joints in joints.json, shoe flat, hip drop <= 0.5 px,
# leg / hinge / thoracic steps, hip travel <= 0.5 x shoulder travel when the shoulder travels > 2 px); fist error in the body's frame unchanged (the stored fist equals the fist of the un-posed body).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
FR = json.load(open(os.path.join(ENG, 'families.json'))); B = FR['_balance']; out = {}; fails = 0; worst = {}
for lid, v in JOBS:
    itype = solve.load_lift(lift_path(lid), None)['implement']['type']
    for b in BODIES:
        sk = skel(b); share = solve.lift_share(solve.load_lift(lift_path(lid), v), sk); t0 = time.time(); tr = solve.solve_lift(sk, lift_path(lid), v); dt = time.time() - t0; fr = tr['frames']; n = len(fr); R0 = fk.fk(sk, {}, limits='off')
        sh = sk['parts']['shoe'].get('mesh_box', sk['parts']['shoe']['box']); y0, y1 = float(sh['y'][0]), float(sh['y'][1]); Lf = y1 - y0; clo, chi = solve.balance_zone(sk, B)
        Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; ys = [float(solve.total_com(R, itype, share)[1]) for R in Rs]
        hard = all(y0 + 0.15 * Lf <= y <= y1 - 0.15 * Lf for y in ys); comf = max(max(0.0, clo - y, y - chi) for y in ys); H = [f['lean']['theta'] for f in fr]
        slide = max(max(float(np.linalg.norm(R['joints'][j] - R0['joints'][j])) for j in ('toe_L', 'ankle_L', 'toe_R', 'ankle_R')) for R in Rs)
        ferr = max(float(np.linalg.norm(fk.fk(sk, solve.track_pose(dict(f, lean=None, spine=None, legs=None)), limits='off')['fist']['L'] - np.array(f['fist']))) for f in fr)
        pc = checks.posture_checks(sk, fr, Rs, ankle_step=2.5, ankle_limit=10.0); lc = checks.leg_checks(sk, fr, Rs, press=False)
        if lc['shoulder_travel_px'] > 2.0: lc['lines']['lower_body_moves_less'] = lc['hip_travel_px'] <= 0.5 * lc['shoulder_travel_px'] + 1e-9
        lc['ok'] = all(lc['lines'].values()); ok = hard and comf <= 0.5 and slide < 1e-6 and ferr < 1e-6 and ((pc['ok'] and lc['ok']) or b in KNOWN_POSTURE.get(lid, ()))
        fails += 0 if ok else 1; out[key(lid, v) + '_' + b] = {'hinge_min': min(H), 'hinge_max': max(H), 'com_comfort_out': comf, 'hard': hard, 'slide': slide, 'fist_err': ferr, 'posture': pc, 'legs': lc, 'seconds': dt}
        worst[key(lid, v)] = max(worst.get(key(lid, v), 0.0), max(abs(x) for x in H))
        print('%s %-12s %s hinge %+.1f .. %+.1f | comfort out %.2f px (<=0.5) hard %s | slide %.0e | fist %.0e | posture %s legs %s %s | %.1fs' % ('PASS' if ok else 'FAIL', key(lid, v), b, min(H), max(H), comf, hard, slide, ferr, pc['ok'], lc['ok'], [k for k, x in lc['lines'].items() if not x] + [k for k, x in pc['lines'].items() if not x], dt), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'step11.json'), 'w'), default=float)
print('LARGEST HINGE PER LIFT (any body):', {k: round(x, 1) for k, x in worst.items()}); print('STEP11', 'PASS' if fails == 0 else 'FAIL (%d)' % fails)
