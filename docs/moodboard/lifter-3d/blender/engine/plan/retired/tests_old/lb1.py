# L1: checks.load_line_check and checks.posture_checks on TODAY's tracks (not wired into a solver). Expected: press_bar M04 load_line 11.5 px = FAIL (the proof the check is honest); posture ankle/spine steps as today; nothing else changes (run step11.py after).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
out = {}; bad = 0
for lid, v in JOBS:
    itype = solve.load_lift(lift_path(lid), None)['implement']['type']
    for b in BODIES:
        sk = skel(b); tr = solve.solve_lift(sk, lift_path(lid), v); fr = tr['frames']; Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; us = [f['u'] for f in fr]
        ll = checks.load_line_check(sk, Rs, us); pc = checks.posture_checks(sk, fr, Rs); out[key(lid, v) + '_' + b] = {'load_line': ll, 'posture': pc}
        expect_fail = lid.startswith('press')                       # today the press bar travels 19 to 22 px front to back: the check must FAIL
        ok = (not ll['ok']) if expect_fail else True; ok = ok and pc['lines']['toe_slide'] and pc['lines']['spine_never_forward']; bad += 0 if ok else 1
        print('%s %-12s %s | load_line off %+.1f..%+.1f max %.1f limit %.1f -> %s, lockout off %s | ankles %+.1f..%+.1f step %.2f | spine %.1f..%.1f step %.2f | head step %.1f | slide %s | posture %s' % ('PASS' if ok else 'FAIL', key(lid, v), b, *ll['off_px'], ll['max_abs_px'], ll['limit_px'], 'ok' if ll['ok'] else 'FAIL(expected for presses)' if expect_fail else 'FAIL', ll['lockout_off_px'], *pc['ankle_deg'], pc['ankle_step_deg'], *pc['spine_back_deg'], pc['spine_step_deg'], pc['head_step_px'], pc['toe_slide_px'], 'ok' if pc['ok'] else [k for k, x in pc['lines'].items() if not x]), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'lb1.json'), 'w'), default=float); print('LB1', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
