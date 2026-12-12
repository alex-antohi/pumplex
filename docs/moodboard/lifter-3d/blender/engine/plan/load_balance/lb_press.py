# plan/load_balance/lb_press.py: PROTOTYPE of "the bar stays on a world vertical line over the foot, the body solves around it" on the cached press arm tracks (the arm solve and the route in the chest frame are NOT changed:
# the body posture is found per frame so that the unchanged chest-frame route lands on the line). Body posture = spine lean back L (belly + chest, half each) + whole-body lean theta about the ankles.
#   strict g  : the body takes the share g of the bar's distance from the line (1 = bar exactly on the line, 0 = today)
#   line      : y of the line, px from mid-foot (0 = mid-foot, + = toward the heel)
#   spine     : share of a BACK shift the spine takes (rest: ankles), capped at lmax deg; a FORWARD shift is always the ankles (the body stays straight)
# Run: run.sh lb_press.py [body ...]   (default: the 5 bodies; M04 prints every frame)
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lblib import *
sys.path.insert(0, os.path.join(ENG, 'tests')); import checks
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []; bodies = [] if args == ["NONE"] else (args or BODIES)
K = json.load(open(os.path.join(HERE, 'shares.json')))
VARS = [('A strict, ankles only', dict(g=1.0, line=0.0, spine=0.0, lmax=0.0)), ('B strict, spine first', dict(g=1.0, line=0.0, spine=1.0, lmax=10.0)), ('B2 strict, spine half', dict(g=1.0, line=0.0, spine=0.5, lmax=10.0)),
        ('C close (g 0.65), spine first', dict(g=0.65, line=0.0, spine=1.0, lmax=10.0)), ('D half (g 0.4), spine first', dict(g=0.4, line=0.0, spine=1.0, lmax=10.0)), ('E strict, line 3 px behind mid-foot, spine first', dict(g=1.0, line=3.0, spine=1.0, lmax=10.0))]
def bar_y(R): return float((R['fist']['L'][1] + R['fist']['R'][1]) / 2)
def geo(Ra, Rb): return math.degrees(math.acos(max(-1.0, min(1.0, (np.trace(Ra.T @ Rb) - 1) / 2))))
def posture(sk, f, V, mid):
    R0 = fk.fk(sk, body_pose(f, sk=sk), limits='off'); d = bar_y(R0) - (mid + V['line']); yt = mid + V['line'] + (1 - V['g']) * d; c = yt - bar_y(R0); L = 0.0
    if c > 0 and V['spine'] > 0:
        lev = (bar_y(fk.fk(sk, body_pose(f, 0.0, -0.5, -0.5, sk=sk), limits='off')) - bar_y(R0))          # px back per deg of spine lean
        L = V['spine'] * c / lev; L = V['lmax'] * math.tanh(L / V['lmax'])                                  # soft cap
    th = 0.0
    for _ in range(6):
        y = bar_y(fk.fk(sk, body_pose(f, th, -L / 2, -L / 2, sk=sk), limits='off')); y2 = bar_y(fk.fk(sk, body_pose(f, th + 0.1, -L / 2, -L / 2, sk=sk), limits='off')); th += (yt - y) / ((y2 - y) / 0.1)
    return th, L, d
def metrics(sk, fr, poses, mid, k):
    n = len(fr); Rs = [fk.fk(sk, p, limits='off') for p in poses]; parts = ('upper_arm_L', 'forearm_L', 'hand_L')
    turn = {p_: [geo(Rs[i]['parts'][p_][:3, :3], Rs[(i + 1) % n]['parts'][p_][:3, :3]) for i in range(n)] for p_ in parts}; ps = [sum(turn[p_][i] for p_ in parts) for i in range(n)]
    fist = [float(np.linalg.norm(Rs[(i + 1) % n]['fist']['L'] - Rs[i]['fist']['L'])) for i in range(n)]; head = [float(np.linalg.norm(Rs[(i + 1) % n]['joints']['head_top'] - Rs[i]['joints']['head_top'])) for i in range(n)]
    top = max(range(n), key=lambda i: fr[i]['u']); Rt = Rs[top]
    return {'turn': max(max(v) for v in turn.values()), 'fist': max(fist), 'jump': max(abs(ps[(i + 1) % n] - ps[i]) for i in range(n)) / (max(ps) or 1), 'head_step': max(head),
            'bar': [bar_y(R) - mid for R in Rs], 'com': [float(sys_com(R, k)[1]) - mid for R in Rs], 'hip': [float(R['joints']['pelvis'][1]) - mid for R in Rs], 'sh': [float(R['joints']['shoulder_L'][1]) - mid for R in Rs], 'head': [float(R['joints']['head_top'][1]) - mid for R in Rs],
            'line_top': [bar_y(Rt) - mid, float(Rt['joints']['shoulder_L'][1]) - mid, float(Rt['joints']['pelvis'][1]) - mid], 'gap': checks.gear_gap(sk, Rs, 'bar' if k == K['press_bar']['total'] else 'dumbbell', 'head')[0], 'Rs': Rs}
