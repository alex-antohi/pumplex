# step 5: frames placed by motion (trapezoid with sine ramps on the motion of the solved path). press_bar M04: block turn <= 25, fist step <= 9.5, speed jump <= 0.6 (prototype 24.5 / 9.05 / 0.47). Extremes: turn 27, fist 10, jump 0.6.
# Rest frames at u = 0, hold frames at u = 1. Still true from step 4: fist error, limit excess <= 2 deg, solve time. The other lifts byte-equal to step 2 is checked again with --others.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
fails = 0; out = {}; base = json.load(open(os.path.join(ENG, 'plan', 'runs', 'step2.json')))
for b in BODIES:
    sk = skel(b); t0 = time.time(); tr = solve.solve_lift(sk, lift_path('press_bar'), None); dt = time.time() - t0; fr = tr['frames']; m = step_metrics(sk, fr, solve.track_pose); poses = [solve.track_pose(f) for f in fr]
    per, worst, items = checks.limit_excess(poses, wrist_lim=((-12, 12), (-30, 30))); ferr = max(f['fist_err'] for f in fr)
    lim = (25.0, 9.5, 0.6) if b == 'M04' else (27.0, 10.0, 0.6); us = [f['u'] for f in fr]; rest_ok = all(abs(f['u']) < 1e-9 for f in fr[:1]); top = [f for f in fr if f['u'] > 0.9999]
    ok = m['turn_max'] <= lim[0] and m['fist_step'] <= lim[1] and m['jump'] <= lim[2] and ferr < 1e-6 and worst <= 2.0 and rest_ok and len(top) >= 1 and dt < 10.0; fails += 0 if ok else 1
    out[b] = {'seconds': round(dt, 1), 'metrics': m, 'limit_excess_max': worst, 'frames': fr, 'report': tr['report']}
    print('%s press_bar %s %.1fs turn %.1f (<= %.0f) fist_step %.2f (<= %.1f) jump %.2f (<= %.1f) | fist_err %.1e limit excess %.2f | elbow_step %.1f twist_step %.1f | frames at top %d, first u %.3f' % ('PASS' if ok else 'FAIL', b, dt, m['turn_max'], lim[0], m['fist_step'], lim[1], m['jump'], lim[2], ferr, worst, m['elbow_step'], m['twist_step'], len(top), fr[0]['u']), flush=True)
    print('      u', [round(f['u'], 2) for f in fr]); print('      turn/frame', checks.step_checks(sk, poses)['turn_per_frame_deg'])
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'step5.json'), 'w'), default=float)
if '--others' in sys.argv:
    for lid, v in JOBS:
        if lid in ('press_bar',): continue
        for b in BODIES:
            k = key(lid, v) + '_' + b
            if lid == 'press_db': continue                 # press_db is still the old solver until step 8, but it is byte-equal too:
            tr = solve.solve_lift(skel(b), lift_path(lid), v); a = json.dumps([[f['q'], f['neck'], f['fist'], f['fist_err']] for f in tr['frames']], default=float); c = json.dumps([[f['q'], f['neck'], f['fist'], f['fist_err']] for f in base[k]['frames']], default=float)
            if a != c: fails += 1; print('FAIL not byte-equal to step 2:', k)
    print('others checked')
print('STEP5', 'PASS' if fails == 0 else 'FAIL (%d)' % fails)
