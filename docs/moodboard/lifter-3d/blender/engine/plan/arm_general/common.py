# plan/arm_general/common.py: scratch helpers of round 6. Imports a SNAPSHOT of the engine (plan/arm_general/eng/, copied 2026-12-11) read-only; numpy only, no Blender.
import sys, os, json, math
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); ENG = os.path.join(HERE, 'eng'); sys.path.insert(0, ENG)
import numpy as np
import fk, ik, rep, solve, checks
BODIES = ['M04', 'F00', 'M44', 'M00', 'F44']
JOBS = [('press_bar', None), ('press_db', None), ('upright', 'safe'), ('upright', 'ref'), ('curl_bar', None), ('curl_db', None), ('hammer', None), ('raise', None), ('front_raise', None), ('shrug', None)]
IDX = solve.IDX
_sk = {}
def skel(b):
    if b not in _sk: _sk[b] = fk.load_skeleton(os.path.join(HERE, '..', '..', 'skeletons', b + '.json'))
    return _sk[b]
def key(l, v): return l + ('_' + v if v else '')
def geo(Ra, Rb): return math.degrees(math.acos(max(-1.0, min(1.0, (np.trace(Ra.T @ Rb) - 1) / 2))))
def metrics(sk, Rs):
    """Euler-free step numbers of a looped track (tests/common.step_metrics): turn, fist step, jump"""
    n = len(Rs); parts = ('upper_arm_L', 'forearm_L', 'hand_L'); turn = {k: [geo(Rs[i]['parts'][k][:3, :3], Rs[(i + 1) % n]['parts'][k][:3, :3]) for i in range(n)] for k in parts}
    fist = [float(np.linalg.norm(Rs[(i + 1) % n]['fist']['L'] - Rs[i]['fist']['L'])) for i in range(n)]; ps = [sum(turn[k][i] for k in parts) for i in range(n)]; pk = max(ps) or 1.0
    return {'turn': max(max(v) for v in turn.values()), 'fist': max(fist), 'jump': max(abs(ps[(i + 1) % n] - ps[i]) for i in range(n)) / pk}
def rest_gap(sk, R, gtype, part):
    """gear against a REST part box (legs / pelvis / belly do not move in the chest-frame arm solve); sided parts: both sides"""
    b = sk['parts'][part].get('mesh_box', sk['parts'][part]['box']); lo = np.array([b['x'][0], b['y'][0], b['z'][0]]); hi = np.array([b['x'][1], b['y'][1], b['z'][1]]); best = 1e9
    for pts, rad in checks.gear_samples(R, gtype):
        for sgn in ((1, -1) if sk['parts'][part]['sides'] == 2 else (1,)):
            P = pts * np.array([sgn, 1, 1]); d = np.maximum(np.maximum(lo - P, P - hi), 0.0); o = np.linalg.norm(d, axis=1); ins = np.all((P > lo) & (P < hi), axis=1)
            if ins.any(): o[ins] = -np.min(np.minimum(P[ins] - lo, hi - P[ins]), axis=1)
            best = min(best, float((o - rad).min()))
    return best
