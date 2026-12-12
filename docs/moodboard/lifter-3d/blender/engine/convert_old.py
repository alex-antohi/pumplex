# engine/convert_old.py: maps the OLD rig's pose values (moves.json keys: up, el, wr, lift, head; gen_moves.py / animate.py) into BODY-TERM poses for fk.py.
#   old upper_X rotation ZXY [rx, ry, rz] (R = Ry(ry) Rx(rx) Rz(rz)):  shoulder flexion = -rx (rx negative = arm forward), abduction = ry, internal rotation = rz
#   old fore_X rx = el (negative = bent)                              :  elbow flexion = -el
#   old hand_X rotation XYZ [rx, 0, rz]                                :  wrist flexion = rx; forearm twist p = ROLL0 - rz = -90 - rz (rz 0 = overhand = p -90, rz -90 = thumb forward = 0, rz +-180 = underhand = +90)
#   old shoulder_X.location.z += lift                                  :  scapula elevation = lift (px)
#   old M04_head rotation x = head                                     :  neck flexion = head (negative = look up / back)
# The old moves give the LEFT arm; the RIGHT arm is animate.py's mirror() (ry, rz change sign): in body terms that is the SAME numbers (the engine mirrors by itself).
import json, os
from fk import ROLL0
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(HERE)

def mirror(p):          # as animate.py
    return {'up': [p['up'][0], -p['up'][1], -p['up'][2]], 'el': p['el'], 'wr': [p['wr'][0], -p['wr'][1]], 'lift': p['lift'], 'head': p['head']}
def arm_to_body(k, side):
    """one arm's old values (k as given for THAT arm: R already mirrored) -> body-term joints of that side. R values are un-mirrored back (mirror is its own inverse)"""
    if side == 'R': k = mirror(k)
    rx, ry_, rz_ = k['up']
    return {'scapula_' + side: {'elevation_depression': k['lift']},
            'shoulder_' + side: {'flexion_extension': -rx, 'abduction_adduction': ry_, 'internal_external_rotation': rz_},
            'elbow_' + side: {'flexion': -k['el']},
            'forearm_twist_' + side: {'pronation_supination': ROLL0 - k['wr'][1]},
            'wrist_' + side: {'flexion_extension': k['wr'][0], 'radial_ulnar_deviation': 0.0}}
def key_to_pose(k, mirror_right=True):
    """one old key (left arm values) -> body-term pose for both arms + neck. mirror_right False: the right arm uses k['R'] (an old-format dict) instead."""
    kr = mirror(k) if mirror_right else k['R']
    pose = {}; pose.update(arm_to_body(k, 'L')); pose.update(arm_to_body(kr, 'R'))
    pose['neck'] = {'flexion_extension': k.get('head', 0.0)}
    return pose
def load_moves(path=None):
    return json.load(open(path or os.path.join(BLD, 'moves.json')))
def move_to_poses(move):
    """all keys of an old move -> [(t, pose)]"""
    return [(k['t'], key_to_pose(k, move.get('mirror', True))) for k in move['keys']]
