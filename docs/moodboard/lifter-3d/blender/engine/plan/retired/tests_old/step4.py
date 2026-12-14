# step 4: press_bar on the whole-rep path solver (family key solver: path). Per body: fist error < 1e-6 (vs the goal after any reach pull, pulls are reported), block turn <= 30 deg, elbow step <= 30 deg,
# limit excess <= 2 deg (every excess reported), the two halves use the same path, time < 10 s. Other lifts: byte-equal to step 2.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks
fails = 0; out = {}; base = json.load(open(os.path.join(ENG, 'plan', 'runs', 'step2.json')))
for b in BODIES:
    sk = skel(b); t0 = time.time(); tr = solve.solve_lift(sk, lift_path('press_bar'), None); dt = time.time() - t0; fr = tr['frames']; m = step_metrics(sk, fr, solve.track_pose); poses = [solve.track_pose(f) for f in fr]
    per, worst, items = checks.limit_excess(poses, wrist_lim=((-12, 12), (-30, 30))); ferr = max(f['fist_err'] for f in fr); pull = max(f['pull_px'] for f in fr)
    same = all(max(abs(f['q'][k] - g['q'][k]) for k in IDX) < 1e-9 for f in fr for g in fr if abs(f['u'] - g['u']) < 1e-9)
    reported = all(any(i in rp['frames'] for rp in tr['report'] if rp['what'] == 'joint limit excess') for i, e in enumerate(per) if e > 0.05)
    ok = ferr < 1e-6 and m['turn_max'] <= 30 and m['elbow_step'] <= 30 and worst <= 2.0 and same and reported and dt < 10.0; fails += 0 if ok else 1
    out[b] = {'seconds': round(dt, 1), 'metrics': m, 'limit_excess_max': worst, 'fist_err': ferr, 'pull_px': pull, 'report': tr['report'], 'frames': fr}
    print('%s press_bar %s %.1fs fist_err %.1e pull %.2f px | turn %.1f elbow_step %.1f twist_step %.1f fist_step %.2f jump %.2f | limit excess %.2f deg (%s) | same path %s reported %s | rot %.0f..%.0f elbow %.0f..%.0f' % (
        'PASS' if ok else 'FAIL', b, dt, ferr, pull, m['turn_max'], m['elbow_step'], m['twist_step'], m['fist_step'], m['jump'], worst, items[:3], same, reported, min(f['q']['rot'] for f in fr), max(f['q']['rot'] for f in fr), min(f['q']['elbow'] for f in fr), max(f['q']['elbow'] for f in fr)), flush=True)
    print('      report', [(r['what'], r['by'], len(r.get('frames', []))) for r in tr['report']])
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'step4.json'), 'w'), default=float)
if '--press' not in sys.argv:
    for lid, v in JOBS:
        if lid == 'press_bar': continue
        for b in BODIES:
            k = key(lid, v) + '_' + b; tr = solve.solve_lift(skel(b), lift_path(lid), v); a = json.dumps([[f['q'], f['neck'], f['fist'], f['fist_err']] for f in tr['frames']], default=float); c = json.dumps([[f['q'], f['neck'], f['fist'], f['fist_err']] for f in base[k]['frames']], default=float)
            ok = a == c; fails += 0 if ok else 1
            if not ok: print('FAIL not byte-equal to step 2:', k)
    print('other lifts byte-equal to step 2: checked')
print('STEP4', 'PASS' if fails == 0 else 'FAIL (%d)' % fails)
