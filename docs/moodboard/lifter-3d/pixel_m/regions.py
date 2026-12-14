"""Clothing regions: one group per BASE-mesh face of the shared MakeHuman mesh, by the rules of a params.json style row.

The rules are read once on a fixed reference (MakeHuman's own base.obj, no sliders), so every option M body (same faces,
same order) gets the same regions, whatever its shape. Needs numpy + scipy (../bodygen_m is only imported, never written).

Rule fields of a style row (z = face centre height above the floor / body height):
  arm faces (arm weight >= regions.arm_weight): top if t <= top.sleeve, else skin.
      t runs along the arm: 0 shoulder, 1 elbow, 2 wrist.
  all other faces:
      top    if top.hem <= z <= neckline; the neckline runs from top.neck.front to top.neck.back (heights) between the two
             depths regions.neck_depth_mm (mm in front of / behind the neck joint)
      else bottom if z <= bottom.waist and s <= bottom.leg; s runs along the leg: 0 hip, 1 knee, 2 ankle
      shoes  if z <= shoes.line (wins over bottom and top)
      else skin
"""
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'bodygen_m'))
import mhm  # noqa: E402
import mh  # noqa: E402


def along(p, a, b, c):
    """0..1 on the segment a -> b, 1..2 on b -> c (below 0 above a, above 2 past c)"""
    u, w = b - a, c - b
    t1, t2 = (p - a) @ u / (u @ u), (p - b) @ w / (w @ w)
    return np.where((t2 > 0) & (t1 > 0.5), 1 + t2, t1)


def reference():
    """per base face of the reference mesh: centre, z fraction, arm weight, arm t, leg s; and the neck joint's depth"""
    v = mhm.floor(mh.base()[0])
    q = mhm.QUADS
    c = v[:mhm.NB][q].mean(1)
    left = c[:, 0] > 0
    arm = np.maximum(*mhm.arm_masks(v))[q].mean(1)
    t, s = np.zeros(len(q)), np.zeros(len(q))
    for k, side in (('l', left), ('r', ~left)):
        J = lambda n: mh.joint(v, k + '-' + n)
        t[side] = along(c[side], J('shoulder'), J('elbow'), J('hand'))
        s[side] = along(c[side], J('upper-leg'), J('knee'), J('ankle'))
    return dict(q=q, c=c, z=c[:, 2] / mhm.stature(v), arm=arm, t=t, s=s, neck_y=mh.joint(v, 'neck')[1])


def face_groups(ref, style, params):
    """group code (params code.groups) of every base face"""
    G, R = params['code']['groups'], params['regions']
    top, bottom, shoes = style['top'], style['bottom'], style['shoes']
    z, depth = ref['z'], ref['c'][:, 1] - ref['neck_y']      # -y is the front
    front, back = R['neck_depth_mm']
    neckline = np.interp(depth, [-front, back], [top['neck']['front'], top['neck']['back']])
    trunk = np.full(len(z), G['skin'])
    trunk[(z <= bottom['waist']) & (ref['s'] <= bottom['leg'])] = G['bottom']
    trunk[(z >= top['hem']) & (z <= neckline)] = G['top']
    trunk[z <= shoes['line']] = G['shoes']
    arm = np.where(ref['t'] <= top['sleeve'], G['top'], G['skin'])
    return np.where(ref['arm'] >= R['arm_weight'], arm, trunk)
