# engine/plan/proto_ik.py: PROTOTYPE (planning only, not part of the engine). Closed-form arm solve for fk.py's left arm.
# Given: the shoulder slide (elev, prot), the fist goal F, the handle axis a (world unit vector the hand's x axis must lie on), the swivel phi (where the elbow hinge points, the ONE free number)
# and the wrist mode ('straight': hand in line with the forearm as far as the handle allows; or a hand z axis given) -> every joint value of fk.py, exactly (fist error ~1e-9).
import math, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import numpy as np
import fk
GRIP = fk.GRIP_OLD
def unit(v): n = np.linalg.norm(v); return v / n if n > 1e-12 else v
def euler_both(R):
    """R = Ry(abd) Rx(-flex) Rz(rot): the two equal answers (flex in -90..90, and the other branch)"""
    a, b, c = fk.euler_zxy(R); d = math.degrees
    A = (-d(b), d(a), d(c)); w = lambda x: (x + 180.0) % 360.0 - 180.0
    B = (w(-(180.0 - d(b))), w(d(a) + 180.0), w(d(c) + 180.0))          # (a + 180, 180 - b, c + 180) is the same rotation
    return A, B                                                           # each (flex, abd, rot)
def arm_ik(sk, F, a, phi, elev=0.0, prot=0.0, zh=None, hang=0.0, iters=8, e_min=0.0):
    """-> dict(q=[flex, abd, rot, elbow, twist, elev, prot], wrist=(flexion, deviation), E, W, S, reach (d / dmax), R_s, alt=(flex, abd, rot) other branch)"""
    J = sk['J']; S = J['shoulder_L'] + np.array([0.0, -prot, elev]); u = J['elbow_L'] - J['shoulder_L']; v = J['wrist_L'] - J['elbow_L']
    a = unit(np.asarray(a, float)); up = np.array([0.0, 0.0, 1.0])
    z = unit(up - (up @ a) * a) if zh is None else unit(zh - (zh @ a) * a)                     # first guess: the hand hangs straight down from the wrist
    c0 = (u @ u) + (v @ v) + 2 * u[0] * v[0]; c1 = 2 * u[2] * v[2]; dmax = math.sqrt(c0 + c1 * math.cos(math.radians(e_min)))
    for it in range(iters):
        Rh = np.column_stack([a, np.cross(z, a), z]); W = F - Rh @ GRIP; n = W - S; d = float(np.linalg.norm(n)); short = d > dmax
        dd = min(d, dmax); ce = max(-1.0, min(1.0, (dd * dd - c0) / c1)); e = math.acos(ce); n1 = n / d
        w = u + fk.rx(-e) @ v; l1 = unit(w); x = np.array([1.0, 0, 0]); l2 = unit(x - (x @ l1) * l1); l3 = np.cross(l1, l2)
        b1 = x - (x @ n1) * n1
        if np.linalg.norm(b1) < 1e-6: b1 = np.array([0.0, 1.0, 0.0]) - n1[1] * n1
        b1 = unit(b1); b2 = np.cross(n1, b1); k = math.cos(phi) * b1 + math.sin(phi) * b2
        Rs = np.column_stack([n1, k, np.cross(n1, k)]) @ np.column_stack([l1, l2, l3]).T
        Rf = Rs @ fk.rx(-e); zf = Rf[:, 2]
        if zh is not None or it == iters - 1: break
        zs = unit(zf - (zf @ a) * a); zg = unit(up - (up @ a) * a); z2 = unit((1 - hang) * zs + hang * zg)          # straight wrist (hang 0) .. hand hanging from the bar (hang 1)
        if float(np.linalg.norm(z2 - z)) < 1e-4: break
        z = z2
    Rl = Rf.T @ Rh                                # = Rz(roll) Ry(dev) Rx(flexion)
    dev = -math.asin(max(-1.0, min(1.0, Rl[2, 0]))); roll = math.atan2(Rl[1, 0], Rl[0, 0]); wf = math.atan2(Rl[2, 1], Rl[2, 2])
    p = (fk.ROLL0 - math.degrees(roll) + 180.0) % 360.0 - 180.0
    A, B = euler_both(Rs)
    return {'q': np.array([A[0], A[1], A[2], math.degrees(e), p, elev, prot]), 'alt': B, 'wrist': (math.degrees(wf), math.degrees(dev)), 'E': S + Rs @ u, 'W': W, 'S': S, 'reach': d / dmax, 'short': short, 'Rs': Rs, 'Rf': Rf, 'Rh': Rh}
def pose_of(r, neck=0.0, branch=None):
    q = r['q'].copy()
    if branch is not None: q[:3] = branch
    p = {'neck': {'flexion_extension': neck}}
    for s in 'LR':
        p['scapula_' + s] = {'elevation_depression': q[5], 'protraction_retraction': q[6]}
        p['shoulder_' + s] = {'flexion_extension': q[0], 'abduction_adduction': q[1], 'internal_external_rotation': q[2]}
        p['elbow_' + s] = {'flexion': q[3]}; p['forearm_twist_' + s] = {'pronation_supination': q[4]}
        p['wrist_' + s] = {'flexion_extension': r['wrist'][0], 'radial_ulnar_deviation': r['wrist'][1]}
    return p
if __name__ == '__main__':
    import sys, time, random
    sk = fk.load_skeleton('M04'); random.seed(3); worst = [0, 0, 0]; n = 0; t0 = time.time()
    for _ in range(400):
        F = np.array([-random.uniform(28, 50), random.uniform(-22, 6), random.uniform(-85, 2)]); phi = random.uniform(-math.pi, math.pi); el = random.uniform(-2, 6); pr = random.uniform(-3, 3)
        a = np.array([random.choice([1.0, -1.0]), 0, 0]) if random.random() < 0.7 else unit(np.array([random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1)]))
        r = arm_ik(sk, F, a, phi, el, pr, hang=random.choice([0.0, 0.5, 1.0]))
        if r['short']: continue
        for br in (None, r['alt']):
            R = fk.fk(sk, pose_of(r, branch=br), limits='off'); n += 1
            worst[0] = max(worst[0], float(np.linalg.norm(R['fist']['L'] - F))); worst[1] = max(worst[1], math.degrees(math.acos(min(1.0, float(R['grip_axis']['L'] @ a))))); worst[2] = max(worst[2], float(np.linalg.norm(R['joints']['elbow_L'] - r['E'])))
    dt = time.time() - t0
    print('arm_ik against fk.fk: %d poses, worst fist error %.2e px, worst handle axis error %.2e deg, worst elbow error %.2e px' % (n, worst[0], worst[1], worst[2]))
    t0 = time.time()
    for _ in range(2000): arm_ik(sk, np.array([-43.0, -16, -20]), np.array([1.0, 0, 0]), 0.3, 3, 0)
    print('arm_ik: %.3f ms per call (fk.fk: about 0.9 ms)' % ((time.time() - t0) / 2000 * 1e3))
