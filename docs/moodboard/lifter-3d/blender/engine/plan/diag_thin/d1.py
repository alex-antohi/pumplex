# diag 1: per frame and per fine sample dump of the current press_bar solve (no engine change; rep._path_on is wrapped to record the passes)
import os, sys, math, json
HERE = os.path.dirname(os.path.abspath(__file__)); ENG = os.path.dirname(os.path.dirname(HERE)); sys.path.insert(0, os.path.join(ENG, 'tests'))
from common import *
import solve, rep, checks
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
bodies = args or ['M00', 'F00']
passes = []
orig = rep._path_on
def wrap(sk, goal_fn, grid, P, kstep):
    out = orig(sk, goal_fn, grid, P, kstep); passes.append((list(grid), out[0], out[1], out[3])); return out
rep._path_on = wrap
B = ('Rs', 'Rfb', 'Rh')
for b in bodies:
    passes.clear(); sk = skel(b); tr = solve.solve_lift(sk, lift_path('press_bar'), None); fr = tr['frames']; n = len(fr)
    poses = [solve.track_pose(f) for f in fr]; Rs = [fk.fk(sk, p, limits='off') for p in poses]; m = step_metrics(sk, fr, solve.track_pose)
    print('=====', b, m, 'passes', len(passes), [round(p[3], 1) for p in passes])
    print('FRAMES: i u | turn ua fa hand | fist step | q flex abd rot elbow twist | wrist | lim')
    for i in range(n):
        j = (i + 1) % n; t = [geo(Rs[i]['parts'][k][:3, :3], Rs[j]['parts'][k][:3, :3]) for k in ('upper_arm_L', 'forearm_L', 'hand_L')]; fs = float(np.linalg.norm(Rs[j]['fist']['L'] - Rs[i]['fist']['L'])); q = fr[i]['q']
        print('%2d u %.3f | %5.1f %5.1f %5.1f | %5.2f | %7.1f %7.1f %7.1f %6.1f %6.1f | %5.1f %5.1f | %.1f' % (i, fr[i]['u'], t[0], t[1], t[2], fs, q['flex'], q['abd'], q['rot'], q['elbow'], q['twist'], fr[i]['wrist'][0], fr[i]['wrist'][1], fr[i]['lim_excess_deg']))
    for pi, (grid, res, goals, cost) in enumerate(passes):
        print('PASS', pi, 'samples', len(grid), 'cost', round(cost, 1)); fus = set(round(f['u'], 6) for f in fr)
        print(' k u F? | phi hang | step turn ua fa hand | fist | branch flex abd rot | elbow twist | wrist | lim allow')
        for k in range(len(grid)):
            r = res[k]; g = goals[k]
            t = [geo(res[k][x], res[k + 1][x]) for x in B] if k + 1 < len(grid) else [0, 0, 0]; fs = float(np.linalg.norm(goals[k + 1]['F'] - g['F'])) if k + 1 < len(grid) else 0
            br = r['branch']
            print('%3d %.4f %s | %6.1f %.2f | %5.1f %5.1f %5.1f | %5.2f | %7.1f %7.1f %7.1f | %6.1f %6.1f | %5.1f %5.1f | %.1f %.0f' % (k, grid[k], 'F' if grid[k] in fus else ' ', math.degrees(r['phi']), r['hang'], t[0], t[1], t[2], fs, br[0], br[1], br[2], r['q'][3], r['q'][4], r['wrist'][0], r['wrist'][1], r['lim'], g.get('allow', 0)))
