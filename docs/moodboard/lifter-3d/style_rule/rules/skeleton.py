"""Rule: skeleton. 17 joints, from MakeHuman, moved with the body around them (STYLE-RULE.md, rule 12).
A joint keeps its height between the joint heights of rule 2, its x from rule 4, and its place inside the depth of its own section."""
import numpy as np

from .. import grid
from . import colours

# the parts that meet at each joint (both sides): their cubes in the joint's row give the section that places it front to back
MEETS = dict(pelvis=('trunk',), j_belt=('trunk',), j_chest=('trunk',), neck=('head', 'trunk'), head=('head',), shoulder=('upper_arm',),
             elbow=('upper_arm', 'forearm'), wrist=('forearm', 'fist'), hip=('trunk', 'thigh'), knee=('thigh', 'shin'), ankle=('shin', 'boot'))
MAX_OFF = 0.6           # a joint is at most this share of the half depth away from the section's middle


def depth_place(ctx, name):
    """where the joint sits front to back in the MakeHuman section at its height: -1 front .. 1 back"""
    mesh = ctx.mesh
    at = mesh['joints'][name]
    v = mesh['v'][mesh['arm'] < 0.5] if not name.startswith(('shoulder', 'elbow', 'wrist')) else mesh['v'][mesh['arm'] >= 0.5]
    near = v[(np.abs(v[:, 2] - at[2]) < 15) & (np.abs(v[:, 0] - at[0]) < 60)]
    if len(near) < 8:
        return 0.0
    lo, hi = near[:, 1].min(), near[:, 1].max()
    return float(np.clip((at[1] - (lo + hi) / 2) / ((hi - lo) / 2), -MAX_OFF, MAX_OFF))


PELVIS_BELOW = 3.0              # cubes: the pelvis joint is at most this far under the first trunk row


def apply(ctx):
    lm = ctx.lm
    J = ctx.mesh['joints']
    height = dict(pelvis=lm['hip'], j_belt=lm['belt'], j_chest=lm['chest'], neck=lm['neck'], shoulder=lm['shoulder'], elbow=lm['elbow'],
                  wrist=lm['wrist'], hip=lm['hip'], knee=lm['knee'], ankle=lm['ankle'])
    share = (J['head'][2] - J['neck'][2]) / (ctx.mm['top'] - J['neck'][2])
    height['head'] = lm['neck'] + share * (ctx.top - ctx.neck_row)
    joints = {}
    for name in J:
        base, side = (name[:-2], name[-1]) if name[-2:] in ('_L', '_R') else (name, None)
        sign = 0 if side is None else (-1 if side == 'L' else 1)
        x_key = 'shoulder' if base in ('elbow', 'wrist') else base
        x = sign * ctx.jx.get(x_key, 0.0)
        names = [n if side is None or n in ('trunk', 'head') else n + '_' + side for n in MEETS[base]]
        ids = [i for i, n in colours.PART_NAMES.items() if n in names]
        z = height[base]
        row = min(int(np.floor(z)), grid.NZ - 1)
        while not np.isin(ctx.grid.lab[:, :, row], ids).any():       # the pelvis joint is in the gap of the crotch (rule 21), as in method 1:
            row += 1                                                 # its depth is that of the first trunk row over it
        if base == 'pelvis':
            z = max(z, row - PELVIS_BELOW)                           # the gap of the crotch grows with the height and rounds to whole rows: the joint stays near the trunk
        cells = np.argwhere(np.isin(ctx.grid.lab[:, :, row], ids))
        lo, hi = cells[:, 1].min() + grid.Y0, cells[:, 1].max() + grid.Y0 + 1
        y = (lo + hi) / 2 + depth_place(ctx, name) * (hi - lo) / 2
        joints[name] = [float(x), float(y), float(z + grid.FLOOR_Z)]
    return joints, dict(ctx.mesh['parents'])
