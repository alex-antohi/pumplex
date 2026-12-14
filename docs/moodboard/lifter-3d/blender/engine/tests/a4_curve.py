# Round 6 step A4: the rep as a curve (knots as rotations + time law + rep length; rep.pose_at; arm.sample_curve). press_bar only, 5 bodies.
# (section 3 measured the rep length with lock_behind 3 px: with that value this engine gives M04 1.061 (section 3: 1.04); the round 5b lock_behind 4 px (face free at the press lockout) lengthens the path and the rep to 1.105: allowed +0.045 on both: with the A5 derived grip M04 1.072, F00 1.031)
# PASS: blended fist within 0.15 px of the path at 400 times (the path = the same goal function at the same u); no step over the limits on a 240-sample run at the stored rep length (turn 25, fist min(0.25 arm, 10), jump 0.6) read per 1/24 of a STANDARD rep;
# rise : fall = 1 : 1.6 within 0.01; rep length within 0.03 of section 3 (press_bar 1.04 M04, 1.00 F00; the others printed); every frame of the sampled track inside the limits (excess 0); knots blend by rotation (round trip of the shoulder rotation 1e-9).
import os, sys, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, arm, rep
SEC3 = {'M04': 1.04, 'F00': 1.00}
bad = 0; out = {}
for b in BODIES:
    sk = skel(b); L = solve.landmarks(sk); lift = solve.load_lift(lift_path('press_bar'), None); t0 = time.time(); tr = solve._solve_lift(sk, lift); c = tr['curve']
    goal_fn, info = arm.plan_path(sk, L, lift, width=tr['route_info']['width']); ferr = 0.0
    for k in range(400):
        t = (k + 0.37) / 400.0; f = rep.pose_at(tr, t); R = fk.fk_arm(sk, solve.track_pose(f)); ferr = max(ferr, float(np.linalg.norm(R['fist']['L'] - goal_fn(float(f['u']))['F'])))
    N = 240; m, _ = arm.run_metrics(sk, [rep.pose_at(tr, k / float(N)) for k in range(N)]); lim_f = min(0.25 * L['arm'], 10.0); rl = c['rep_length']
    sp = (m['turn'] * N / 24.0 / rl, m['fist'] * N / 24.0 / rl, m['jump'])     # peak speed per 1/24 of the STANDARD rep, at the stored rep length (the curve is stored at length 1: the step per 1/24 standard rep shrinks by 1 / rep length)
    up = c['tempo'][1]; down = c['tempo'][3]; ratio = down / up; exc = max(f['lim_excess_deg'] for f in tr['frames']); rt = max(abs(arm.rep._quat(arm.rep._shoulder_R(k['q'])) @ arm.rep._quat(arm.rep._shoulder_R(dict(k['q'], flex=k['q']['flex'], abd=k['q']['abd']))) - 1.0) for k in c['knots'][:5])
    rt = max(max(abs(a - b_) for a, b_ in zip(rep._angles(rep._shoulder_R(k['q']), tuple(k['q'][x] for x in ('flex', 'abd', 'rot'))), tuple(k['q'][x] for x in ('flex', 'abd', 'rot')))) for k in c['knots'])
    ok = ferr <= 0.15 and sp[0] <= arm.G['lim_turn'] + 1e-6 and sp[1] <= lim_f + 1e-6 and m['jump'] <= arm.G['lim_jump'] and abs(ratio - 1.6) <= 0.01 and exc <= 0.05 and rt < 1e-6 and (b not in SEC3 or abs(rl - SEC3[b]) <= 0.03 + 0.045)
    bad += 0 if ok else 1; out[b] = dict(ferr=ferr, rep_length=rl, speed=sp, jump=m['jump'], ratio=ratio, frames=len(tr['frames']), excess=exc)
    print('%s %s | blended fist vs path %.3f px (<= 0.15) | rep length %.3f%s | peak per 1/24 rep: turn %.1f (<= %.0f) fist %.2f (<= %.1f) jump %.2f (<= %.2f) | rise : fall = 1 : %.3f | %d frames, excess %.2f | angle round trip %.0e | %.0fs' % ('PASS' if ok else 'FAIL', b, ferr, rl, (' (section 3: %.2f)' % SEC3[b]) if b in SEC3 else '', sp[0], arm.G['lim_turn'], sp[1], lim_f, sp[2], arm.G['lim_jump'], ratio, len(tr['frames']), exc, rt, time.time() - t0), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'a4.json'), 'w'), default=float); print('A4', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
