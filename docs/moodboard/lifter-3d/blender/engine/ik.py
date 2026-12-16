# engine/ik.py: STEP 3 of the lift engine. The arm in CLOSED FORM for fk.py's left arm (port of plan/proto_ik.py, numpy only, no scipy: the app can port it line by line). Not wired into the solver yet.
# Given: the shoulder slide (elev, prot), the fist goal F, the handle axis a (world unit vector the hand's x axis must lie on), the swivel phi (where the elbow hinge points, the ONE free number)
# and the wrist mode (hang 0: hand in line with the forearm as far as the handle allows .. hang 1: the hand hangs from the bar) -> every joint value of fk.py, exactly (fist error ~1e-12).
# Output of arm_ik(): dict(q=[flex, abd, rot, elbow, twist, elev, prot] (the shoulder answer nearest 'flex in -90..90'), alt=(flex, abd, rot) the other, equal shoulder answer, wrist=(flexion, deviation) deg,
#   E, W, S (elbow, wrist, shoulder joint, world px), reach (d / dmax), short (goal beyond the reach: the elbow is straight and the fist falls short), Rs, Rf, Rh (shoulder, forearm, hand rotation)).
# Order of the work: hand frame from the handle axis -> wrist point W = F - Rh GRIP -> elbow bend from |W - S| (law of cosines) -> the elbow sits on a circle round the line S-W, phi picks the point
# -> shoulder rotation from the upper-arm direction + the elbow hinge direction -> forearm rotation -> wrist angles = the hand relative to the forearm. The hand direction depends on the forearm, so a short loop (<= 8) settles it.
import math, os, sys
import numpy as np
import fk
GRIP = fk.GRIP_OLD
def unit(v): n = np.linalg.norm(v); return v / n if n > 1e-12 else v
def euler_both(R):
    """R = Ry(abd) Rx(-flex) Rz(rot): the two equal answers as (flex, abd, rot) deg: the one with flex in -90..90 and the other branch ((a + 180, 180 - b, c + 180) is the same rotation)"""
    a, b, c = fk.euler_zxy(R); d = math.degrees
    A = (-d(b), d(a), d(c)); w = lambda x: (x + 180.0) % 360.0 - 180.0
    B = (w(-(180.0 - d(b))), w(d(a) + 180.0), w(d(c) + 180.0))
    return A, B
def _elbow_law(u, v, e_min):
    """|u + Rx(-e) v|^2 = c0 + R cos(e - ph): the reach as a function of the elbow bend e, with the depth (y) terms of the rest bones (a skeleton may hold its elbow behind the shoulder).
    u.u + v.v + 2 u0 v0 + 2 (u1 v1 + u2 v2) cos e + 2 (u1 v2 - u2 v1) sin e. -> (c0, R, ph, dmax = the longest reach for e >= e_min). The bend of a distance d is e = ph + acos((d^2 - c0) / R)."""
    c0 = (u @ u) + (v @ v) + 2 * u[0] * v[0]; A = 2 * (u[1] * v[1] + u[2] * v[2]); B = 2 * (u[1] * v[2] - u[2] * v[1]); R = math.hypot(A, B); ph = math.atan2(B, A)
    return c0, R, ph, math.sqrt(c0 + R * math.cos(max(math.radians(e_min), ph) - ph))
def arm_ik(sk, F, a, phi, elev=0.0, prot=0.0, zh=None, hang=0.0, iters=8, e_min=0.0):
    """-> see the header. F fist goal (world), a handle axis (world), phi swivel (rad), elev / prot the scapula slide (px), zh = hand z axis given (instead of hang), hang 0..1, e_min = smallest elbow bend allowed (deg: the reach is shortened by it)"""
    J = sk['J']; S = J['shoulder_L'] + np.array([0.0, -prot, elev]); u = J['elbow_L'] - J['shoulder_L']; v = J['wrist_L'] - J['elbow_L']
    a = unit(np.asarray(a, float)); up = np.array([0.0, 0.0, 1.0])
    z = unit(up - (up @ a) * a) if zh is None else unit(zh - (zh @ a) * a)                     # first guess: the hand hangs straight down from the wrist
    c0, R_, ph_, dmax = _elbow_law(u, v, e_min)
    for it in range(iters):
        Rh = np.column_stack([a, np.cross(z, a), z]); W = F - Rh @ GRIP; n = W - S; d = float(np.linalg.norm(n)); short = d > dmax
        dd = min(d, dmax); ce = max(-1.0, min(1.0, (dd * dd - c0) / R_)); e = ph_ + math.acos(ce); n1 = n / d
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
    """an arm_ik result -> the fk body-term pose (both arms the same); branch = the other shoulder answer (r['alt'])"""
    q = r['q'].copy()
    if branch is not None: q[:3] = branch
    p = {'neck': {'flexion_extension': neck}}
    for s in 'LR':
        p['scapula_' + s] = {'elevation_depression': q[5], 'protraction_retraction': q[6]}
        p['shoulder_' + s] = {'flexion_extension': q[0], 'abduction_adduction': q[1], 'internal_external_rotation': q[2]}
        p['elbow_' + s] = {'flexion': q[3]}; p['forearm_twist_' + s] = {'pronation_supination': q[4]}
        p['wrist_' + s] = {'flexion_extension': r['wrist'][0], 'radial_ulnar_deviation': r['wrist'][1]}
    return p

# ---------------------------------------------------------------- the same arm for many swivel values at once (the table of the path search: 72 values per sample). Same maths as arm_ik, arrays of shape (K, ...).
def _unit_b(v): n = np.linalg.norm(v, axis=-1, keepdims=True); return v / np.where(n > 1e-12, n, 1.0)
def _rx_b(a):
    c, s = np.cos(a), np.sin(a); R = np.zeros(a.shape + (3, 3)); R[..., 0, 0] = 1; R[..., 1, 1] = c; R[..., 1, 2] = -s; R[..., 2, 1] = s; R[..., 2, 2] = c; return R
