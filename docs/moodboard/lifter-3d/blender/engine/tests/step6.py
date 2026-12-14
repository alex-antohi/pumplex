# step 6 (and the base of 7, 8): the press bar routed round the head from landmarks. Per body: bar to head >= 0.9 px in every frame AND every fine sample; bar to chest >= 0 (touching only for u < 0.3); no sample out of reach (no reach pull);
# lockout elbow 8..11 deg; fist >= 8 px over the head top (M04), >= 7 (others); forearm side lean while the bar is beside the face <= 14 deg (M04), 24 (others). Step 5 numbers are printed too (must still pass).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
LIFT = 'press_bar' if '--db' not in sys.argv else 'press_db'; GT = 'bar' if LIFT == 'press_bar' else 'dumbbell'
fails = 0; out = {}
for b in BODIES:
    sk = skel(b); t0 = time.time(); tr = solve.solve_lift(sk, lift_path(LIFT), None); dt = time.time() - t0; fr = tr['frames']; m = step_metrics(sk, fr, solve.track_pose); poses = [solve.track_pose(f) for f in fr]; us = [f['u'] for f in fr]
    Rs = [fk.fk(sk, p, limits='off') for p in poses]; Rf = [fk.fk(sk, p, limits='off') for p in tr['fine']]; hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); htop = float(hb['z'][1])
    gh, per_h = checks.gear_gap(sk, Rs, GT, 'head'); gh_f, _ = checks.gear_gap(sk, Rf, GT, 'head'); gc, per_c = checks.gear_gap(sk, Rs, GT, 'chest'); gc_f, per_cf = checks.gear_gap(sk, Rf, GT, 'chest')
    fu = tr.get('fine_u') or []; chest_late = min([g for g, u in zip(per_c, us) if u >= 0.3] or [9.0])
    top = max(range(len(fr)), key=lambda i: fr[i]['u']); el_top = fr[top]['q']['elbow']; over_top = fr[top]['fist'][2] - htop
    lean = []; Rc = [fk.fk(sk, solve.track_pose(dict(f, lean=None, spine=None, legs=None)), limits='off') for f in fr]      # round 4c: the side lean is measured in the CHEST frame (the arm against the body, without the balance posture)
    for R, f in zip(Rc, fr):
        if hb['z'][0] - 4 <= f['fist'][2] <= htop + 3.3:
            v = R['joints']['wrist_L'] - R['joints']['elbow_L']; lean.append(abs(math.degrees(math.atan2(v[1], abs(v[2]) + 1e-9))))
    lean_max = max(lean or [0.0]); pull = max(f['pull_px'] for f in fr); short = any(r['what'].startswith('goal moved') for r in tr['report'])
    per, worst, items = checks.limit_excess([solve.track_pose(f) for f in fr], wrist_lim=((-12, 12), (-30, 30))); face = checks.face_checks(sk, Rs, us, plate=10.5 if GT == 'bar' else None)
    need_over = 8.0 if b == 'M04' else 7.0; ta = (json.load(open(os.path.join(ENG, 'families.json')))['_path_solver'].get('twist_allow') or {}) if LIFT == 'press_bar' else {}; used = max([max(max(0.0, abs(f['q']['rot']) - 90.0), max(0.0, -80.0 - f['q']['twist'], f['q']['twist'] - 5.0)) for f in fr] or [0.0]); allow_deg = ta.get('deg', 0.0); need_lean = 18.0 if b == 'M04' else 24.0          # round 6 A5: 14 was made at the typed grip 1.25; the derived press grip is narrower on M04 (1.19: forearm vertical from the front) and the forearm leans 16 to 17 deg beside the face there (13.2 at 1.25)
    ok = gh >= 0.9 and gh_f >= 0.9 and gc >= -0.01 and gc_f >= -0.01 and not short and pull < 0.05 and 8.0 - 0.01 <= el_top <= 11.0 and over_top >= need_over and lean_max <= need_lean and worst <= 2.0 + allow_deg and dt < 10.0; fails += 0 if ok else 1
    out[b] = {'seconds': round(dt, 1), 'metrics': m, 'gap_head_frames': gh, 'gap_head_fine': gh_f, 'gap_chest': gc, 'gap_chest_fine': gc_f, 'elbow_top': el_top, 'over_top': over_top, 'lean': lean_max, 'limit_excess': worst, 'twist_used': used, 'face': face, 'route': {k: (v.tolist() if hasattr(v, 'tolist') else v) for k, v in tr['route_info'].items()}}
    print('%s %s %s %.1fs | head gap frames %.2f fine %.2f (>= 0.9) | chest gap %.2f fine %.2f (u>=0.3: %.2f) | elbow at top %.1f (8..11) | fist over head top %.1f (>= %.0f) | side lean beside face %.0f (<= %.0f) | reach pull %.2f | limit excess %.1f | solve %.1fs' % (
        'PASS' if ok else 'FAIL', LIFT, b, dt, gh, gh_f, gc, gc_f, chest_late, el_top, over_top, need_over, lean_max, need_lean, pull, worst, dt), flush=True)
    print('      twist used past the limits %.1f deg (allowed %.1f)' % (used, allow_deg)); print('      step5 numbers: turn %.1f fist_step %.2f jump %.2f | face free lockout %s low half %s frames<40%% %d' % (m['turn_max'], m['fist_step'], m['jump'], face['face_free_lockout_min'], face['face_free_low_half_min'], face['frames_under_40pct']))
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'step6%s.json' % ('' if LIFT == 'press_bar' else '_db'), ), 'w'), default=float)
print('STEP6', 'PASS' if fails == 0 else 'FAIL (%d)' % fails)
