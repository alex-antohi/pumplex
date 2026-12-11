# press_lean variants (family press_load / press_lean deg): L = 0 (step 11 only), 4, 8. press_bar and press_db on 5 bodies: step 5/6 numbers (turn, fist step, jump, head gap in frames + fine), whole-body lean range (deg), COM y range over the foot,
# comfort / hard zone, spine joints inside their limits, lean step, and the lockout line (bar, shoulder, hips, mid-foot: spread of y in px).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
FR = json.load(open(os.path.join(ENG, 'families.json'))); B = FR['_balance']; out = {}; fails = 0
for lid, gt in (('press_bar', 'bar'), ('press_db', 'dumbbell')):
    for Ldeg, HIP in ((0.0, 0.0), (4.0, 0.0), (8.0, 0.0), (8.0, 1.5), (8.0, 3.0)):
        for b in BODIES:
            sk = skel(b); lift = solve.load_lift(lift_path(lid), None); lift['press_lean'] = dict(lift['press_lean'], deg=Ldeg, hip_px=HIP); t0 = time.time(); tr = solve.solve_lift(sk, lift); dt = time.time() - t0; fr = tr['frames']; n = len(fr)
            m = step_metrics(sk, fr, solve.track_pose); poses = [solve.track_pose(f) for f in fr]; Rs = [fk.fk(sk, p, limits='off') for p in poses]; Rf = [fk.fk(sk, p, limits='off') for p in tr['fine']]
            gh, _ = checks.gear_gap(sk, Rs, gt, 'head'); ghf, _ = checks.gear_gap(sk, Rf, gt, 'head'); itype = lift['implement']['type']; share = solve.lift_share(lift); ys = [float(solve.total_com(R, itype, share)[1]) for R in Rs]
            sh = sk['parts']['shoe'].get('mesh_box', sk['parts']['shoe']['box']); y0, y1 = float(sh['y'][0]), float(sh['y'][1]); Lf = y1 - y0; clo, chi = solve.balance_zone(sk, B)
            th = [f['lean']['theta'] for f in fr]; hard = all(y0 + 0.15 * Lf <= y <= y1 - 0.15 * Lf for y in ys); comf = max(max(0.0, clo - y, y - chi) for y in ys); step = max(abs(th[(i + 1) % n] - th[i]) for i in range(n))
            spine = max([max(abs(f.get('spine', {}).get('j_belt', 0.0)), 0.0) for f in fr] + [0.0]); sp_ok = all(-10 <= f.get('spine', {}).get('j_belt', 0.0) and -15 <= f.get('spine', {}).get('j_chest', 0.0) for f in fr)
            top = max(range(n), key=lambda i: fr[i]['u']); Rt = Rs[top]; line = [float(Rt['fist']['L'][1]), float(Rt['joints']['shoulder_L'][1]), float(Rt['joints']['pelvis'][1]), float((sk['parts']['shoe'].get('mesh_box', sk['parts']['shoe']['box'])['y'][0] + sk['parts']['shoe'].get('mesh_box', sk['parts']['shoe']['box'])['y'][1]) / 2)]
            ok = hard and comf <= 0.5 and max(abs(x) for x in th) <= 6.0 + 1e-9 and step <= 1.0 and sp_ok and m['turn_max'] <= 27.0 and m['jump'] <= 0.6 and gh >= 0.9 and ghf >= 0.9 and (lid == 'press_db' or m['fist_step'] <= 10.0) and tr['report'].count(0) == 0
            fails += 0 if ok else 1; out['%s_L%d_H%.1f_%s' % (lid, Ldeg, HIP, b)] = {'lean': [min(th), max(th)], 'com_y': [min(ys), max(ys)], 'zone': [clo, chi], 'metrics': m, 'gap': [gh, ghf], 'line_y': line, 'comfort_out': comf, 'step': step}
            print('%s %-9s L%d H%.1f %s | turn %.1f fist %.2f jump %.2f | head gap %.2f / %.2f | whole-body lean %+.1f..%+.1f step %.2f | COM y %.1f..%.1f (zone %.1f..%.1f, out %.2f) hard %s | spine ok %s | lockout y fist/shoulder/hip/foot %s | %.1fs' % ('PASS' if ok else 'FAIL', lid, Ldeg, HIP, b, m['turn_max'], m['fist_step'], m['jump'], gh, ghf, min(th), max(th), step, min(ys), max(ys), clo, chi, comf, hard, sp_ok, [round(x) for x in line], dt), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'press_lean.json'), 'w'), default=float); print('PRESS_LEAN', 'PASS' if fails == 0 else 'FAIL (%d)' % fails)
