"""What the outline tests share (rule 20): the side outline of a finished body, placed on method 1's heights."""
import json
import os

import numpy as np

from .common import cubes

HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'm1_outline.json'), encoding='utf-8') as fh:
    M1 = json.load(fh)
with open(os.path.join(HERE, 'm1_side_picture.json'), encoding='utf-8') as fh:
    PICTURE = json.load(fh)
with open(os.path.join(HERE, 'm1_trunk_arms.json'), encoding='utf-8') as fh:
    SHOULDER = {k: v['shoulder'] for k, v in json.load(fh)['sizes'].items()}
KNEE_M1, TOP_M1 = 38, 100
# the joints and their height on method 1 (cubes above the floor); the shoulder joint's is by body
JOINTS = (('ankle_L', 18.5), ('knee_L', 37.5), ('hip_L', 56.5), ('j_belt', 74.5), ('j_chest', 85.0), ('shoulder_L', None), ('neck', 107.5))


def place(b, h, shoulder_m1):
    """the row of the finished body at method 1's height h"""
    pairs = [(m1 if m1 is not None else shoulder_m1, b['joints'][n][2] + 142) for n, m1 in JOINTS]
    return int(np.floor(np.interp(h, [0] + [p[0] for p in pairs], [0] + [p[1] for p in pairs])))


def edges(b, h, shoulder_m1=100.0):
    """(front edge, back edge) of the trunk and the thigh of the finished body at method 1's height h"""
    c = cubes(b, 'trunk', 'thigh_L')
    z = place(b, h, shoulder_m1) - 142
    c = c[c[:, 2] == z]
    if not len(c):                  # a body under 175 cm (rule 31 / ticket 10): the knee row can be the first row of the shin
        c = cubes(b, 'shin_L')
        c = c[c[:, 2] == z]
    return int(c[:, 1].min()), int(c[:, 1].max()) + 1


def waves(edge):
    """(turns, deepest dip): how many times the edge changes direction (a step of 0 does not count), and how far it falls back from its highest earlier value"""
    edge = np.asarray(edge)
    d = np.diff(edge)
    s = np.sign(d[d != 0])
    return int((s[1:] != s[:-1]).sum()), int((np.maximum.accumulate(edge) - edge).max())


def outline(b, shoulder_m1=100.0):
    """the edges of every row from the knee to the top of the shoulder block: (front array, back array), one value per method 1 row"""
    e = np.array([edges(b, h, shoulder_m1) for h in range(KNEE_M1, TOP_M1 + 1)])
    return e[:, 0], e[:, 1]
