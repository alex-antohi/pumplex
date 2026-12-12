# exp3b: side view at lockout: which part of the head side the left arm boxes hide (M04), row by row; and what frees the face
import sys, os, math
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from planlib import *
from proto_ik import arm_ik, pose_of, unit
import proto_rep as pr
import exp3_press as e3
sk = fk.load_skeleton('M04'); hb = sk['parts']['head']['mesh_box']
def rows(R, label):
    out = []
    for z in np.arange(hb['z'][0] + 2.5, hb['z'][1] - 2.0, 4.0):
        free = []
        for y in np.arange(hb['y'][0] + 0.5, hb['y'][1], 1.0):
            P = (R['parts']['head'] @ np.array([hb['x'][0], y, z, 1.0]))[:3]; hid = False
            for k in ('upper_arm_L', 'forearm_L', 'hand_L', 'shoulder_cap_L'):
                b = sk['parts'][k[:-2]]['mesh_box']; M = R['parts'][k]; o = M[:3, :3].T @ (P - np.array([300.0, 0, 0]) - M[:3, 3]); d = M[:3, :3].T @ np.array([1.0, 0, 0]); lo = np.array([b['x'][0], b['y'][0], b['z'][0]]); hi = np.array([b['x'][1], b['y'][1], b['z'][1]])
                with np.errstate(divide='ignore', invalid='ignore'): t1 = (lo - o) / d; t2 = (hi - o) / d
                tn = np.nanmax(np.minimum(t1, t2)); tf = np.nanmin(np.maximum(t1, t2)); hid |= bool(tn <= tf and tf > 0 and tn < 299)
            free.append('.' if not hid else '#')
        out.append('z %5.1f  %s' % (z, ''.join(free)))
    print(label, ' (left = face front y %.0f, right = back of the head y %.0f; # = hidden by the near arm)' % (hb['y'][0], hb['y'][1])); print('\n'.join('      ' + o for o in reversed(out)))
def lock(y_lock, prot, neck, elbow_reach=0.997, phi=None, width=1.25):
    S = sk['J']['shoulder_L'] + np.array([0, -prot, 6.0]); reach = elbow_reach * 42.5; x = -width / 2 * 69; yl = S[1] + y_lock; z = S[2] + math.sqrt(reach ** 2 - (x - 1.5 - S[0]) ** 2 - y_lock ** 2); best = None
    for ph in np.linspace(-math.pi, math.pi, 144, endpoint=False):
        r = arm_ik(sk, np.array([x, yl, z]), np.array([1.0, 0, 0]), ph, 6.0, prot); lc, br = pr.limit_cost(r, (12, 20), (-100, 100)); r['branch'] = br
        c = lc * 50 + (r['E'][1] - (S[1] + (phi if phi is not None else 0.0))) ** 2 + 0.2 * (r['E'][0] + 44) ** 2
        if best is None or c < best[0]: best = (c, r)
    r = best[1]; R = fk.fk(sk, pose_of(r, neck, r['branch']), limits='off')
    return r, R
for (yl, prot, neck, ey, rr) in [(1, 0, 0, 0, 0.997), (3, -3, 0, 0, 0.997), (3, -3, 8, 0, 0.997), (3, -3, 8, 3, 0.9995), (3, -3, 12, 3, 0.9995), (5, -3, 15, 4, 0.9995)]:
    r, R = lock(yl, prot, neck, rr, ey); f = unit(r['W'] - r['E'])
    rows(R, 'lockout: bar %+d px behind the shoulder joint, blade %d px back, head %d deg forward, elbow bend %.0f: elbow y %.1f, face free %.0f %% (arm only)' % (yl, -prot, neck, r['q'][3], r['E'][1], 100 * pr.face_visible(sk, R)))
