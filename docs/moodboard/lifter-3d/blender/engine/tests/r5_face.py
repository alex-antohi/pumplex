# Round 5: the face-free number at the lockout (u >= 0.97) on 10 lift keys x 5 bodies, with the OLD forearm (grip_modes 'today': old sign, old hand drawing) and the NEW default (G3 + hand turned), and WHO hides the face at the worst lockout frame
# (share of the face grid hidden by each part alone: upper arm, forearm, hand, shoulder cap, plate). Question: is the forearm really close to the face, or did the check measure the old wrong twist?
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *
import solve, checks, grip_modes
def parts_hidden(sk, R, plate):
    hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); ys = np.arange(hb['y'][0] + 0.5, (hb['y'][0] + hb['y'][1]) / 2, 1.0); zs = np.arange(hb['z'][0] + 2.5, hb['z'][1] - 2.0, 1.0)
    P = np.array([[hb['x'][0], y, z, 1.0] for y in ys for z in zs]); P = (R['parts']['head'] @ P.T).T[:, :3]; out = {}
    for k in ('upper_arm_L', 'forearm_L', 'hand_L', 'shoulder_cap_L'):
        nm = k[:-2]; b = sk['parts'][nm].get('mesh_box', sk['parts'][nm]['box']); M = R['parts'][k]; Rm = M[:3, :3]; t = M[:3, 3]
        o = (P - np.array([300.0, 0, 0]) - t) @ Rm; d = Rm.T @ np.array([1.0, 0, 0]); lo = np.array([b['x'][0], b['y'][0], b['z'][0]]); hi = np.array([b['x'][1], b['y'][1], b['z'][1]])
        with np.errstate(divide='ignore', invalid='ignore'): t1 = (lo - o) / d; t2 = (hi - o) / d
        tn = np.nanmax(np.minimum(t1, t2), axis=1); tf = np.nanmin(np.maximum(t1, t2), axis=1); out[k[:-2]] = float(((tn <= tf) & (tf > 0) & (tn < 299.0)).mean())
    if plate is not None: f = R['fist']['L']; out['plate'] = float((((P[:, 1] - f[1]) ** 2 + (P[:, 2] - f[2]) ** 2) <= plate ** 2).mean())
    return out
res = {}
for lid, v in JOBS:
    for b in BODIES:
        sk = skel(b); row = {}
        for mode in ('today', 'fore'):
            grip_modes.apply(mode); lift = solve.load_lift(lift_path(lid), v); tr = solve.solve_lift(sk, lift); gt = lift['implement']['type']; plate = 10.5 if gt in ('bar', 'bar_short') else None; fr = tr['frames']
            Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; ff = [checks.face_free(sk, R, plate) for R in Rs]; top = [i for i, f in enumerate(fr) if f['u'] >= 0.97]; w = min(top, key=lambda i: ff[i]) if top else None
            row[mode] = {'lockout_min': round(ff[w], 3) if top else None, 'hidden_by': {k: round(x, 3) for k, x in parts_hidden(sk, Rs[w], plate).items()} if top else None, 'forearm_deg_from_vertical': round(math.degrees(math.acos(abs(float((Rs[w]['joints']['wrist_L'] - Rs[w]['joints']['elbow_L'])[2] / np.linalg.norm(Rs[w]['joints']['wrist_L'] - Rs[w]['joints']['elbow_L']))))), 1) if top else None}
        grip_modes.apply('fore'); res[key(lid, v) + '_' + b] = row; print('%-12s %s | lockout face free old %.2f new %.2f | hidden by (new): %s' % (key(lid, v), b, row['today']['lockout_min'] or -1, row['fore']['lockout_min'] or -1, row['fore']['hidden_by']), flush=True)
json.dump(res, open(os.path.join(ENG, 'plan', 'runs', 'r5_face.json'), 'w'), default=float); print('R5FACE done')
