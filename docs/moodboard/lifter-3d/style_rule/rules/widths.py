"""Rule: style factors. The width and depth scale of each region against the MakeHuman body, by muscle (STYLE-RULE.md, rule 3).
Numbers: widths.json."""
import numpy as np
from scipy.interpolate import PchipInterpolator

from . import numbers, slope

LEG = ['ankle', 'calf', 'knee', 'thigh_low', 'thigh_mid', 'thigh_high']
TRUNK = ['crotch', 'buttock', 'hips', 'belly', 'waist', 'low_chest', 'chest', 'armpit', 'shoulder', 'neck_base', 'neck']


def heights(mm):
    """the height (mm) of every region on the MakeHuman body, between the joints"""
    A, K, H, B, C, S, N = (mm[k] for k in ('ankle', 'knee', 'hip', 'belt', 'chest', 'shoulder', 'neck'))
    return dict(ankle=A, calf=A + .35 * (K - A), knee=K, thigh_low=K + .25 * (H - K), thigh_mid=K + .5 * (H - K), thigh_high=K + .8 * (H - K),
                crotch=H - .10 * (H - A), buttock=H - .03 * (H - A), hips=H + .25 * (B - H), belly=H + .6 * (B - H), waist=B,
                low_chest=B + .5 * (C - B), chest=C, armpit=B + .8 * (S - B), shoulder=S, neck_base=S + .4 * (N - S), neck=S + .8 * (N - S))


def factors(ctx, regions, measure, z):
    """the factor at the MakeHuman heights z (mm), monotone cubic between the region heights"""
    table = numbers('widths')
    at = heights(ctx.mm)
    zs = np.array([at[r] for r in regions])
    values = np.array([slope(table[r][measure], ctx.muscle) for r in regions])
    return PchipInterpolator(zs, values)(np.clip(z, zs[0], zs[-1]))
