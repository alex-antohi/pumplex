# plan/load_balance/lblib.py: shared helpers of the round 4 (load balance) prototypes. numpy only; the engine files are read, never changed.
import sys, os, json, math, copy
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); ENG = os.path.dirname(os.path.dirname(HERE))
if ENG not in sys.path: sys.path.insert(0, ENG)
import numpy as np
import fk, solve
BODIES = ['M04', 'F00', 'M44', 'M00', 'F44']
JOBS = [('press_bar', None), ('press_db', None), ('curl_bar', None), ('curl_db', None), ('hammer', None), ('raise', None), ('front_raise', None), ('upright', 'safe'), ('upright', 'ref'), ('shrug', None)]
CACHE = os.path.join(HERE, 'cache')
def key(lid, v): return lid + ('_' + v if v else '')
_sk = {}
def skel(b):
    if b not in _sk: _sk[b] = fk.load_skeleton(b)
    return _sk[b]
def dims(sk):
    """the numbers of the body the balance needs (y: + = back, face = -y; z up)"""
    J = sk['J']; sh = sk['parts']['shoe'].get('mesh_box', sk['parts']['shoe']['box']); toe, heel = float(sh['y'][0]), float(sh['y'][1]); R0 = fk.fk(sk, {}, limits='off')
    return {'toe': toe, 'heel': heel, 'mid': (toe + heel) / 2, 'foot': heel - toe, 'ankle_y': float(J['ankle_L'][1]), 'ankle_z': float(J['ankle_L'][2]), 'hip_y': float(J['pelvis'][1]), 'hip_z': float(J['pelvis'][2]),
            'belt_z': float(J['j_belt'][2]), 'chest_z': float(J['j_chest'][2]), 'sh_y': float(J['shoulder_L'][1]), 'sh_z': float(J['shoulder_L'][2]), 'top_z': float(sk['LM']['head_top'][2]), 'floor_z': float(sh['z'][0]),
            'com_y': float(R0['com'][1]), 'com_z': float(R0['com'][2]), 'knee_z': float(J['knee_L'][2]), 'knee_y': float(J['knee_L'][1])}
def raw_track(lid, v, b):
    """the arm solve only (no press_lean, no balance), cached"""
    p = os.path.join(CACHE, '%s_%s.json' % (key(lid, v), b))
    if os.path.exists(p): return json.load(open(p))
    sk = skel(b); lift = solve.load_lift(os.path.join(solve.LIFTS_DIR, lid + '.json'), v)
    tr = solve._solve_lift(sk, lift); solve.normalise_branch(sk, tr)
    ri = tr.get('route_info') or {}
    out = {'lift': lid, 'variant': v, 'body': b, 'itype': lift['implement']['type'], 'frames': tr['frames'], 'report': tr['report'], 'route_info': {k: (x.tolist() if hasattr(x, 'tolist') else x) for k, x in ri.items()}}
    json.dump(out, open(p, 'w'), default=lambda o: o.tolist() if hasattr(o, 'tolist') else float(o)); return json.load(open(p))
def body_pose(frame, theta=0.0, belt=0.0, chest=0.0, knee=0.0, sk=None):
    """arm pose of the frame + a body posture: theta = whole-body lean about the ankle line (deg, + forward), belt / chest = spine flexion (deg, + forward), knee = knee soften (deg; hips and ankles take it so the shoes stay flat and the trunk upright)"""
    f = dict(frame); f['lean'] = None; f['spine'] = None; p = solve.track_pose(f)
    if belt or chest: p['j_belt'] = {'flexion_extension': belt}; p['j_chest'] = {'flexion_extension': chest}
    if theta or knee:
        t = solve.lean_of(sk, theta); p['pelvis'] = {'translate_x': t[0], 'translate_y': t[1], 'translate_z': t[2], 'flexion_extension': theta}
        for s_ in 'LR': p['ankle_' + s_] = {'dorsiflexion_plantarflexion': theta}
    return p
def sys_com(R, share_total):
    load = (R['fist']['L'] + R['fist']['R']) / 2; return (R['com'] + share_total * load) / (1 + share_total)
