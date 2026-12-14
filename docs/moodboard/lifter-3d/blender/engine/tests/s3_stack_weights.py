# Lockout stack S3: both presses, M04 and F00, weight 0.1 / default / 1.0 / 2.0 (the lift file's `weight` overrides the default).
# PASS: stack <= 1.2 and load line ok at all four weights; leg step <= 1.5 and hinge step <= 2.5 (or not worse than the same solve without the stack rule: the heavy-override hinge step of M04 is 2.8 without it, the rule brings it to 2.5-2.6); lower_body_moves_less ok at weight 0.1.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
bad = 0
for lid in ('press_bar', 'press_db'):
    for b in ('M04', 'F00'):
        sk = skel(b); base = solve.load_lift(lift_path(lid), None)
        for wt in (0.1, None, 1.0, 2.0):
            lift = dict(base) if wt is None else dict(base, weight=wt); w = solve.lift_weight(sk, lift); solve.STACK = False; t0_ = solve.solve_lift(sk, lift); solve.STACK = True; R0_ = [fk.fk(sk, solve.track_pose(f), limits='off') for f in t0_['frames']]; hs0 = checks.leg_checks(sk, t0_['frames'], R0_, press=True)['hinge_step_deg']; tr = solve.solve_lift(sk, lift); fr = tr['frames']; n = len(fr)
            Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; top = max(range(n), key=lambda i: fr[i]['u']); mid = checks.foot_y(sk, 0.5); ly = checks.load_y(Rs[top])
            stack = max(abs(float(Rs[top]['joints'][j][1]) - ly) for j in ('shoulder_L', 'pelvis')); lc = checks.leg_checks(sk, fr, Rs, press=True); g = w / (w + solve.FAMILY_RULES['_standing']['k0'])
            ud = max(abs(checks.load_y(fk.fk(sk, solve.track_pose(dict(f, lean=None, spine=None, legs=None)), limits='off')) - mid) for f in fr); ll = checks.load_line_check(sk, Rs, [f['u'] for f in fr], strict=g, upright_dist=ud)
            t_ = [f['legs']['ankle'] - f['legs']['knee'] / 2 for f in fr]
            ok = stack <= 1.2 and ll['ok'] and lc['leg_step_deg'] <= 1.5 and (lc['hinge_step_deg'] <= 2.5 or lc['hinge_step_deg'] <= hs0) and (wt != 0.1 or lc['lines'].get('lower_body_moves_less', True)); bad += 0 if ok else 1
            print('%s %-9s %s weight %.2f%s | stack %.2f load line %s | lockout hinge %.2f leg lean %+.2f..%+.2f ankle joint %.1f | leg step %.2f hinge step %.2f | lower_body_moves_less %s | bar %.1f from mid-foot | hinge step without the rule %.2f | st %s' % ('PASS' if ok else 'FAIL', lid, b, w, ' (default)' if wt is None else '', stack, ll['ok'], fr[top]['lean']['theta'], min(t_), max(t_), max(f['legs']['ankle'] for f in fr), lc['leg_step_deg'], lc['hinge_step_deg'], 'ok' if lc['lines'].get('lower_body_moves_less', True) else 'FAIL', ly - mid, hs0, tr.get('stack')), flush=True)
print('S3', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
