"""Rule: the calf. The front and back reach of the shin on every row, by sex, muscle and fat, from method 1's side pictures (STYLE-RULE.md, rule 22).
Only the depth: the width of the shin stays that of rule 8 (the front view is straight). Numbers: calf.json (measure/freeze_calf.py)."""
import numpy as np
from scipy.ndimage import gaussian_filter1d

from . import corners, numbers
from .outline import m1_height

SMOOTH_ROWS = 0.8       # gaussian, along the height: a round calf, no tooth


def reach(ctx, z):
    """(front reach, back reach) in cubes at the heights z (cubes above the floor, row middles, ascending) of the shin, from the top of the boot up"""
    t = numbers('calf')[ctx.sex]
    heights = np.array(numbers('calf')['heights'], float)
    h = np.clip(m1_height(ctx, np.asarray(z, float)), heights[0], heights[-1])
    out = []
    for edge in ('front', 'back'):
        table = np.array([corners({c: t[c][edge][i] for c in t}, ctx.muscle, ctx.fat) for i in range(len(heights))])
        reach = np.interp(h, heights, table) * ctx.scale
        out.append(np.maximum(gaussian_filter1d(reach, SMOOTH_ROWS, mode='nearest') if reach.size > 2 else reach, 1))
    return out[0], out[1]
