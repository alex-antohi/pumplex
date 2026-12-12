# Round 5 G1: fk parts['hand_s'] = the hand mesh turned +90 deg about the forearm at the wrist, with fk 'hand_frame' (the hand the solver means) and 'palm' outputs. On 5 bodies x the real tracks of press_bar, curl_bar, hammer, raise, front_raise (24 frames):
# joints, fist, grip_axis, hand_frame and every other part byte-equal to HAND_TURN = 0; hand part = hand_frame @ turn about the wrist (< 1e-9); the DRAWN palm (hand part x mesh palm local +x) = palm and the DRAWN thumb edge (mesh local -y) = grip_axis, both hands (< 1e-9);
# palm unit and perpendicular to grip_axis; at rest the L / R palms are mirrors; centre of mass change reported (px).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve
bad = 0; out = {}
for b in BODIES:
    sk = skel(b); r0 = fk.fk(sk, {}, limits='off'); mirror = float(np.abs(r0['palm']['R'] - fk.S @ r0['palm']['L']).max()); worst = dict(same=0.0, turn=0.0, palm=0.0, thumb=0.0, perp=0.0, unit=0.0, com=0.0); n = 0
    for lid in ('press_bar', 'curl_bar', 'hammer', 'raise', 'front_raise'):
        tr = solve.solve_lift(sk, lift_path(lid), None)
        for f in tr['frames']:
            p = solve.track_pose(f); fk.HAND_TURN = 0.0; A = fk.fk(sk, p, limits='off'); fk.HAND_TURN = 90.0; B = fk.fk(sk, p, limits='off'); n += 1
            d = 0.0
            for k in A['joints']: d = max(d, float(np.abs(A['joints'][k] - B['joints'][k]).max()))
            for s in 'LR': d = max(d, float(np.abs(A['fist'][s] - B['fist'][s]).max()), float(np.abs(A['grip_axis'][s] - B['grip_axis'][s]).max()), float(np.abs(A['hand_frame'][s] - B['hand_frame'][s]).max()), float(np.abs(A['palm'][s] - B['palm'][s]).max()))
            for k in A['parts']:
                if not k.startswith('hand_'): d = max(d, float(np.abs(A['parts'][k] - B['parts'][k]).max()))
            worst['same'] = max(worst['same'], d); worst['com'] = max(worst['com'], float(np.linalg.norm(A['com'] - B['com'])))
            for s in 'LR':
                Hm = B['parts']['hand_' + s]; Hf = B['hand_frame'][s]; C = fk.rz(math.radians(90.0)); C = C if s == 'L' else fk.S @ C @ fk.S; T = fk.piv(C, sk['J']['wrist_' + s])
                worst['turn'] = max(worst['turn'], float(np.abs(Hm - Hf @ T).max())); mp = np.array([1.0, 0, 0]) if s == 'L' else fk.S @ np.array([1.0, 0, 0]); mt = np.array([0, -1.0, 0])
                worst['palm'] = max(worst['palm'], float(np.abs(Hm[:3, :3] @ mp - B['palm'][s]).max())); worst['thumb'] = max(worst['thumb'], float(np.abs(Hm[:3, :3] @ mt - B['grip_axis'][s]).max()))
                worst['perp'] = max(worst['perp'], abs(float(B['palm'][s] @ B['grip_axis'][s]))); worst['unit'] = max(worst['unit'], abs(float(np.linalg.norm(B['palm'][s])) - 1.0))
    fk.HAND_TURN = 90.0; ok = worst['same'] == 0.0 and worst['turn'] < 1e-9 and worst['palm'] < 1e-9 and worst['thumb'] < 1e-9 and worst['perp'] < 1e-9 and worst['unit'] < 1e-9 and mirror < 1e-12; bad += 0 if ok else 1; out[b] = dict(worst, mirror=mirror)
    print('%s %s | %d poses | others byte-equal (max diff %.0e) | hand = frame x turn %.0e | drawn palm = palm %.0e, drawn thumb = axis %.0e | palm unit %.0e perp %.0e | rest L/R mirror %.0e | COM moves up to %.3f px' % ('PASS' if ok else 'FAIL', b, n, worst['same'], worst['turn'], worst['palm'], worst['thumb'], worst['unit'], worst['perp'], mirror, worst['com']), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'r5g1.json'), 'w'), default=float); print('R5G1', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
