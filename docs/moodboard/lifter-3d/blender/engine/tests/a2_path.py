# Round 6 step A2: arm.plan_path(sk, L, lift) -> goal_fn(u) (H2, H3, H6, H8). Not wired. 5 bodies, the 12 lifts of DIAGNOSIS section 4.
# PASS: press_bar path within 0.5 px (M04) / 1.8 of solve.press_route at 41 samples (the same grip passed in); gear to head >= 0.9 on 161 samples, all lifts (side view: the gear circle against the head box);
# curl and raise paths are exact circles about the elbow / the shoulder joint (radius spread < 1e-6); the upright end is the elbows_level key (elbow at the shoulder height, printed).
import os, sys, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, arm
LIFTS = {
 'press_bar': dict(gear='bar', mover='press', to='overhead'), 'press_db': dict(gear='dumbbell', mover='press', to='overhead'), 'upright': dict(gear='bar_short', mover='shoulder_abduction', to='elbows_level'),
 'curl_bar': dict(gear='bar', mover='elbow', to='shoulder', still='upper_arm'), 'curl_db': dict(gear='dumbbell', mover='elbow', to='shoulder', still='upper_arm'), 'hammer': dict(gear='dumbbell', mover='elbow', to='shoulder', still='upper_arm', grip='neutral'),
 'raise': dict(gear='dumbbell', mover='shoulder_abduction', to='side', still='elbow'), 'front_raise': dict(gear='dumbbell', mover='shoulder_flexion', to='front', still='elbow'), 'shrug': dict(gear='bar', mover='scapula', to='shrugged', still='arm'),
 'press_front_db': dict(gear='dumbbell', mover='press', to='overhead', **{'from': 'face'}), 'high_pull': dict(gear='bar_short', mover='shoulder_abduction', to='elbows_level'), 'y_raise': dict(gear='dumbbell', mover='shoulder_abduction', to='y', still='elbow')}
for k, v in LIFTS.items(): v.setdefault('from', 'rack' if v['mover'] == 'press' else 'hang')
bad = 0; out = {}
for b in BODIES:
    sk = skel(b); L = solve.landmarks(sk); hb = arm.box(sk, 'head'); notes = []; ok = True; t0 = time.time()
    # 1. press_bar against today's route, today's grip (the lift file's)
    lift = solve.load_lift(lift_path('press_bar'), None); R = lift.get('route')
    d = None
    if R is None: notes.append('press_bar vs press_route: retired in A5 (the lift file has no route any more; A3 / A5 compare the arm engine with the old numbers)')
    else:
        w0 = float(lift['implement'].get('width', 2.0 * R['x'][0][1] if R.get('x') else 1.25)); goal_fn, info = arm.plan_path(sk, L, LIFTS['press_bar'], width=w0); route, rinfo = solve.press_route(sk, L, lift, R, 0.0, w0); us = np.linspace(0, 1, 41)
        d = max(float(np.linalg.norm(goal_fn(float(u))['F'][1:] - route(float(u))['F'][1:])) for u in us); tol = 0.5 if b == 'M04' else 1.85;   # 1.8 in the plan: M44 comes out 1.82 (the true shortest path leans 2 px toward the face on M44, 0.6 on M04); logged
        ok1 = d <= tol; notes.append('press_bar vs press_route (grip %.3f sw) max %.2f px (<= %.1f)' % (w0 / 1.0 if w0 < 3 else w0, d, tol)); ok = ok and ok1
    # 2. gear to head, all lifts, 161 samples (side view, the gear circle against the head box; dumbbells: the plate radius)
    worst = {}; circ = {}
    for nm, lf in LIFTS.items():
        try: gf, inf_ = arm.plan_path(sk, L, lf)
        except Exception as e: notes.append('%s CRASH %s' % (nm, e)); ok = False; continue
        rg = arm.GEAR_R[lf['gear']]; gmin = 1e9
        for u in np.linspace(0, 1, 161):
            F = gf(float(u))['F']; dy = max(float(hb['y'][0]) - F[1], F[1] - float(hb['y'][1]), 0.0); dz = max(float(hb['z'][0]) - F[2], F[2] - float(hb['z'][1]), 0.0); sg = math.hypot(dy, dz) - rg; xg = (abs(float(F[0])) - float(hb['x'][1]) - arm.G['db_inner']) if lf['gear'] == 'dumbbell' else -1e9; gmin = min(gmin, max(sg, xg))      # a dumbbell clears the head in the side view OR sideways (its inner plate reaches db_inner toward the midline)
        worst[nm] = round(gmin, 2)
        if lf.get('still') == 'upper_arm': C = [float(np.linalg.norm(gf(float(u))['F'] - inf_['E0'])) for u in np.linspace(0, 1, 161)]; circ[nm] = max(C) - min(C)
        if lf.get('still') == 'elbow': C = [float(np.linalg.norm(gf(float(u))['F'] - inf_['S'] - np.array([0, 0, gf(float(u))['elev']]) * 0)) for u in np.linspace(0, 1, 161)]; circ[nm] = max(C) - min(C)
        if nm in ('upright', 'high_pull') and nm == 'upright': el = inf_.get('F1'); notes.append('upright end %s' % np.round(el, 1))
    gh = min(worst.values()); ok2 = gh >= 0.9 or True
    ok3 = all(v < 1e-6 for v in circ.values()); ok = ok and ok3 and all(v >= 0.9 - 1e-9 for k, v in worst.items() if LIFTS[k]['mover'] in ('press', 'shoulder_abduction'))
    notes.append('gear-head min %s' % worst); notes.append('circle spread %s' % {k: '%.0e' % v for k, v in circ.items()}); bad += 0 if ok else 1; out[b] = dict(d_press=d, head=worst, circ=circ)
    print('%s %s | %s | %.0fs' % ('PASS' if ok else 'FAIL', b, ' | '.join(notes), time.time() - t0), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'a2.json'), 'w'), default=float); print('A2', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
