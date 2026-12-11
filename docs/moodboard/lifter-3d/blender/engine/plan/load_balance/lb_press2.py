# plan/load_balance/lb_press2.py: press, second look (M04 bar + the 4 extremes in short): (1) where the route sits in the chest frame; (2) smoothing the posture over the frames (cyclic 1-2-1 passes) and what the bar then does;
# (3) "banana": the spine takes the whole back shift (cap 16); (4) a posture found from TWO conditions: bar on the line AND the hips where they stand at rest (spine does the rest).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lblib import *
import importlib; sys.argv = sys.argv[:sys.argv.index('--') + 1] + ['NONE'] if '--' in sys.argv else sys.argv + ['--', 'NONE']
import lb_press as P
K = P.K
def smooth_c(x, passes):
    x = np.array(x, float)
    for _ in range(passes): x = 0.25 * np.roll(x, 1) + 0.5 * x + 0.25 * np.roll(x, -1)
    return list(x)
sk = skel('M04'); L_ = solve.landmarks(sk); d_ = dims(sk); tr = raw_track('press_bar', None, 'M04'); ri = tr['route_info']
print('M04 chest frame: chest front y %.1f, face front y %.1f, shoulder y %.1f, mid-foot y %.1f | route P0 %s P1 %s P2 %s | arm %.1f sw %.1f head %.1f' % (L_['chest_front'], L_['face_front'], d_['sh_y'], d_['mid'], np.round(ri['P0'], 1), np.round(ri['P1'], 1), np.round(ri['P2'], 1), L_['arm'], L_['sw'], L_['head']))
hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); print('head box y %s z %s; neck joint %s' % (hb['y'], hb['z'], np.round(sk['J']['neck'], 1)))
for lid in ('press_bar', 'press_db'):
    k = K[lid]['total']
    for b in BODIES:
        sk = skel(b); mid = dims(sk)['mid']; fr = raw_track(lid, None, b)['frames']; n = len(fr)
        for name, V in (('B strict, spine first (cap 10)', dict(g=1.0, line=0.0, spine=1.0, lmax=10.0)), ('F strict, spine only at the bottom (cap 16)', dict(g=1.0, line=0.0, spine=1.0, lmax=16.0)), ('C close g 0.65', dict(g=0.65, line=0.0, spine=1.0, lmax=10.0))):
            Pp = [P.posture(sk, f, V, mid) for f in fr]
            for passes in (0, 1, 2, 4):
                th = smooth_c([p[0] for p in Pp], passes); L = smooth_c([p[1] for p in Pp], passes); m = P.metrics(sk, fr, [body_pose(f, t, -l / 2, -l / 2, sk=sk) for f, t, l in zip(fr, th, L)], mid, k)
                st = max(abs(th[(i + 1) % n] - th[i]) for i in range(n)); sl = max(abs(L[(i + 1) % n] - L[i]) for i in range(n)); acc = max(abs(th[(i + 1) % n] - 2 * th[i] + th[i - 1]) + abs(L[(i + 1) % n] - 2 * L[i] + L[i - 1]) for i in range(n))
                hs = [m['head'][(i + 1) % n] - m['head'][i] for i in range(n)]; hacc = max(abs(hs[i] - hs[i - 1]) for i in range(n))
                print('%s %s %-44s smooth %d | ankles %+.1f..%+.1f step %.2f | spine %.1f..%.1f step %.2f | posture change of step %.2f | bar %+.1f..%+.1f | COM %+.1f..%+.1f | hip %+.1f..%+.1f | head step %.1f, change %.1f | turn %.1f fist %.2f jump %.2f' % (
                    lid, b, name, passes, min(th), max(th), st, min(L), max(L), sl, acc, min(m['bar']), max(m['bar']), min(m['com']), max(m['com']), min(m['hip']), max(m['hip']), m['head_step'], hacc, m['turn'], m['fist'], m['jump']), flush=True)
