# T3: solve.balance_posture (technique yield, kind load_line) with the press block of DIAGNOSIS 4b section 2 passed in, press_bar and press_db x 5 bodies. Compared with the prototype plan/load_balance/lb_tech.json (= the table of section 3), within 0.3:
# leg lean, hip hinge, thoracic, load from the line (bar off), centre of mass, turn / fist (0.3), jump (0.05). Arm q / fist / neck byte-equal to the plain track; head gap equal to L0 (0.01); posture_checks (hinge step limit 2.5), leg_checks (press), load_line_check (strict 0.75) ok.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
PRESS = {'kind': 'load_line', 'strict': 0.75, 'over_foot': 0.5, 'knee': 12.0, 'knee_top': 8.0, 'back': {'ankle': 0.15, 'hip': 0.40, 'lumbar': 0.10, 'thoracic': 0.35}, 'fwd': {'ankle': 0.30, 'hip': 0.70}, 'caps': {'lumbar': 4.0, 'thoracic': 9.0, 'ankle': 3.0}, 'smooth_passes': 2}
PROTO = json.load(open(os.path.join(ENG, 'plan', 'load_balance', 'lb_tech.json'))); L0 = json.load(open(os.path.join(ENG, 'plan', 'runs', 'lb0.json'))); out = {}; bad = 0
rng = lambda x: (min(x), max(x))
for lid in ('press_bar', 'press_db'):
    gt = 'bar' if lid == 'press_bar' else 'dumbbell'
    for b in BODIES:
        sk = skel(b); lift = solve.load_lift(lift_path(lid), None); itype = lift['implement']['type']; share = solve.lift_share(lift); t0 = time.time()
        plain = solve._solve_lift(sk, lift); solve.normalise_branch(sk, plain); tr = solve.solve_lift(sk, dict(lift, balance=PRESS)); dt = time.time() - t0; fr = tr['frames']
        qeq = all(f['q'] == g['q'] and f['fist'] == g['fist'] and f['neck'] == g['neck'] for f, g in zip(fr, plain['frames']))
        Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; mid = checks.foot_y(sk, 0.5); load = [checks.load_y(R) - mid for R in Rs]; com = [float(solve.total_com(R, itype, share)[1]) - mid for R in Rs]
        leg = [f['legs']['ankle'] - f['legs']['knee'] / 2 for f in fr]; hinge = [f['lean']['theta'] for f in fr]; thor = [-f['spine']['j_chest'] for f in fr]
        m = step_metrics(sk, fr, solve.track_pose); P = PROTO[lid + '_' + b]; gap = checks.gear_gap(sk, Rs, gt, 'head')[0]; gap0 = L0[lid + '_' + b]['gap']
        pairs = [rng(leg) + rng(hinge) + (max(thor),) + rng(load) + rng(com), tuple(rng(P['leg'])) + tuple(rng(P['hinge'])) + (max(P['thoracic']),) + tuple(rng(P['load'])) + tuple(rng(P['com']))]
        match = all(abs(a - c) <= 0.3 for a, c in zip(*pairs)) and abs(m['turn_max'] - P['turn']) <= 0.3 and abs(m['fist_step'] - P['fist']) <= 0.3 and abs(m['jump'] - P['jump']) <= 0.05
        ups = checks.load_y(fk.fk(sk, solve.track_pose(dict(plain['frames'][0], lean=None, spine=None)), limits='off')); ud = max(abs(checks.load_y(fk.fk(sk, solve.track_pose(dict(f, lean=None, spine=None)), limits='off')) - mid) for f in plain['frames'])
        ll = checks.load_line_check(sk, Rs, [f['u'] for f in fr], strict=0.75, upright_dist=ud); pc = checks.posture_checks(sk, fr, Rs, ankle_step=2.5, ankle_limit=7.0); lc = checks.leg_checks(sk, fr, Rs, press=True)
        lock = max(abs(x) for x in (Rs[max(range(len(fr)), key=lambda i: fr[i]['u'])]['joints']['shoulder_L'][1] - mid - load[max(range(len(fr)), key=lambda i: fr[i]['u'])],))
        ok = match and qeq and abs(gap - gap0) <= 0.01 and ll['ok'] and pc['ok'] and lc['ok']; bad += 0 if ok else 1
        out[lid + '_' + b] = {'leg': rng(leg), 'hinge': rng(hinge), 'thoracic': max(thor), 'load': rng(load), 'com': rng(com), 'turn': m['turn_max'], 'fist': m['fist_step'], 'jump': m['jump'], 'gap': gap, 'load_line': ll, 'posture': pc, 'legs': lc}
        print('%s %-9s %s | leg %+.1f..%+.1f hinge %+.1f..%+.1f thoracic %.1f | bar off %+.1f..%+.1f COM %+.1f..%+.1f | turn %.1f fist %.2f jump %.2f | gap %.2f (L0 %.2f) | match proto %s q equal %s load_line %s (max %.1f of %.1f) posture %s legs %s %s | %.1fs' % (
            'PASS' if ok else 'FAIL', lid, b, *rng(leg), *rng(hinge), max(thor), *rng(load), *rng(com), m['turn_max'], m['fist_step'], m['jump'], gap, gap0, match, qeq, ll['ok'], ll['max_abs_px'], ll['limit_px'], pc['ok'], lc['ok'], [k for k, v in lc['lines'].items() if not v] + [k for k, v in pc['lines'].items() if not v], dt), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 't3.json'), 'w'), default=float); print('T3', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
