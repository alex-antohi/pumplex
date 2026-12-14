# Round 6 step A1: families.json _arm / _keys, solve.key_point and solve.derived_width (arm.py), pure, nothing calls them. 5 bodies.
# (the old row scan stopped at 1.9 with the elbow still rising: the scan now runs on to the arm's reach (risk 2), so thin bodies may come out wider)
# PASS: rack and overhead (bar, derived grip) equal today's press route ends (solve.press_route with the same x) within 0.3 px (M04) / 0.8; derived grips equal DIAGNOSIS section 5 within one scan step (curl 0.95/0.80/0.95/0.80/0.90,
# (A5: the press grip is read from the SOLVED path, not the scan: within 0.25 of section 5; F00 1.62, M00 1.47 are the widest differences) # row 1.4/1.9/1.3/1.9/1.4, press 1.175/1.425/1.175/1.25/1.175) (the bodies' knees moved, so the female numbers may move; every difference is printed); the row scan prints the joint that stops the thin bodies;
# no key point inside a body box (chest / belly / pelvis / head / thigh) except the declared rack contact.
import os, sys, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, arm
SEC5 = {'curl': dict(M04=0.95, F00=0.80, M44=0.95, M00=0.80, F44=0.90), 'row': dict(M04=1.4, F00=1.9, M44=1.3, M00=1.9, F44=1.4), 'press': dict(M04=1.175, F00=1.425, M44=1.175, M00=1.25, F44=1.175)}
bad = 0; out = {}
LIFTS = {'curl': dict(gear='bar', mover='elbow', to='shoulder'), 'row': dict(gear='bar_short', mover='shoulder_abduction', to='elbows_level'), 'press': dict(gear='bar', mover='press', to='overhead')}
for b in BODIES:
    sk = skel(b); L = solve.landmarks(sk); t0 = time.time(); res = {}; ok = True; notes = []
    for nm, lf in LIFTS.items():
        tr = {}; w = arm.derived_width(sk, L, lf, trace=tr); res[nm] = w; d = abs(w - SEC5[nm][b]); step = arm.G['grip_step'] if nm != 'row' else 0.1
        good = d <= step + 1e-9 or (nm == 'press' and d <= 0.25) or (nm == 'row' and SEC5[nm][b] >= 1.9 and w >= SEC5[nm][b] - 0.1); notes.append('%s %.3f (sec5 %.3f, diff %+.3f%s)' % (nm, w, SEC5[nm][b], w - SEC5[nm][b], '' if good else ' OUT'))
        if nm == 'row': notes.append('row stop: %s, top elbow vs shoulder %s' % (tr.get('stop'), tr.get('elbow_top_vs_shoulder')))
        ok = ok and good
    # key points on the press vs today's route ends: retired in A9 (solve.press_route went to plan/retired/; the rack / overhead keys are checked by a2_path, a3 and a5 through the solved tracks)
    notes.append('rack / overhead vs the old route: retired in A9')
    inside = []
    for gear, grip in (('bar', 'over'), ('bar_short', 'over'), ('dumbbell', 'over')):
        for nme in ('hang', 'rack', 'face', 'overhead', 'lower_chest', 'sternum', 'chin', 'side', 'front', 'y', 'shrugged'):
            xk = -0.5 * (1.0 if gear != 'dumbbell' else 1.16) * L['sw']; F = arm.key_point(sk, L, nme, gear, grip, xk)[0]; rg = arm.GEAR_R[gear]
            for p in ('chest', 'belly', 'pelvis', 'head', 'thigh'):
                bx = arm.box(sk, p); lo = np.array([bx['x'][0], bx['y'][0], bx['z'][0]]); hi = np.array([bx['x'][1], bx['y'][1], bx['z'][1]])
                for sg in (1, -1):
                    P = F * np.array([sg, 1, 1])
                    if np.all(P > lo - 0.0) and np.all(P < hi) and not (nme == 'rack' and p == 'chest'): inside.append('%s/%s in %s' % (nme, gear, p)); break
    ok = ok and not inside; bad += 0 if ok else 1; out[b] = dict(res, inside=inside)
    print('%s %s | %s | key points inside a body box: %s | %.0fs' % ('PASS' if ok else 'FAIL', b, ' | '.join(notes), inside or 'none', time.time() - t0), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'a1.json'), 'w'), default=float); print('A1', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
