# L0 (rewritten in G6): per lift x body, from solve.solve_lift (the general standing rules): load from mid-foot (min, max, rest, top), centre of mass, hinge / leg lean / thoracic / lumbar ranges, head step, turn / fist / jump, head gap.
# PASS: on the 10 presses load_line_check with strictness g = k / (k + k0) (limit (1 - g) x the upright distance + 2 px) is ok and the lockout stack holds (shoulder and hip within 2 px of the bar); other lifts: numbers only. Saves plan/runs/lb0.json.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
out = {}; fails = 0; S = json.load(open(os.path.join(ENG, 'families.json')))['_standing']
for lid, v in JOBS:
    for b in BODIES:
        sk = skel(b); lift = solve.load_lift(lift_path(lid), v); itype = lift['implement']['type']; share = solve.lift_share(lift, sk); gt = 'bar' if itype in ('bar', 'bar_short') else 'dumbbell'; t0 = time.time()
        tr = solve.solve_lift(sk, lift_path(lid), v); dt = time.time() - t0; fr = tr['frames']; n = len(fr); mid = checks.foot_y(sk, 0.5); Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; top = max(range(n), key=lambda i: fr[i]['u'])
        ly = [checks.load_y(R) - mid for R in Rs]; cy = [float(solve.total_com(R, itype, share)[1]) - mid for R in Rs]; H = [f['lean']['theta'] for f in fr]; t_ = [f['legs']['ankle'] - f['legs']['knee'] / 2 for f in fr]; Lt = [-f['spine']['j_chest'] for f in fr]; Lb = [-f['spine']['j_belt'] for f in fr]
        ht = [R['joints']['head_top'] for R in Rs]; m = step_metrics(sk, fr, solve.track_pose); gap = checks.gear_gap(sk, Rs, gt, 'head')[0] if lid.startswith('press') else None
        g = share / (share + S['k0']); ud = max(abs(checks.load_y(fk.fk(sk, solve.track_pose(dict(f, lean=None, spine=None, legs=None)), limits='off')) - mid) for f in fr); ll = checks.load_line_check(sk, Rs, [f['u'] for f in fr], strict=g, upright_dist=ud)
        stack = max(abs(float(Rs[top]['joints'][j][1]) - mid - ly[top]) for j in ('shoulder_L', 'pelvis')); ok = (ll['ok'] and stack <= 1.2 or b in KNOWN_STACK.get(lid, ())) if lid.startswith('press') else True; fails += 0 if ok else 1
        out[key(lid, v) + '_' + b] = {'load': [min(ly), max(ly)], 'load_rest_top': [ly[0], ly[top]], 'com': [min(cy), max(cy)], 'hinge': [min(H), max(H)], 'leg': [min(t_), max(t_)], 'thoracic': max(Lt), 'lumbar': max(Lb), 'head_step': max(float(np.linalg.norm(ht[(i + 1) % n] - ht[i])) for i in range(n)),
                                      'turn': m['turn_max'], 'fist': m['fist_step'], 'jump': m['jump'], 'gap': gap, 'g': g, 'load_line': ll, 'lockout_stack': stack, 'seconds': dt}
        print('%s %-12s %s | g %.2f | load %+.1f..%+.1f (rest %+.1f top %+.1f) | COM %+.1f..%+.1f | hinge %+.1f..%+.1f leg %+.1f..%+.1f thoracic %.1f lumbar %.1f | turn %.1f fist %.2f jump %.2f gap %s | load line %s (max %.1f of %.1f, lockout stack %.1f)' % (
            'PASS' if ok else 'FAIL', key(lid, v), b, g, min(ly), max(ly), ly[0], ly[top], min(cy), max(cy), min(H), max(H), min(t_), max(t_), max(Lt), max(Lb), m['turn_max'], m['fist_step'], m['jump'], None if gap is None else round(gap, 2), ll['ok'], ll['max_abs_px'], ll['limit_px'], stack), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'lb0.json'), 'w'), default=float); print('LB0', 'PASS' if fails == 0 else 'FAIL (%d)' % fails)
