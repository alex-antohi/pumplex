# plan/load_balance/lb_rule.py: PROTOTYPE of the general rule on the lifts that are not presses: "the centre of mass (body + load) holds its place over the foot; the body leans against the moving load".
# reference = the centre of mass at the rest frame of the lift (u = 0, the lifter's loaded stance), pulled into the comfort zone if it is outside. hold g = the share of the centre-of-mass travel the body takes back
# (0 = today: only the zone; 1 = the centre of mass does not move at all). The lean is the whole body about the ankles (spine share s: that share of a BACK lean comes from the spine instead). Realistic load shares (shares.json). 2 smoothing passes.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lblib import *
K = json.load(open(os.path.join(HERE, 'shares.json'))); B = solve.FAMILY_RULES['_balance']
def smooth_c(x, passes):
    x = np.array(x, float)
    for _ in range(passes): x = 0.25 * np.roll(x, 1) + 0.5 * x + 0.25 * np.roll(x, -1)
    return list(x)
def cy(sk, f, th, L, k): return float(sys_com(fk.fk(sk, body_pose(f, th, -L / 2, -L / 2, sk=sk), limits='off'), k)[1])
out = {}
print('lift body g spine | ankles deg | spine back deg | step | COM - midfoot (upright -> with the rule) | load - midfoot | zone')
for lid, v in JOBS[2:]:
    k = K[key(lid, v)]['total']
    for b in BODIES:
        sk = skel(b); d_ = dims(sk); mid = d_['mid']; fr = raw_track(lid, v, b)['frames']; n = len(fr); lo, hi = solve.balance_zone(sk, B); c0 = [cy(sk, f, 0, 0, k) for f in fr]; ref = min(hi, max(lo, c0[0]))
        for g, s in ((0.0, 0.0), (0.5, 0.0), (1.0, 0.0), (0.5, 0.5)):
            if b != 'M04' and (g, s) not in ((0.5, 0.0), (1.0, 0.0)): continue
            th = []; Ls = []
            for f, c in zip(fr, c0):
                tgt = ref + (1 - g) * (c - ref); tgt = min(hi, max(lo, tgt)); need = tgt - c; L = 0.0          # need > 0: the body goes back
                if need > 0 and s > 0:
                    lev = cy(sk, f, 0, 1.0, k) - c; L = min(10.0, s * need / lev)
                t = 0.0
                for _ in range(4):
                    y = cy(sk, f, t, L, k); t += (tgt - y) / ((cy(sk, f, t + 0.1, L, k) - y) / 0.1)
                th.append(t); Ls.append(L)
            th = smooth_c(th, 2); Ls = smooth_c(Ls, 2); Rs = [fk.fk(sk, body_pose(f, t, -l / 2, -l / 2, sk=sk), limits='off') for f, t, l in zip(fr, th, Ls)]
            c1 = [float(sys_com(R, k)[1]) - mid for R in Rs]; ld = [float((R['fist']['L'][1] + R['fist']['R'][1]) / 2) - mid for R in Rs]; st = max(abs(th[(i + 1) % n] - th[i]) for i in range(n)); hd = [float(R['joints']['head_top'][1]) - mid for R in Rs]
            out['%s_%s_g%.1f_s%.1f' % (key(lid, v), b, g, s)] = {'theta': th, 'spine': Ls, 'com': c1, 'load': ld, 'head': hd}
            print('%-12s %s g %.1f s %.1f | %+.1f..%+.1f | %.1f..%.1f | %.2f | %+.1f..%+.1f -> %+.1f..%+.1f | %+.1f..%+.1f | head %+.1f..%+.1f | zone %+.1f..%+.1f k %.2f' % (key(lid, v), b, g, s, min(th), max(th), min(Ls), max(Ls), st, min(c0) - mid, max(c0) - mid, min(c1), max(c1), min(ld), max(ld), min(hd), max(hd), lo - mid, hi - mid, k), flush=True)
json.dump(out, open(os.path.join(HERE, 'lb_rule.json'), 'w'), default=float)
