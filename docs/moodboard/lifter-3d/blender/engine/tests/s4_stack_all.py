# Lockout stack S4: all 50 bodies, both presses, default weight (numbers only).
# PASS: stack <= 1.2 on 100 of 100 (the bodies are listed otherwise) and the hip joint and the pelvis joint within 0.2 px in y at lockout on all 50; load line ok; hinge and leg steps inside their limits (2.5 / 1.5). Prints where the bar ends from mid-foot.
import os, sys, glob; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
bodies = sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(ENG, 'skeletons', '*.json'))); bad = 0; worst = 0.0; hp = 0.0; bars = []
for b in bodies:
    sk = skel(b)
    for lid in ('press_bar', 'press_db'):
        lift = solve.load_lift(lift_path(lid), None); tr = solve.solve_lift(sk, lift); fr = tr['frames']; n = len(fr); Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; top = max(range(n), key=lambda i: fr[i]['u']); mid = checks.foot_y(sk, 0.5); ly = checks.load_y(Rs[top]); J = Rs[top]['joints']
        stack = max(abs(float(J[j][1]) - ly) for j in ('shoulder_L', 'pelvis')); dj = abs(float(J['hip_L'][1]) - float(J['pelvis'][1])); lc = checks.leg_checks(sk, fr, Rs, press=True)
        w = solve.lift_weight(sk, lift); g = w / (w + solve.FAMILY_RULES['_standing']['k0']); ud = max(abs(checks.load_y(fk.fk(sk, solve.track_pose(dict(f, lean=None, spine=None, legs=None)), limits='off')) - mid) for f in fr); ll = checks.load_line_check(sk, Rs, [f['u'] for f in fr], strict=g, upright_dist=ud)
        ok = stack <= 1.2 and dj <= 0.2 and ll['ok'] and lc['hinge_step_deg'] <= 2.5 and lc['leg_step_deg'] <= 1.5; bad += 0 if ok else 1; worst = max(worst, stack); hp = max(hp, dj); bars.append(ly - mid)
        print('%s %-9s %s | stack %.2f | hip vs pelvis joint %.2f | load line %s | hinge %.2f | hinge step %.2f leg step %.2f | bar %.1f from mid-foot | legs %s' % ('PASS' if ok else 'FAIL', lid, b, stack, dj, ll['ok'], fr[top]['lean']['theta'], lc['hinge_step_deg'], lc['leg_step_deg'], ly - mid, [k for k, x in lc['lines'].items() if not x]), flush=True)
print('worst stack %.2f, worst hip vs pelvis %.2f, bar from mid-foot %.1f..%.1f' % (worst, hp, min(bars), max(bars))); print('S4', 'PASS' if bad == 0 else 'FAIL (%d of 100)' % bad)
