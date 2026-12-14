# Round 6 step A9: defaults. Palm side from the mover (elbow = under, else over; hammer neutral), weight from solve.lift_weight(sk, lift) (feeds balance_posture and the timing T6), every lift file in section 4 form (one `upright`).
# PASS: default weights equal the section 6 table to 0.01 on all five bodies, for every lift in lifts/ (press_front_db / high_pull / y_raise: the same as press_db / upright / raise); no lift file has family / implement / tempo / route / path / arc / load_share / variants; grips: curl_bar, curl_db under, hammer neutral, the rest over;
# the effort of the timing is 1.0 at the default (rep lengths do not move). Printed, not a gate: posture_checks and leg_checks of every lift x body at the derived grips with the default weights (posture solved by solve.solve_lift), written to plan/runs/a9.json.
import os, sys, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
T6 = {'press_bar': [0.50, 0.22, 0.40, 0.30, 0.30], 'press_db': [0.42, 0.19, 0.34, 0.26, 0.26], 'upright': [0.35, 0.16, 0.28, 0.21, 0.21], 'curl_bar': [0.35, 0.16, 0.28, 0.21, 0.21], 'curl_db': [0.30, 0.13, 0.24, 0.18, 0.18], 'hammer': [0.30, 0.13, 0.24, 0.18, 0.18],
      'raise': [0.16, 0.07, 0.13, 0.10, 0.10], 'front_raise': [0.16, 0.07, 0.13, 0.10, 0.10], 'shrug': [1.00, 0.45, 0.80, 0.60, 0.60]}
GRIP = {'curl_bar': 'under', 'curl_db': 'under', 'hammer': 'neutral'}; bad = 0; out = {}
for lid, row in T6.items():
    raw = json.load(open(lift_path(lid))); clean = all(k not in raw for k in ('family', 'implement', 'tempo', 'route', 'path', 'arc', 'load_share', 'variants', 'handle', 'why')); lift = solve.load_lift(lift_path(lid), None); got = [solve.lift_weight(skel(b), lift) for b in BODIES]
    okw = all(abs(g - r) <= 0.01 for g, r in zip(got, row)); okg = lift['implement']['grip'] == GRIP.get(lid, 'over'); ok = clean and okw and okg; bad += 0 if ok else 1; out[lid] = dict(weights=got, grip=lift['implement']['grip'])
    print('%s %-12s | clean %s | grip %s | weights %s (table %s)' % ('PASS' if ok else 'FAIL', lid, clean, lift['implement']['grip'], ' '.join('%.3f' % g for g in got), ' '.join('%.2f' % r for r in row)), flush=True)
lists = {}
for lid in T6:
    for b in BODIES:
        sk = skel(b); lift = solve.load_lift(lift_path(lid), None); t0 = time.time(); tr = solve.solve_lift(sk, lift_path(lid), None); fr = tr['frames']; Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]
        pc = checks.posture_checks(sk, fr, Rs, ankle_step=2.5, ankle_limit=10.0); lc = checks.leg_checks(sk, fr, Rs, press=False)
        if lc['shoulder_travel_px'] > 2.0: lc['lines']['lower_body_moves_less'] = lc['hip_travel_px'] <= 0.5 * lc['shoulder_travel_px'] + 1e-9
        lc['ok'] = all(lc['lines'].values()); fails = [k for k, x in lc['lines'].items() if not x] + [k for k, x in pc['lines'].items() if not x]; lists[lid + '|' + b] = dict(posture=pc['ok'], legs=lc['ok'], fails=fails, rep=tr['curve']['rep_length'])
        print('LIST %-12s %s | posture %s legs %s %s | rep length %.3f | %.1fs' % (lid, b, pc['ok'], lc['ok'], fails, tr['curve']['rep_length'], time.time() - t0), flush=True)
out['posture_list'] = lists; json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'a9.json'), 'w'), default=float); print('A9', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
