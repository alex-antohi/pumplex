# engine/grip_modes.py (round 5 G5, updated G3): the three looks of the grip page, switched in memory. Since G3 the ENGINE DEFAULT is the new forearm (fk.forearm_twist_share (-t/2, -t/2), ik Rfb about the bone by +q4/2) and the turned hand (HAND_TURN 90):
#   today = the OLD drawing and the OLD forearm sign (HAND_TURN 0, forearm turned against the hand)    hand = HAND_TURN 90, old forearm sign    fore = the engine default (what the page shows as HAND + FOREARM)
import numpy as np
import fk, ik
_new_share, _new_batch = fk.forearm_twist_share, ik.arm_ik_batch
def _old_batch(sk, F, a, phis, *ar, **kw):
    B = _new_batch(sk, F, a, phis, *ar, **kw); v = sk['J']['wrist_L'] - sk['J']['elbow_L']; bone = v / np.linalg.norm(v); ang = -np.radians(B['q'][:, 4]) / 2.0
    Kx = np.array([[0, -bone[2], bone[1]], [bone[2], 0, -bone[0]], [-bone[1], bone[0], 0]]); Rax = np.eye(3) + np.sin(ang)[:, None, None] * Kx + (1 - np.cos(ang))[:, None, None] * (Kx @ Kx); B['Rfb'] = B['Rf'] @ Rax; return B
def apply(mode):
    fk.forearm_twist_share = _new_share; ik.arm_ik_batch = _new_batch; fk.HAND_TURN = 0.0 if mode == 'today' else 90.0
    if mode != 'fore': fk.forearm_twist_share = lambda t: (t / 2.0, t / 2.0); ik.arm_ik_batch = _old_batch
