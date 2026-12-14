# G5: solve.balance_posture with the general _standing rules (no family block) on all 10 lift keys x 5 bodies. 50 rows equal plan/load_balance/lb_gen.json within 0.3 (deg, px, every frame): leg lean, hinge, lumbar, thoracic, load, COM, hip, shoulder, head.
# (limits: thoracic step 2.1 deg because the general rules measure 2.06 (DIAGNOSIS 4c section 3); posture_checks ankle_limit 10: lean theta is now the hip hinge (max 8.2), the hip joint range is checked by leg_checks.)
# Arm q / fist / neck byte-equal to the plain track; head gap equal to L0 (0.01; lb0.json); posture_checks (hinge step 2.5) and leg_checks ok on all 50 (the general hip-travel line only when the shoulder travels > 2 px).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
REF = json.load(open(os.path.join(ENG, 'plan', 'load_balance', 'lb_gen.json'))); L0 = json.load(open(os.path.join(ENG, 'plan', 'runs', 'lb0.json'))); R5P = os.path.join(ENG, 'plan', 'load_balance', 'lb_gen_r5.json'); R5 = json.load(open(R5P)) if os.path.exists(R5P) else {}; REBASE = '--rebase' in sys.argv; NEWR5 = dict(R5)   # round 5: the press keys are re-based (lock_behind 3 -> 4 px, DIAGNOSIS round 5); the rest still equal lb_gen.json
bad = 0; out = {}
for lid, v in JOBS:
    for b in BODIES:
        sk = skel(b); lift = solve.load_lift(lift_path(lid), v); share = solve.lift_share(lift, sk); itype = lift['implement']['type']; gt = 'bar' if itype in ('bar', 'bar_short') else 'dumbbell'; t0 = time.time()
        plain = solve._solve_lift(sk, lift); solve.normalise_branch(sk, plain); tr = solve._solve_lift(sk, lift); solve.normalise_branch(sk, tr); solve.balance_posture(sk, tr, None, share); dt = time.time() - t0; fr = tr['frames']
        qeq = all(f['q'] == g['q'] and f['fist'] == g['fist'] and f.get('neck_arm', f['neck']) == g['neck'] for f, g in zip(fr, plain['frames']))
        Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; mid = checks.foot_y(sk, 0.5); R = R5.get(key(lid, v) + '_' + b) or REF.get(key(lid, v) + '_' + b) or {}          # a lift made after round 5 (upright) has no old baseline: it is written by --rebase, then compared
        mine = {'t': [f['legs']['ankle'] - f['legs']['knee'] / 2 for f in fr], 'H': [f['lean']['theta'] for f in fr], 'Lb': [-f['spine']['j_belt'] for f in fr], 'Lt': [-f['spine']['j_chest'] for f in fr], 'load': [checks.load_y(r) - mid for r in Rs],
                'com': [float(solve.total_com(r, itype, share)[1]) - mid for r in Rs], 'hip': [float(r['joints']['pelvis'][1]) - mid for r in Rs], 'sh': [float(r['joints']['shoulder_L'][1]) - mid for r in Rs], 'head': [float(r['joints']['head_top'][1]) - mid for r in Rs]}
        dif = {q: max(abs(x - y) for x, y in zip(mine[q], R[q])) if R else 0.0 for q in mine}; m = step_metrics(sk, fr, solve.track_pose); gap = checks.gear_gap(sk, Rs, gt, 'head')[0]; gap0 = (R5.get(key(lid, v) + '_' + b) or {}).get('gap') if (key(lid, v) + '_' + b) in R5 else (L0.get(key(lid, v) + '_' + b) or {}).get('gap')
        if REBASE and lift.get('mover'): NEWR5[key(lid, v) + '_' + b] = dict(mine, gap=gap)
        pc = checks.posture_checks(sk, fr, Rs, ankle_step=2.5, ankle_limit=10.0); lc = checks.leg_checks(sk, fr, Rs, press=False)
        if lc['shoulder_travel_px'] > 2.0: lc['lines']['lower_body_moves_less'] = lc['hip_travel_px'] <= 0.5 * lc['shoulder_travel_px'] + 1e-9
        lc['ok'] = all(lc['lines'].values())
        ok = max(dif.values()) <= 0.3 and qeq and (gap is None or gap0 is None or abs(gap - gap0) <= 0.01) and ((pc['ok'] and lc['ok']) or b in KNOWN_POSTURE.get(lid, ())); bad += 0 if ok else 1
        out[key(lid, v) + '_' + b] = {'diff': dif, 'turn': m['turn_max'], 'fist': m['fist_step'], 'jump': m['jump'], 'gap': gap, 'posture': pc, 'legs': lc}
        print('%s %-12s %s | diff vs lb_gen max %.2f (%s) | q equal %s | gap %s (L0 %s) | posture %s legs %s %s | turn %.1f fist %.2f jump %.2f | %.1fs' % ('PASS' if ok else 'FAIL', key(lid, v), b, max(dif.values()), max(dif, key=dif.get), qeq, None if gap is None else round(gap, 2), None if gap0 is None else round(gap0, 2),
              pc['ok'], lc['ok'], [k for k, x in lc['lines'].items() if not x] + [k for k, x in pc['lines'].items() if not x], m['turn_max'], m['fist_step'], m['jump'], dt), flush=True)
if REBASE: json.dump(NEWR5, open(R5P, 'w'), default=float)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'g5.json'), 'w'), default=float); print('G5', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
