"""Rule: proportions. Where the joints sit in height, in cubes above the floor (STYLE-RULE.md, rule 2)."""
import numpy as np

from . import corners, cubes

HEAD_ROWS = {'M': 30, 'F': 28}          # cubes from the neck joint to the top of the hair: the game's big head
NECK_M1 = 107.5                         # method 1's neck joint above the floor, for the heights below
JOINTS_M1 = dict(ankle=18.5, knee=37.5, hip=56.5, belt=74.5, chest=85.0, wrist=60.0, elbow=79.0)
SHOULDER_M1 = {'M': dict(m0f0=103, m4f0=98, m0f4=102, m4f4=98), 'F': dict(m0f0=103, m4f0=100, m0f4=102, m4f4=100)}
# the crotch (rule 21): the legs end and the trunk starts one row over the lower hem of the shorts (row 58), the same share of the way from the hip joint to
# the belt joint on every body. Method 1: the first row with a cube on the middle line is 59 on all 8 corners = (59 - 56.5) / (74.5 - 56.5).
CROTCH = (59.0 - JOINTS_M1['hip']) / (JOINTS_M1['belt'] - JOINTS_M1['hip'])


def joints_mm(mesh):
    """the heights of the joints of a MakeHuman mesh, mm"""
    J = mesh['joints']
    return dict(ankle=J['ankle_L'][2], knee=J['knee_L'][2], hip=J['hip_L'][2], belt=J['j_belt'][2], chest=J['j_chest'][2], shoulder=J['shoulder_L'][2],
                neck=J['neck'][2])


def apply(ctx):
    """sets ctx.top, ctx.neck_row, ctx.scale (body size against method 1), ctx.lm (cubes), ctx.mm (MakeHuman, mm), ctx.s_leg, ctx.s_trunk"""
    ctx.top = cubes.rows(ctx.height_cm)
    ctx.neck_row = ctx.top - HEAD_ROWS[ctx.sex]
    ctx.scale = ctx.neck_row / NECK_M1
    lm = {k: v * ctx.scale for k, v in JOINTS_M1.items()}
    lm['shoulder'] = float(corners(SHOULDER_M1[ctx.sex], ctx.muscle, ctx.fat)) * ctx.scale
    lm['neck'] = float(ctx.neck_row)
    mm = joints_mm(ctx.mesh)
    mm['top'] = float(ctx.mesh['v'][:, 2].max())
    mm['crotch'] = mm['hip'] + CROTCH * (mm['belt'] - mm['hip'])
    ctx.lm, ctx.mm = lm, mm
    ctx.s_leg = (lm['hip'] - lm['ankle']) / (mm['hip'] - mm['ankle'])        # cubes per mm, legs
    ctx.s_trunk = (lm['shoulder'] - lm['hip']) / (mm['shoulder'] - mm['hip'])
    order = ['ankle', 'knee', 'hip', 'belt', 'chest', 'shoulder', 'neck', 'top']
    zs_mm = [0.0] + [mm[k] for k in order]
    zs_cu = [0.0] + [lm[k] for k in order[:-1]] + [float(ctx.top)]
    ctx.height_of = lambda z: np.interp(z, zs_mm, zs_cu)           # MakeHuman height (mm) -> cubes above the floor, joint aligned
    ctx.lm['crotch'] = float(ctx.height_of(mm['crotch']))
