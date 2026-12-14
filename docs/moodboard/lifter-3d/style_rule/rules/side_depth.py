"""Rule: side depth. How far the trunk reaches to the front and to the back, by sex, muscle and fat (STYLE-RULE.md, rule 7).
Numbers: side_depth.json."""
import numpy as np
from scipy.interpolate import PchipInterpolator

from . import corners, numbers


def apply(ctx, ks):
    """trunk rows ks (cubes above floor) -> (front reach, back reach) per row"""
    table = numbers('side_depth')
    sect = table['sections'][ctx.sex]
    names = sorted(sect, key=lambda n: table['height'][ctx.sex][n])
    zs = np.array([table['height'][ctx.sex][n] for n in names]) * ctx.scale
    for i in range(1, len(zs)):
        zs[i] = max(zs[i], zs[i - 1] + 1.5)
    depth = np.array([corners(sect[n]['depth'], ctx.muscle, ctx.fat) for n in names]) * ctx.scale
    share = np.array([corners(sect[n]['front'], ctx.muscle, ctx.fat) for n in names])
    z = np.clip(ks + 0.5, zs[0], zs[-1])
    d, s = PchipInterpolator(zs, depth)(z), PchipInterpolator(zs, share)(z)
    return np.maximum(s * d, 1), np.maximum((1 - s) * d, 1)
