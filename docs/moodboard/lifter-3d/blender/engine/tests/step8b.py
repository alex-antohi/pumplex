# step 8b: the shoulder Euler branch is normalised along each track. For all 10 jobs x 5 bodies: the pose is unchanged (fist error of the stored numbers, tracks of 8b vs without: fist difference < 0.01 px, and the world rotations equal), the biggest change of any stored angle between neighbouring frames (cyclic) <= 30 deg (before / after), limit excess not worse.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
def jump(fr):
    n = len(fr); return max(abs((fr[(i + 1) % n]['q'][k] - fr[i]['q'][k] + 180.0) % 360.0 - 180.0) if k in ('flex', 'abd', 'rot') else abs(fr[(i + 1) % n]['q'][k] - fr[i]['q'][k]) for i in range(n) for k in IDX[:3])
out = {}; fails = 0
for lid, v in JOBS:
    for b in BODIES:
        sk = skel(b); solve.NORMALISE = False; t0 = time.time(); a = solve.solve_lift(sk, lift_path(lid), v); solve.NORMALISE = True; t1 = time.time(); c = solve.solve_lift(sk, lift_path(lid), v); dt = time.time() - t1
        Pa = [solve.track_pose(f) for f in a['frames']]; Pc = [solve.track_pose(f) for f in c['frames']]
        fa = [fk.fk(sk, p, limits='off') for p in Pa]; fc = [fk.fk(sk, p, limits='off') for p in Pc]
        dfist = max(float(np.linalg.norm(x['fist']['L'] - y['fist']['L'])) for x, y in zip(fa, fc)); drot = max(geo(x['parts'][k][:3, :3], y['parts'][k][:3, :3]) for x, y in zip(fa, fc) for k in ('upper_arm_L', 'forearm_L', 'hand_L'))
        ea = checks.limit_excess(Pa, wrist_lim=((-12, 12), (-30, 30)))[1]; ec = checks.limit_excess(Pc, wrist_lim=((-12, 12), (-30, 30)))[1]; ja, jc = jump(a['frames']), jump(c['frames'])
        ok = dfist < 0.01 and drot < 1e-3 and jc <= 30.0 and ec <= ea + 0.05 and drot < 1e-3; fails += 0 if ok else 1; out[key(lid, v) + '_' + b] = {'fist_diff': dfist, 'rot_diff': drot, 'jump_before': ja, 'jump_after': jc, 'excess_before': ea, 'excess_after': ec}
        print('%s %-16s %s fist diff %.1e rot diff %.1e | biggest stored angle step %.1f -> %.1f (<= 30) | excess %.1f -> %.1f | %.1fs' % ('PASS' if ok else 'FAIL', key(lid, v), b, dfist, drot, ja, jc, ea, ec, dt), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'step8b.json'), 'w'), default=float); print('STEP8B', 'PASS' if fails == 0 else 'FAIL (%d)' % fails)
