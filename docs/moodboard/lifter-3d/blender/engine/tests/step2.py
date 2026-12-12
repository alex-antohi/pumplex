# step 2: plain shoulder twist limit. press_bar M04: no frame with the twist exactly on the old moving limit, forearm twist step <= 25 deg. The clean lifts (curl_bar, curl_db, hammer, raise, front_raise, shrug): every angle within 1 deg of step 0 (plan/runs/step0.json), 5 bodies.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve
base = json.load(open(os.path.join(ENG, 'plan', 'runs', 'step0.json'))); out = {}; fails = 0
def old_lim(E): return 90.0 - 55.0 * min(1.0, max(0.0, E) / 150.0)
for lid, v in JOBS:
    for b in BODIES:
        k = key(lid, v) + '_' + b; sk = skel(b); t0 = time.time(); tr = solve.solve_lift(sk, lift_path(lid), v); dt = time.time() - t0; m = step_metrics(sk, tr['frames'], solve.track_pose)
        pinned = [i for i, f in enumerate(tr['frames']) if abs(abs(f['q']['rot']) - old_lim(fk.arm_elevation(f['q']['flex'], f['q']['abd']))) < 0.05 and old_lim(fk.arm_elevation(f['q']['flex'], f['q']['abd'])) < 89.9]
        pinned0 = [i for i, f in enumerate(base[k]['frames']) if abs(abs(f['q']['rot']) - old_lim(fk.arm_elevation(f['q']['flex'], f['q']['abd']))) < 0.05 and old_lim(fk.arm_elevation(f['q']['flex'], f['q']['abd'])) < 89.9]
        d = max(abs(f['q'][a] - g['q'][a]) for f, g in zip(tr['frames'], base[k]['frames']) for a in IDX)
        rotmin = min(f['q']['rot'] for f in tr['frames']); rotmax = max(f['q']['rot'] for f in tr['frames'])
        out[k] = {'seconds': round(dt, 1), 'metrics': m, 'pinned_frames': pinned, 'pinned_frames_step0': pinned0, 'max_angle_diff_vs_step0': round(d, 2), 'rot_range': [round(rotmin, 1), round(rotmax, 1)], 'frames': tr['frames']}
        clean = lid in ('curl_bar', 'curl_db', 'hammer', 'raise', 'front_raise', 'shrug')
        if clean: ok = d <= 1.0
        elif lid == 'press_bar': ok = (not pinned) and (m['twist_step'] <= 25.0 if b == 'M04' else True)
        else: ok = True
        fails += 0 if ok else 1
        print('%s %-22s %4.1fs pinned %s (step0 %s) twist_step %.1f rot %s maxdiff_vs_step0 %.2f | %s' % ('PASS' if ok else 'FAIL', k, dt, pinned, pinned0, m['twist_step'], out[k]['rot_range'], d, m), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'step2.json'), 'w'), default=float)
print('STEP2', 'PASS' if fails == 0 else 'FAIL (%d)' % fails)
