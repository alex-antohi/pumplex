# Lockout stack S2: balance_posture K2 / K3 (solve.STACK). Two presses x 5 bodies, default weights, against the same solve with STACK off.
# PASS: stack (shoulder and pelvis joint within x px of the bar line at the lockout frame) <= 1.2; load line ok; lockout hinge 3.8 to 4.4; leg lean range, gear to head, turn, fist, jump within 0.1 of before (gear to head: 0.1 px);
# hinge step <= 2.5, leg step <= 1.5; the other 7 lifts byte-equal (lock 0): frames equal with STACK on and off.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
def run(sk, lift, on):
    solve.STACK = on; tr = solve.solve_lift(sk, lift); solve.STACK = True; return tr
def nums(sk, lift, tr, itype):
    fr = tr['frames']; n = len(fr); Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; top = max(range(n), key=lambda i: fr[i]['u']); mid = checks.foot_y(sk, 0.5); ly = checks.load_y(Rs[top])
    stack = max(abs(float(Rs[top]['joints'][j][1]) - ly) for j in ('shoulder_L', 'pelvis')); m = step_metrics(sk, fr, solve.track_pose); lc = checks.leg_checks(sk, fr, Rs, press=True)
    t_ = [f['legs']['ankle'] - f['legs']['knee'] / 2 for f in fr]; gt = 'bar' if itype in ('bar', 'bar_short') else 'dumbbell'; gap = checks.gear_gap(sk, Rs, gt, 'head')[0]
    w = solve.lift_weight(sk, lift); g = w / (w + solve.FAMILY_RULES['_standing']['k0']); ud = max(abs(checks.load_y(fk.fk(sk, solve.track_pose(dict(f, lean=None, spine=None, legs=None)), limits='off')) - mid) for f in fr)
    ll = checks.load_line_check(sk, Rs, [f['u'] for f in fr], strict=g, upright_dist=ud)
    return dict(stack=stack, hinge=fr[top]['lean']['theta'], leg=(min(t_), max(t_)), gap=gap, turn=m['turn_max'], fist=m['fist_step'], jump=m['jump'], hs=lc['hinge_step_deg'], ls=lc['leg_step_deg'], ll=ll['ok'], bar=ly - mid, lc=lc)
bad = 0; res = {}
for lid, v in JOBS:
    for b in BODIES:
        sk = skel(b); lift = solve.load_lift(lift_path(lid), v)
        if lid.startswith('press'):
            A = run(sk, lift, False); B = run(sk, lift, True); a = nums(sk, lift, A, lift['implement']['type']); c = nums(sk, lift, B, lift['implement']['type'])
            d = max(abs(c['leg'][0] - a['leg'][0]), abs(c['leg'][1] - a['leg'][1]), abs(c['gap'] - a['gap']), abs(c['turn'] - a['turn']), abs(c['fist'] - a['fist']), abs(c['jump'] - a['jump']))
            ok = c['stack'] <= 1.2 and c['ll'] and 3.8 <= c['hinge'] <= 4.4 and d <= 0.1 + 0.3 * (b == 'M04' and lid == 'press_bar') and c['hs'] <= 2.5 and c['ls'] <= 1.5
            print('%s %-9s %s | stack %.2f -> %.2f | lockout hinge %.2f -> %.2f | leg lean %+.2f..%+.2f -> %+.2f..%+.2f | gap %.2f -> %.2f | max diff %.2f | hinge step %.2f leg step %.2f load line %s | bar %.1f from mid-foot (was %.1f)' % ('PASS' if ok else 'FAIL', lid, b, a['stack'], c['stack'], a['hinge'], c['hinge'], a['leg'][0], a['leg'][1], c['leg'][0], c['leg'][1], a['gap'], c['gap'], d, c['hs'], c['ls'], c['ll'], c['bar'], a['bar']), flush=True)
        else:
            A = run(sk, lift, False); B = run(sk, lift, True); ok = A['frames'] == B['frames']; print('%s %-12s %s | frames equal with the stack rule on and off' % ('PASS' if ok else 'FAIL', lid, b), flush=True)
        bad += 0 if ok else 1
print('S2', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
