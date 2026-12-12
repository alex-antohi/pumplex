# plan/grip/twist_dir.py: arm hanging at rest, only the forearm twist p set. Which way do the forearm BLOCK and the HAND turn about the vertical (deg about world +Z, seen from above, + = counter-clockwise)?
import sys, os, math, numpy as np
E = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); sys.path.insert(0, E)
import fk
sk = fk.load_skeleton('M04')
def ang(R): return math.degrees(math.atan2(R[1, 0], R[0, 0]))
print('bone (wrist - elbow)', sk['J']['wrist_L'] - sk['J']['elbow_L'])
for p in (-80, -40, 0, 40, 85):
    R = fk.fk(sk, {'forearm_twist_L': {'pronation_supination': p}, 'forearm_twist_R': {'pronation_supination': p}}, limits='off')
    f = R['parts']['forearm_L'][:3, :3]; h = R['parts']['hand_L'][:3, :3]; fr = R['parts']['forearm_R'][:3, :3]; hr = R['parts']['hand_R'][:3, :3]
    print('p %+4d : L forearm block %+6.1f  L hand %+7.1f (hand - ROLL0: %+6.1f) | R forearm %+6.1f  R hand %+7.1f | drawn L thumb edge (mesh -y) -> %s, solver thumb axis -> %s' % (p, ang(f), ang(h), ang(h) + 90, ang(fr), ang(hr), np.round(h @ [0, -1, 0], 2), np.round(h @ [1, 0, 0], 2)))
