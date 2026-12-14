# engine/tests/common.py: shared helpers of the step tests (numbers only, no bpy meshes). Run a test with: blender -b -P engine/tests/stepN.py
import sys, os, json, time, math
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); ENG = os.path.dirname(HERE)
if ENG not in sys.path: sys.path.insert(0, ENG)
import numpy as np
import fk
BODIES = ['M04', 'F00', 'M44', 'M00', 'F44']
# round 6 A7: lifts whose posture or leg checks fail with the new arm tracks; the failures are LISTED (A9 decides) and do not fail the posture-layer tests until then. curl_bar: lockout_spine (3 bodies); front_raise: thoracic_step + lockout_spine (5 bodies, DIAGNOSIS risk 4); press F00 (legs lower_body_moves_less) and press_db M00 / F44 (load_balance: lockout stack 2.2 to 3.0 > 2.0): the light default weight, DIAGNOSIS section 7
KNOWN_POSTURE = {}          # round 6 fix round: the posture and leg failures of A9 are fixed by general rules (face-clearance fade of the layback, hip share 0.85); nothing is listed any more
KNOWN_STACK = {}          # empty since the lockout stack rule (K2 / K3): stack <= 1.2 on every press
JOBS = [('press_bar', None), ('press_db', None), ('upright', None), ('curl_bar', None), ('curl_db', None), ('hammer', None), ('raise', None), ('front_raise', None), ('shrug', None)]
IDX = ['flex', 'abd', 'rot', 'elbow', 'twist', 'elev', 'prot']
def key(lid, v): return lid + ('_' + v if v else '')
def lift_path(lid): return os.path.join(ENG, 'lifts', lid + '.json')
_sk = {}
def skel(b):
    if b not in _sk: _sk[b] = fk.load_skeleton(b)
    return _sk[b]
def geo(Ra, Rb): return math.degrees(math.acos(max(-1.0, min(1.0, (np.trace(Ra.T @ Rb) - 1) / 2))))
def step_metrics(sk, frames, pose_fn):
    """Euler-free step numbers of a looped track: biggest world turn of upper arm / forearm / hand (deg), fist step (px), elbow step, forearm twist step, speed jump on block turns"""
    n = len(frames); Rs = [fk.fk(sk, pose_fn(f), limits='off') for f in frames]
    parts = ('upper_arm_L', 'forearm_L', 'hand_L'); turn = {k: [geo(Rs[i]['parts'][k][:3, :3], Rs[(i + 1) % n]['parts'][k][:3, :3]) for i in range(n)] for k in parts}
    fist = [float(np.linalg.norm(Rs[(i + 1) % n]['fist']['L'] - Rs[i]['fist']['L'])) for i in range(n)]
    q = [[f['q'][k] for k in IDX] for f in frames]
    el = max(abs(q[(i + 1) % n][3] - q[i][3]) for i in range(n)); tw = max(abs(q[(i + 1) % n][4] - q[i][4]) for i in range(n))
    ps = [sum(turn[k][i] for k in parts) for i in range(n)]; pk = max(ps) or 1.0; jump = max(abs(ps[(i + 1) % n] - ps[i]) for i in range(n)) / pk
    return {'turn_max': round(max(max(v) for v in turn.values()), 1), 'fist_step': round(max(fist), 2), 'elbow_step': round(el, 1), 'twist_step': round(tw, 1), 'jump': round(jump, 2)}
