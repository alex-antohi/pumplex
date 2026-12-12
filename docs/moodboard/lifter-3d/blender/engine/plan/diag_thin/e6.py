# exp 6: (a) which way does `abd` tilt the left upper arm below and above the horizontal (fk, M04)?  (b) old against new shoulder reading on the stored step 2 tracks of every lift (does any other lift change?)
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thinlib import *
import e3
sk = skel('M04'); S = None
def elbow(f, a, r=0.0):
    p = solve.arm_pose([f, a, r, 0.0, 0.0, 0.0, 0.0]); R = fk.fk(sk, p, limits='off'); return R['joints']['elbow_L'] - R['joints']['shoulder_L']
print('left shoulder x %.1f (the left side is x < 0: out = more negative x)' % sk['J']['shoulder_L'][0])
for f in (30, 60, 120, 150):
    print('flex %3d: elbow - shoulder at abd -45 / 0 / +45:' % f, ' | '.join('x %6.1f y %6.1f z %6.1f' % tuple(elbow(f, a)) for a in (-45, 0, 45)))
base = json.load(open(os.path.join(ENG, 'plan', 'runs', 'step2.json'))); rows = []
for k, v in base.items():
    fr = v['frames']; old = []; new = []
    for f in fr:
        sets = checks.shoulder_both_sets(solve.track_pose(f)); old.append(min(rep.over(s[0], -50, 180) + rep.over(s[1], -45, 180) + rep.over(s[2], -90, 90) for s in sets)); new.append(min(e3.sh_excess(s, (-90.0, 90.0)) for s in sets))
    rows.append((k, max(old), max(new), max(abs(a - b) for a, b in zip(old, new))))
print('lift_body: shoulder excess old / new, biggest per-frame difference (only rows that differ)')
for r in rows:
    if r[3] > 0.05: print('  %-22s %6.1f %6.1f  diff %5.1f' % r)
print('rows that differ: %d of %d' % (sum(1 for r in rows if r[3] > 0.05), len(rows)))
