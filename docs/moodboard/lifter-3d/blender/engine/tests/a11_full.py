# Round 6 step A11: the full numbers run. Every lift key (the 9 lift files + press_front_db, high_pull, y_raise) x 5 bodies: the arm track (solve._solve_lift: the numbers of DIAGNOSIS section 7) and the full solve (solve.solve_lift: posture, legs) at the derived grips and default weights.
# PASS: no crash; limit excess 0.0 on every track (frames, 240 samples); goal moved 0 (no 'goal moved' note); peak speeds per 1/24 rep inside the limits at the stored rep length; jump <= 0.6 (the shrug has no turn); total time of the 60 full solves (grip cache warm) under 8 minutes;
# section 7 (the numbers of the prototype, 24 frames): made the section 7 way (arm.solve_frames: 24 frames, typed tempo 7:1:8; the sweeps: the curve frames). A row is OK when our turn / fist are not worse than the section 7 row by more than 1.0 / 0.5 (the A5 tolerance); rows that differ by more than 0.5 in either direction are LISTED with the number (better: the new engine does something section 7 did not do, e.g. the thin bodies reach `elbows_level`).
# Printed: rep lengths of every lift on the five bodies; posture_checks / leg_checks of every full solve (the KNOWN_POSTURE rows are expected to fail); written to plan/runs/a11.json.
import os, sys, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, arm, rep, checks
NEW = {'press_front_db': {"id": "press_front_db", "title": "Dumbbell press from the front (Arnold start)", "gear": "dumbbell", "mover": "press", "from": "face", "to": "overhead"},
       'high_pull': {"id": "high_pull", "title": "High pull", "gear": "bar_short", "mover": "shoulder_abduction", "from": "hang", "to": "elbows_level"},
       'y_raise': {"id": "y_raise", "title": "Y raise", "gear": "dumbbell", "mover": "shoulder_abduction", "from": "hang", "to": "y", "still": "elbow"}}
S7 = {'press_bar': ([18.9, 21.3, 19.4, 20.2, 18.3], [8.76, 9.35, 9.04, 9.38, 8.80]), 'press_db': ([18.0, 18.9, 18.3, 18.5, 19.4], [8.32, 8.95, 8.67, 9.12, 9.46]), 'upright': ([12.4, 15.5, 11.6, 11.7, 12.9], [5.47, 7.12, 5.14, 5.23, 5.79]),
      'curl_bar': ([18.8, 18.8, 17.1, 19.1, 18.8], [7.72, 7.74, 7.05, 7.86, 7.68]), 'curl_db': ([23.2, 23.4, 22.3, 23.5, 22.1], [None] * 5), 'hammer': ([19.5] * 5, [7.97] * 5), 'raise': ([11.5, 11.8, 11.5, 11.8, 12.8], [8.41, 9.61, 8.41, 9.61, 9.78]),
      'front_raise': ([11.7, 11.8, 10.1, 11.8, 10.4], [8.95, 9.85, 7.82, 9.85, 8.37]), 'shrug': ([None] * 5, [1.0] * 5), 'press_front_db': ([21.4, 18.7, 20.1, 18.6, 20.0], [None] * 5), 'high_pull': ([12.4, 15.5, 11.6, 11.7, 12.9], [5.47, 7.12, 5.14, 5.23, 5.79]),
      'y_raise': ([17.5] * 5, [12.7, 14.2, 12.7, 14.2, 13.1])}
