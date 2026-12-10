# engine/rollcheck.py: per frame, the hand roll of every solved track. blender -b -P rollcheck.py -- key[:body] ...   (default: all tracks of M04 + the 4 extremes)
# thumb_in = hand bar axis . (toward the other hand); palm = palm normal (world: x right, y back, z up) = sign * (bar axis x forearm direction), sign fixed once from the rest pose of an overhand grip (palm to the body).
# overhand: thumb_in > 0.5 and palm toward body/down (palm_y + (-palm_z) > 0.3)
import sys, os, json, numpy as np
E = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, E)
import fk, solve
def frames(tr):
    sk = fk.load_skeleton(tr['body']); out = []
    for f in tr['frames']:
        R = fk.fk(sk, solve.track_pose(f), limits='off'); ax = R['grip_axis']['L']; fv = R['joints']['wrist_L'] - R['joints']['elbow_L']; fv = fv / np.linalg.norm(fv)
        out.append((ax, np.cross(ax, fv)))
    return out
sk0 = fk.load_skeleton('M04'); R0 = fk.fk(sk0, solve.arm_pose([0, 0, 0, 0, -90, 0, 0]), limits='off'); a0 = R0['grip_axis']['L']; f0 = R0['joints']['wrist_L'] - R0['joints']['elbow_L']; f0 = f0 / np.linalg.norm(f0); n0 = np.cross(a0, f0)
SIGN = 1.0 if n0[1] > 0 else -1.0
args = [a for a in sys.argv[sys.argv.index('--') + 1:]] if '--' in sys.argv else []
T = os.path.join(E, 'tracks'); files = sorted(f for f in os.listdir(T) if f.endswith('.json') and not f.startswith('reach'))
res = {}
for fn in files:
    k = fn[:-5]
    if args and not any(k.startswith(a) for a in args): continue
    tr = json.load(open(os.path.join(T, fn))); impl = None
    lid = tr['lift']; variant = tr.get('variant'); lift = solve.load_lift(os.path.join(solve.LIFTS_DIR, lid + '.json'), variant); g = lift['implement']['grip']
    rows = []
    for i, (ax, n) in enumerate(frames(tr)):
        n = SIGN * n; u = tr['frames'][i]['u']; th = solve.grip_theta(lift['implement'], u); thumb = -np.sin(np.radians(th))
        rows.append((u, ax[0], n[1], n[2], thumb))
    # overhand frames: want thumb_in ~ 1 and palm toward body/down; report the worst
    worst = max(abs(r[1] - r[4]) for r in rows)
    over = (g == 'over'); bad = [i for i, r in enumerate(rows) if over and not (r[1] > 0.5 and (r[2] - r[3]) > 0.3)]
    print('ROLL %-24s worst |thumb_in - wanted| %.2f  overhand-bad frames %s  min thumb_in %.2f  min palm(back+down) %.2f' % (k, worst, bad if over else '-', min(r[1] for r in rows), min(r[2] - r[3] for r in rows)))
    res[k] = rows
json.dump(res, open(os.path.join(E, 'tracks', 'roll_check.json') if False else os.path.join(E, 'logs', 'roll_check.json'), 'w'), default=float)
