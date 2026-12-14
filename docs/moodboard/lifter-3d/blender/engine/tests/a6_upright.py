# Round 6 step A6: the upright row on the arm search: one form, end 'elbows_level' (H8), the derived grip, no variants. 5 bodies.
# PASS: the lift file is the section 4 form; at the top the elbow is within 1 px BELOW the shoulder joint (never above it by more than 0.3 px) on M04 / M44 / F44; the thin bodies (F00 / M00) print the best the joints give
# (A1: -0.72 / -0.03 px, stopped by forearm twist + wrist sideways) and must not be worse than 1.5 px under; elbow over the fist at the top; 24-frame turn <= 21 (M04 and the others), limit excess 0.0 (frames and 240 samples),
# hand within 2 deg of the bar on every frame (side over, palm), jump <= 0.6, head / chest gap >= 0 (the bar short stays off the body), rep length printed.
import os, sys, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, arm, rep, checks
bad = 0; out = {}; raw = json.load(open(lift_path('upright'))); clean = all(k not in raw for k in ('family', 'tempo', 'implement', 'path', 'variants', 'elbow_wish', 'wishes'))
for b in BODIES:
    sk = skel(b); L = solve.landmarks(sk); lift = solve.load_lift(lift_path('upright'), None); t0 = time.time(); tr = solve._solve_lift(sk, lift); c = tr['curve']; fr = tr['frames']; poses = [solve.track_pose(f) for f in fr]; Rs = [fk.fk(sk, p, limits='off') for p in poses]
    top = max(range(len(fr)), key=lambda i: fr[i]['u']); j = Rs[top]['joints']; eh = float(j['elbow_L'][2] - j['shoulder_L'][2]); over = float(j['elbow_L'][2] - Rs[top]['fist']['L'][2]); m = step_metrics(sk, fr, solve.track_pose)
    gc = checks.grip_check(Rs, 'bar_axis', [-90.0] * len(Rs), poses, top); hand = max(gc['max_deg'], gc.get('signed_max_deg', 0.0)); exc = max(f['lim_excess_deg'] for f in fr); dense = max(rep.frame_excess(rep.pose_at(tr, k / 240.0), arm.twist_range('over')) for k in range(240))
    gh = checks.gear_gap(sk, Rs, 'bar_short', 'head')[0]; gch = checks.gear_gap(sk, Rs, 'bar_short', 'chest')[0]; thin = b in ('F00', 'M00'); lo, hi = (-1.5, 0.3) if thin else (-1.0, 0.3)
    ok = clean and lo <= eh <= hi and over > 0 and m['turn_max'] <= 21.0 and exc <= 0.05 and dense <= 0.05 and hand <= 2.0 and m['jump'] <= 0.6 and gh >= 0 and gch >= 0
    bad += 0 if ok else 1; out[b] = dict(elbow_vs_shoulder=eh, over=over, turn=m['turn_max'], fist=m['fist_step'], jump=m['jump'], hand=hand, rep=c['rep_length'], grip=tr['route_info'].get('width'), excess=exc, dense=dense)
    print('%s upright %s | file clean %s | grip %.3f | elbow vs shoulder joint %.2f px%s | elbow over fist %.1f px | 24-frame turn %.1f fist %.2f jump %.2f | hand off bar %.1f deg | excess %.2f (240: %.2f) | gap head %.1f chest %.1f | rep length %.3f | %.0fs' % ('PASS' if ok else 'FAIL', b, clean, tr['route_info'].get('width'), eh, ' (thin body: the joints stop it, printed)' if thin else '', over, m['turn_max'], m['fist_step'], m['jump'], hand, exc, dense, gh, gch, c['rep_length'], time.time() - t0), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'a6.json'), 'w'), default=float); print('A6', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
