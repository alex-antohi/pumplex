"""Rule: style factors. The width and depth scale of each region against the MakeHuman body, by muscle (STYLE-RULE.md, rule 3).
The leg and hip regions are per sex, by muscle and fat (rule 13).
The waist, chest and shoulder regions are per sex, by muscle and fat (rule 15).
Numbers: widths.json, leg_hip.json, trunk_arm.json."""
import numpy as np
from scipy.interpolate import PchipInterpolator

import functools

from .. import makehuman
from . import belly_fat, corners, numbers, proportions, slope, women

LEG = ['ankle', 'calf', 'knee', 'thigh_low', 'thigh_mid', 'thigh_high']
TRUNK = ['crotch', 'buttock', 'hips', 'belly', 'waist', 'r80', 'r86', 'r92', 'r97', 'shoulder', 'neck_base', 'neck']
UPPER = {'r80': 80, 'r86': 86, 'r92': 92, 'r97': 97}      # rule 15: trunk regions at method 1's heights (cubes above the floor), between the joints
V_REGIONS, V_POWER = ('r97', 'shoulder'), 0.25     # men: the muscle factor at the shoulders grows faster than a straight line (the V shape at muscle 3)
OLD = dict(r80='low_chest', r86='chest', r92='armpit', r97='shoulder')     # the old regions of widths.json they start from


BULK = ('crotch', 'buttock', 'hips', 'belly', 'thigh_low', 'thigh_mid', 'thigh_high')       # rule 25: the regions that grow with the body's bulk
CORNER = dict(m0f0=(0, 0), m4f0=(4, 0), m0f4=(0, 4), m4f4=(4, 4))


@functools.lru_cache(maxsize=256)
def bulk(sex, height_cm, muscle, fat, measure):
    """how wide (x) or deep (y) the MakeHuman trunk is between its hip and belt joints, mm: the size the factors work on"""
    mesh = makehuman.body(sex, height_cm * 10.0, muscle, fat)
    J, v = mesh['joints'], mesh['v']
    keep = (mesh['arm'] < 0.5) & (v[:, 2] >= J['hip_L'][2]) & (v[:, 2] <= J['j_belt'][2])
    return float(np.ptp(v[keep][:, 0 if measure == 'width' else 1]))


SOFT_ROWS = dict(waist=74.5, r80=80, r86=86, r92=92)         # rule 28: the trunk regions between the belt and the armpit, and their method 1 heights
SLICE = 20.0        # mm over and under a region's height


@functools.lru_cache(maxsize=512)
def mesh_width(sex, height_cm, muscle, fat, region):
    """rule 28: how wide the MakeHuman trunk is at a region over the belt, mm"""
    mesh = makehuman.body(sex, height_cm * 10.0, muscle, fat)
    at = heights(proportions.joints_mm(mesh), float(corners(proportions.SHOULDER_M1[sex], muscle, fat)))[region]
    v = mesh['v'][(mesh['arm'] < 0.5) & (np.abs(mesh['v'][:, 2] - at) <= SLICE)]
    return float(np.ptp(v[:, 0]))


def heights(mm, shoulder_m1=100.0):
    """the height (mm) of every region on the MakeHuman body, between the joints. shoulder_m1: the shoulder joint's height on method 1 (cubes)"""
    A, K, H, B, C, S, N = (mm[k] for k in ('ankle', 'knee', 'hip', 'belt', 'chest', 'shoulder', 'neck'))
    up = {r: B + (h - 74.5) / 10.5 * (C - B) if h <= 85 else C + min((h - 85) / (shoulder_m1 - 85), 1.0) * (S - C) for r, h in UPPER.items()}
    return dict(up, ankle=A + .25 * (K - A), calf=A + .65 * (K - A), knee=K, thigh_low=K + .25 * (H - K), thigh_mid=K + .5 * (H - K), thigh_high=K + .8 * (H - K),
                crotch=H - .10 * (H - A), buttock=H - .03 * (H - A), hips=H + .25 * (B - H), belly=H + .6 * (B - H), waist=B,
                shoulder=S, neck_base=S + .4 * (N - S), neck=S + .8 * (N - S))


def factors(ctx, regions, measure, z):
    """the factor at the MakeHuman heights z (mm), monotone cubic between the region heights"""
    table, own = numbers('widths'), {**numbers('leg_hip')[ctx.sex], **numbers('trunk_arm')[ctx.sex]}
    at = heights(ctx.mm, ctx.lm['shoulder'] / ctx.scale)
    zs = np.array([at[r] for r in regions])
    def value(r):
        if measure not in own.get(r, {}):
            return slope(table[OLD.get(r, r)][measure], ctx.muscle)
        if r in BULK:           # rule 25: the corner factors are blended by the size they give, not by their own numbers
            blend = corners({c: own[r][measure][c] * bulk(ctx.sex, ctx.height_cm, *CORNER[c], measure) for c in CORNER}, ctx.muscle, ctx.fat)
            return float(blend / bulk(ctx.sex, ctx.height_cm, ctx.muscle, ctx.fat, measure))
        if r in SOFT_ROWS and measure == 'width':       # rule 28: the same for the trunk over the belt, with the fast belly
            blend = corners({c: own[r][measure][c] * mesh_width(ctx.sex, ctx.height_cm, *CORNER[c], r) for c in CORNER}, ctx.muscle, belly_fat(ctx.sex, ctx.fat, SOFT_ROWS[r]))
            return float(blend / mesh_width(ctx.sex, ctx.height_cm, ctx.muscle, ctx.fat, r))
        return float(corners(own[r][measure], 4 * (ctx.muscle / 4) ** V_POWER if ctx.sex == 'M' and r in V_REGIONS else ctx.muscle, ctx.fat))
    values = np.array([value(r) for r in regions])
    out = PchipInterpolator(zs, values)(np.clip(z, zs[0], zs[-1]))
    return out * women.at_mm(ctx, z) if measure == 'width' else out          # rule 24: the women's lower body is narrower