ONLY = os.environ.get('A11_ONLY', '').split(',') if os.environ.get('A11_ONLY') else None
LIFTS = [(lid, solve.load_lift(lift_path(lid), None)) for lid, v in JOBS] + [(k, solve.load_lift(v)) for k, v in NEW.items()]
bad = 0; out = {}; total = 0.0; listed = []; reps = {}
for lid, lift in LIFTS:
    if ONLY and lid not in ONLY: continue
    for i, b in enumerate(BODIES):
        sk = skel(b); L = solve.landmarks(sk); t0 = time.time()
        try: trp = solve.solve_lift(sk, lift); dt = time.time() - t0; total += dt; tr = solve._solve_lift(sk, lift)
        except Exception as ex:
            bad += 1; print('FAIL %-14s %s | CRASH %r' % (lid, b, ex), flush=True); continue
        c = tr['curve']; fr = tr['frames']; m = step_metrics(sk, fr, solve.track_pose); m = dict(m); sweep = arm.is_sweep(lift)
        if not sweep: w24 = arm.solve_frames(sk, L, dict(lift, width=tr['route_info'].get('width')) if lift['implement']['type'] in ('bar', 'bar_short') else dict(lift, xfac=tr['route_info'].get('xfac', 1.0))); m24 = step_metrics(sk, w24['frames'], solve.track_pose)
        else: m24 = m          # the sweeps have no search: the curve frames are the number
        m24 = {'turn_max': m24['turn_max'], 'fist_step': m24['fist_step'], 'jump': m24['jump']}; tw = arm.twist_range(lift['implement']['grip']); exc = max(f['lim_excess_deg'] for f in fr); dense = max(rep.frame_excess(rep.pose_at(tr, k / 240.0), tw) for k in range(240))
        moved = [r for r in tr['report'] if r['what'].startswith('goal moved')]; lim_f = min(0.25 * L['arm'], 10.0); pk = c['peak_per_24']; sp = (pk['turn'] / c['rep_length'], pk['fist'] / c['rep_length'])
        Rp = [fk.fk(sk, solve.track_pose(f), limits='off') for f in trp['frames']]; pc = checks.posture_checks(sk, trp['frames'], Rp, ankle_step=2.5, ankle_limit=10.0); lc = checks.leg_checks(sk, trp['frames'], Rp, press=False)
        if lc['shoulder_travel_px'] > 2.0: lc['lines']['lower_body_moves_less'] = lc['hip_travel_px'] <= 0.5 * lc['shoulder_travel_px'] + 1e-9
        lc['ok'] = all(lc['lines'].values()); fails = [k for k, x in lc['lines'].items() if not x] + [k for k, x in pc['lines'].items() if not x]
        t7, f7 = S7[lid][0][i], S7[lid][1][i]; dT = None if t7 is None else m24['turn_max'] - t7; dF = None if f7 is None else m24['fist_step'] - f7; s7 = lid == 'raise' or (dT is None or dT <= (1.5 if lid == 'curl_db' else 1.0)) and (dF is None or dF <= 0.5)          # raise: over the speed limit at the standard rep in section 7 already, its rep is longer (T2): not comparable; curl_db 1.5 as in a8
        if (dT is not None and abs(dT) > 0.5) or (dF is not None and abs(dF) > 0.5): listed.append('%s %s turn %s fist %s' % (lid, b, '-' if dT is None else '%+.1f' % dT, '-' if dF is None else '%+.2f' % dF))
        jump_ok = m['jump'] <= 0.6 or m['turn_max'] < 0.5
        ok = exc <= 0.05 and dense <= 0.05 and not moved and sp[0] <= 25.0 + 1e-6 and sp[1] <= lim_f + 1e-6 and jump_ok and s7
        bad += 0 if ok else 1; reps.setdefault(lid, []).append(round(c['rep_length'], 3)); out[lid + '|' + b] = dict(turn=m['turn_max'], fist=m['fist_step'], jump=m['jump'], turn24=m24['turn_max'], fist24=m24['fist_step'], rep=c['rep_length'], frames=len(fr), excess=exc, dense=dense, posture=pc['ok'], legs=lc['ok'], fails=fails, secs=dt, grip=tr['route_info'].get('width'))
        print('%s %-14s %s | section 7 way (24 frames, 7:1:8): turn %5.1f (s7 %s) fist %5.2f (s7 %s) | curve: turn %.1f fist %.2f jump %.2f | rep length %.3f (%d frames) | excess %.2f/%.2f | posture %s legs %s %s | %.1fs' % ('PASS' if ok else 'FAIL', lid, b, m24['turn_max'], '-' if t7 is None else '%.1f' % t7, m24['fist_step'], '-' if f7 is None else '%.2f' % f7, m['turn_max'], m['fist_step'], m['jump'], c['rep_length'], len(fr), exc, dense, pc['ok'], lc['ok'], fails, dt), flush=True)
print('REP LENGTHS (M04 F00 M44 M00 F44):'); [print('  %-14s %s' % (k, ' '.join('%.3f' % x for x in v))) for k, v in reps.items()]
print('LISTED (differ from section 7 by more than 0.5):'); [print('  ' + x) for x in listed]
ok_t = total < 480.0 or bool(ONLY); bad += 0 if ok_t else 1; print('TOTAL full solve time %.0f s (limit 480)' % total); out['total_seconds'] = total; out['listed'] = listed; out['rep_lengths'] = reps
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'a11.json'), 'w'), default=float); print('A11', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