def arm_ik_batch(sk, F, a, phis, elev=0.0, prot=0.0, hang=0.0, iters=8, e_min=0.0):
    """arm_ik for K swivel values phis (rad) at once -> dict of arrays: q (K,7), alt (K,3), wrist (K,2), E, W (K,3), reach (K), short (K) bool, Rs, Rf, Rfb (forearm block: half the twist), Rh (K,3,3)"""
    J = sk['J']; S = J['shoulder_L'] + np.array([0.0, -prot, elev]); u = J['elbow_L'] - J['shoulder_L']; v = J['wrist_L'] - J['elbow_L']; K = len(phis); phis = np.asarray(phis, float)
    a = unit(np.asarray(a, float)); up = np.array([0.0, 0.0, 1.0]); zg = unit(up - (up @ a) * a); z = np.tile(zg, (K, 1)); x = np.array([1.0, 0.0, 0.0])
    c0, R_, ph_, dmax = _elbow_law(u, v, e_min); cph, sph = np.cos(phis), np.sin(phis)
    for it in range(iters):
        Rh = np.stack([np.tile(a, (K, 1)), np.cross(z, a), z], axis=2); W = F - Rh @ GRIP; n = W - S; d = np.linalg.norm(n, axis=1); short = d > dmax
        dd = np.minimum(d, dmax); e = ph_ + np.arccos(np.clip((dd * dd - c0) / R_, -1.0, 1.0)); n1 = n / d[:, None]
        w = u + _rx_b(-e) @ v; l1 = _unit_b(w); l2 = _unit_b(x - (l1 @ x)[:, None] * l1); l3 = np.cross(l1, l2)
        b1 = x - (n1 @ x)[:, None] * n1; small = np.linalg.norm(b1, axis=1) < 1e-6
        if small.any(): b1[small] = (np.array([0.0, 1.0, 0.0]) - n1[small][:, 1:2] * n1[small])
        b1 = _unit_b(b1); b2 = np.cross(n1, b1); k = cph[:, None] * b1 + sph[:, None] * b2
        Rs = np.stack([n1, k, np.cross(n1, k)], axis=2) @ np.stack([l1, l2, l3], axis=2).transpose(0, 2, 1)
        Rf = Rs @ _rx_b(-e); zf = Rf[:, :, 2]
        if it == iters - 1: break
        zs = _unit_b(zf - (zf @ a)[:, None] * a); z2 = _unit_b((1 - hang) * zs + hang * zg)
        if float(np.abs(z2 - z).max()) < 1e-4: break
        z = z2
    Rl = np.einsum('kji,kjl->kil', Rf, Rh)                                          # Rf^T Rh = Rz(roll) Ry(dev) Rx(flexion)
    dev = -np.arcsin(np.clip(Rl[:, 2, 0], -1.0, 1.0)); roll = np.arctan2(Rl[:, 1, 0], Rl[:, 0, 0]); wf = np.arctan2(Rl[:, 2, 1], Rl[:, 2, 2]); p = (fk.ROLL0 - np.degrees(roll) + 180.0) % 360.0 - 180.0
    b = np.arcsin(np.clip(-Rs[:, 1, 2], -1.0, 1.0)); gim = np.abs(Rs[:, 1, 2]) > 0.99999
    aa = np.where(gim, np.arctan2(-Rs[:, 2, 0], Rs[:, 0, 0]), np.arctan2(Rs[:, 0, 2], Rs[:, 2, 2])); cc = np.where(gim, 0.0, np.arctan2(Rs[:, 1, 0], Rs[:, 1, 1]))
    A = np.stack([-np.degrees(b), np.degrees(aa), np.degrees(cc)], axis=1); w180 = lambda t: (t + 180.0) % 360.0 - 180.0
    B = np.stack([w180(-(180.0 - np.degrees(b))), w180(np.degrees(aa) + 180.0), w180(np.degrees(cc) + 180.0)], axis=1)
    q = np.zeros((K, 7)); q[:, :3] = A; q[:, 3] = np.degrees(e); q[:, 4] = p; q[:, 5] = elev; q[:, 6] = prot
    bone = v / np.linalg.norm(v); ang = +np.radians(p) / 2.0; Kx = np.array([[0, -bone[2], bone[1]], [bone[2], 0, -bone[0]], [-bone[1], bone[0], 0]])                  # Rodrigues about the (rest) bone axis
    Rax = np.eye(3) + np.sin(ang)[:, None, None] * Kx + (1 - np.cos(ang))[:, None, None] * (Kx @ Kx); Rfb = Rf @ Rax
    return {'q': q, 'alt': B, 'wrist': np.stack([np.degrees(wf), np.degrees(dev)], axis=1), 'E': S + Rs @ u, 'W': W, 'S': S, 'reach': d / dmax, 'short': short, 'Rs': Rs, 'Rf': Rf, 'Rfb': Rfb, 'Rh': Rh}
def batch_entry(B, j):
    """one swivel value of arm_ik_batch as the dict arm_ik returns (plus Rfb)"""
    return {'q': B['q'][j], 'alt': tuple(B['alt'][j]), 'wrist': (float(B['wrist'][j][0]), float(B['wrist'][j][1])), 'E': B['E'][j], 'W': B['W'][j], 'S': B['S'], 'reach': float(B['reach'][j]), 'short': bool(B['short'][j]), 'Rs': B['Rs'][j], 'Rf': B['Rf'][j], 'Rfb': B['Rfb'][j], 'Rh': B['Rh'][j]}
