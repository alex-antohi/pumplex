# Round 6 step A8: the sweep for free dumbbells (H7): curl_db, hammer, raise (section 4 form), 5 bodies. ONE joint is swept, no search, wrist straight.
# PASS: lift files in section 4 form (hammer says grip neutral, nothing else); curl_db 24-frame turn <= 25 (the section 7 22 to 23.5 plus the new time law) and within +1.5 of section 7; the forearm twist at the top within 10 deg of the grip value (curl 80, hammer and raise 0);
# the wrist straight (0.0 deg both ways); plates to thigh / pelvis >= 0 on every frame (curl_db: section 7 +4.6 / +1.2 / +1.0 / +0.1 / +0.8), plates to chest >= 0 (curl and hammer: the bend ends at the chest or at the full bend, M44 ends at elbow 113 in section 7);
# raise: peak speeds per 1/24 of the STANDARD rep, divided by the stored rep length, inside the limits (turn 25, fist min(0.25 arm, 10)), shoulder rise at the top ~2.7 px; every lift: rise : fall 1 : 1.6, jump <= 0.6, rep length printed.
import os, sys, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, arm, rep, checks
S7 = {'curl_db': ([23.2, 23.4, 22.3, 23.5, 22.1], [7.4, 9.1]), 'hammer': ([19.5] * 5, [7.97]), 'raise': ([11.5, 11.8, 11.5, 11.8, 12.8], [8.41, 9.61, 8.41, 9.61, 9.78])}
TWIST = {'curl_db': 80.0, 'hammer': 0.0, 'raise': 0.0}
bad = 0; out = {}
for lid in ('curl_db', 'hammer', 'raise'):
    raw = json.load(open(lift_path(lid))); clean = all(k not in raw for k in ('family', 'tempo', 'implement', 'path', 'arc', 'handle', 'variants', 'why', 'wishes'))
    for i, b in enumerate(BODIES):
        sk = skel(b); L = solve.landmarks(sk); lift = solve.load_lift(lift_path(lid), None); t0 = time.time(); tr = solve._solve_lift(sk, lift); c = tr['curve']; fr = tr['frames']; Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; m = step_metrics(sk, fr, solve.track_pose)
        top = max(fr, key=lambda f: f['u']); legs = min(min(arm.rest_gap(sk, R, 'dumbbell', p) for p in ('thigh', 'pelvis')) for R in Rs); chest = checks.gear_gap(sk, Rs, 'dumbbell', 'chest')[0]; wr = max(max(abs(f['wrist'][0]), abs(f['wrist'][1])) for f in fr)
        lim_f = min(0.25 * L['arm'], 10.0); pk = c['peak_per_24']; sp = (pk['turn'] / c['rep_length'], pk['fist'] / c['rep_length']); ratio = c['tempo'][3] / c['tempo'][1]; tw_err = abs(top['q']['twist'] - TWIST[lid]); rise = top['q']['elev']
        ok = clean and tw_err <= 10.0 and wr <= 1e-9 and legs >= 0.0 and chest >= 0.0 and sp[0] <= 25.0 + 1e-6 and sp[1] <= lim_f + 1e-6 and abs(ratio - 1.6) <= 0.01 and m['jump'] <= 0.6
        if lid == 'curl_db': ok = ok and m['turn_max'] <= 25.0 and m['turn_max'] <= S7[lid][0][i] + 1.5
        if lid == 'raise': ok = ok and 1.0 <= c['rep_length'] <= 1.25 and 2.0 <= rise <= 3.5          # the raise is over the speed limit at the standard rep (section 7: 8 to 19 %, section 3: T2 lengthens the rep): rep length 1.07 to 1.19, not the 24-frame numbers of section 7
        bad += 0 if ok else 1; out[lid + '|' + b] = dict(turn=m['turn_max'], fist=m['fist_step'], jump=m['jump'], legs=legs, chest=chest, elbow=top['q']['elbow'], twist=top['q']['twist'], rep=c['rep_length'], speed=sp, rise=rise)
        print('%s %s %s | clean %s | elbow top %.1f twist top %.1f (grip %.0f) wrist %.0e | 24-frame turn %.1f (s7 %.1f) fist %.2f jump %.2f | peak per 1/24 rep %.1f / %.2f (limits 25 / %.1f) | plates to legs %.1f chest %.1f | shoulder rise %.1f | rise : fall 1 : %.2f | rep length %.3f | %.0fs' % ('PASS' if ok else 'FAIL', lid, b, clean, top['q']['elbow'], top['q']['twist'], TWIST[lid], wr, m['turn_max'], S7[lid][0][i], m['fist_step'], m['jump'], sp[0], sp[1], lim_f, legs, chest, rise, ratio, c['rep_length'], time.time() - t0), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'a8.json'), 'w'), default=float); print('A8', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
