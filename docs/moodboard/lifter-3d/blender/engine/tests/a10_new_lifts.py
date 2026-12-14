# Round 6 step A10: three NEW lifts, defined here only (not in lifts/): press_front_db (dumbbell press from the face), high_pull (short bar, same arm line as the upright row), y_raise (a Y with the elbow still). Three to four lines each, no tuning.
# PASS (5 bodies): no crash; limit excess 0 (frames and 240 samples of the curve); goal moved 0 (no 'goal moved' note, the fist is on the path); inside the speed limits at its own rep length (turn 25, fist min(0.25 arm, 10) per 1/24 of the standard rep / rep length; y_raise rep length 1.7 to 1.9 on M04 / F00);
# high_pull ends at `elbows_level` (elbow within 1 px under the shoulder joint, thin bodies 1.5 px, never above it by more than 0.3 px); press_front_db: head gap >= 0.9 (section 7: 3.0 to 9.1), jump <= 0.6; the posture of every one is listed (posture_checks, leg_checks), not a gate.
import os, sys, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, arm, rep, checks
NEW = {'press_front_db': {"id": "press_front_db", "title": "Dumbbell press from the front (Arnold start)", "gear": "dumbbell", "mover": "press", "from": "face", "to": "overhead"},
       'high_pull': {"id": "high_pull", "title": "High pull", "gear": "bar_short", "mover": "shoulder_abduction", "from": "hang", "to": "elbows_level"},
       'y_raise': {"id": "y_raise", "title": "Y raise", "gear": "dumbbell", "mover": "shoulder_abduction", "from": "hang", "to": "y", "still": "elbow"}}
bad = 0; out = {}
for nid, lf in NEW.items():
    for b in BODIES:
        sk = skel(b); L = solve.landmarks(sk); lift = solve.load_lift(lf); t0 = time.time()
        try: tr = solve._solve_lift(sk, lift)
        except Exception as ex:
            bad += 1; print('FAIL %s %s | CRASH %r' % (nid, b, ex), flush=True); continue
        c = tr['curve']; fr = tr['frames']; Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; m = step_metrics(sk, fr, solve.track_pose); tw = arm.twist_range(lift['implement']['grip'])
        exc = max(f['lim_excess_deg'] for f in fr); dense = max(rep.frame_excess(rep.pose_at(tr, k / 240.0), tw) for k in range(240)); moved = [r for r in tr['report'] if r['what'].startswith('goal moved')]; ferr = max(f['fist_err'] for f in fr)
        lim_f = min(0.25 * L['arm'], 10.0); pk = c['peak_per_24']; sp = (pk['turn'] / c['rep_length'], pk['fist'] / c['rep_length']); gt = 'bar' if lift['implement']['type'] in ('bar', 'bar_short') else 'dumbbell'
        gh = checks.gear_gap(sk, Rs, 'bar_short' if gt == 'bar' else 'dumbbell', 'head')[0]; top = max(range(len(fr)), key=lambda i: fr[i]['u']); j = Rs[top]['joints']; eh = float(j['elbow_L'][2] - j['shoulder_L'][2])
        ok = exc <= 0.05 and dense <= 0.05 and not moved and ferr <= 0.05 and sp[0] <= 25.0 + 1e-6 and sp[1] <= lim_f + 1e-6 and m['jump'] <= 0.6 and gh >= 0.9
        if nid == 'high_pull': ok = ok and (-1.5 if b in ('F00', 'M00') else -1.0) <= eh <= 0.3
        if nid == 'y_raise' and b in ('M04', 'F00'): ok = ok and 1.7 <= c['rep_length'] <= 1.9
        bad += 0 if ok else 1; out[nid + '|' + b] = dict(rep=c['rep_length'], turn=m['turn_max'], fist=m['fist_step'], jump=m['jump'], excess=exc, dense=dense, gap=gh, elbow_vs_shoulder=eh, frames=len(fr))
        print('%s %-14s %s | rep length %.3f (%d frames) | 24-frame turn %.1f fist %.2f jump %.2f | peak per 1/24 rep %.1f / %.2f (limits 25 / %.1f) | excess %.2f (240: %.2f) goal moved %s fist err %.0e | head gap %.1f | elbow vs shoulder %.2f | %.0fs' % ('PASS' if ok else 'FAIL', nid, b, c['rep_length'], len(fr), m['turn_max'], m['fist_step'], m['jump'], sp[0], sp[1], lim_f, exc, dense, bool(moved), ferr, gh, eh, time.time() - t0), flush=True)
        sol = solve.balance_posture; trp = solve._solve_lift(sk, lift); solve.normalise_branch(sk, trp); solve.balance_posture(sk, trp, None, solve.lift_weight(sk, lift)); fp = trp['frames']; Rp = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fp]
        pc = checks.posture_checks(sk, fp, Rp, ankle_step=2.5, ankle_limit=10.0); lc = checks.leg_checks(sk, fp, Rp, press=False)
        if lc['shoulder_travel_px'] > 2.0: lc['lines']['lower_body_moves_less'] = lc['hip_travel_px'] <= 0.5 * lc['shoulder_travel_px'] + 1e-9
        lc['ok'] = all(lc['lines'].values()); print('LIST %-14s %s | posture %s legs %s %s' % (nid, b, pc['ok'], lc['ok'], [k for k, x in lc['lines'].items() if not x] + [k for k, x in pc['lines'].items() if not x]), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'a10.json'), 'w'), default=float); print('A10', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