out = {}
for lid in ('press_bar', 'press_db'):
    k = K[lid]['total']
    for b in bodies:
        sk = skel(b); d_ = dims(sk); mid = d_['mid']; tr = raw_track(lid, None, b); fr = tr['frames']; n = len(fr); zlo, zhi = solve.balance_zone(sk, solve.FAMILY_RULES['_balance'])
        m0 = metrics(sk, fr, [body_pose(f, sk=sk) for f in fr], mid, k)
        print('\n== %s %s  (load share %.2f; comfort zone %+.1f..%+.1f, hard %+.1f..%+.1f from mid-foot)' % (lid, b, k, zlo - mid, zhi - mid, d_['toe'] + 0.15 * d_['foot'] - mid, d_['heel'] - 0.15 * d_['foot'] - mid))
        print('   upright body (no lean): bar %+.1f..%+.1f  COM %+.1f..%+.1f | turn %.1f fist %.2f jump %.2f head gap %.2f' % (min(m0['bar']), max(m0['bar']), min(m0['com']), max(m0['com']), m0['turn'], m0['fist'], m0['jump'], m0['gap']))
        for name, V in VARS:
            P = [posture(sk, f, V, mid) for f in fr]; th = [p[0] for p in P]; L = [p[1] for p in P]; poses = [body_pose(f, t, -l / 2, -l / 2, sk=sk) for f, t, l in zip(fr, th, L)]; m = metrics(sk, fr, poses, mid, k)
            st = max(abs(th[(i + 1) % n] - th[i]) for i in range(n)); sl = max(abs(L[(i + 1) % n] - L[i]) for i in range(n)); acc = max(abs(th[(i + 1) % n] - 2 * th[i] + th[i - 1]) for i in range(n))
            out['%s_%s_%s' % (lid, b, name[:2].strip())] = {'theta': th, 'L': L, **{q: m[q] for q in ('turn', 'fist', 'jump', 'head_step', 'bar', 'com', 'hip', 'sh', 'head', 'line_top', 'gap')}}
            print('   %-46s ankles %+.1f..%+.1f (step %.2f, change of step %.2f) spine back %.1f..%.1f (step %.2f) | bar %+.1f..%+.1f | COM %+.1f..%+.1f | hip %+.1f..%+.1f head %+.1f..%+.1f (step %.2f) | top: bar %+.1f sh %+.1f hip %+.1f | turn %.1f fist %.2f jump %.2f gap %.2f' % (
                name, min(th), max(th), st, acc, min(L), max(L), sl, min(m['bar']), max(m['bar']), min(m['com']), max(m['com']), min(m['hip']), max(m['hip']), min(m['head']), max(m['head']), m['head_step'], *m['line_top'], m['turn'], m['fist'], m['jump'], m['gap']), flush=True)
            if b == 'M04' and lid == 'press_bar' and name[0] in 'AB' and name[1] == ' ':
                print('      frame: u | bar off line, upright | ankles | spine | COM | hip | head top');
                for i, f in enumerate(fr): print('      %2d: %.2f | %+5.1f | %+5.2f | %4.1f | %+4.1f | %+4.1f | %+5.1f' % (i, f['u'], P[i][2], th[i], L[i], m['com'][i], m['hip'][i], m['head'][i]))
json.dump(out, open(os.path.join(HERE, 'lb_press.json'), 'w'), default=float)
