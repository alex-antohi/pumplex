"""Rule: straight legs. Thigh and shin, centred on the joint line, with method 1's thigh-to-knee taper (STYLE-RULE.md, rule 8).
Numbers: legs.json."""
import numpy as np
from scipy.ndimage import gaussian_filter1d

from .. import grid
from . import colours, cross_section, joints_x, numbers, slope, widths

SMOOTH_AFTER = 1.0          # the taper is smoothed again with this many rows


def apply(ctx):
    joints_x.apply(ctx)
    mesh, mm, lm = ctx.mesh, ctx.mm, ctx.lm
    centre = mesh['v'][mesh['t']].mean(1)
    skin = (mesh['arm'][mesh['t']] < 0.5).all(1)
    taper = numbers('legs')['knee_over_thigh']
    thigh_high = float(ctx.height_of(widths.heights(mm)['thigh_high']))
    for side, sign, thigh, shin in (('L', -1, colours.THIGH_L, colours.SHIN_L), ('R', 1, colours.THIGH_R, colours.SHIN_R)):
        mask = skin & (centre[:, 2] >= mm['ankle']) & (centre[:, 2] < mm['crotch']) & (np.sign(centre[:, 0]) == -sign)     # MakeHuman: L = +x
        p = grid.sample(mesh, mask, 220000)
        p[:, 0] *= -1
        zq = np.linspace(p[:, 2].min(), p[:, 2].max(), 60)
        cx, cy = grid.centre_line(p, zq)
        fw, fd = (widths.factors(ctx, widths.LEG, m, p[:, 2]) for m in ('width', 'depth'))
        q = np.stack((fw * ctx.s_leg * (p[:, 0] - np.interp(p[:, 2], zq, cx)), fd * ctx.s_leg * (p[:, 1] - np.interp(p[:, 2], zq, cy)),
                      ctx.height_of(p[:, 2])), 1)
        ks, hw, dd = grid.profile(q, cross_section.SMOOTH_ROWS)
        zc = ks + 0.5
        i_top, i_knee = int(np.argmin(np.abs(zc - thigh_high))), int(np.argmin(np.abs(zc - lm['knee'])))
        for arr, what in ((hw, 'width'), (dd, 'depth')):
            top, end = arr[i_top], arr[i_top] * slope(taper[what], ctx.muscle)
            arr[i_top:] = top                                                                  # above thigh_high: constant
            arr[i_knee:i_top + 1] = np.linspace(end, top, i_top - i_knee + 1)                  # thigh_high -> knee: method 1's taper
            arr[:i_knee] = np.minimum(arr[:i_knee], end)                                       # below the knee: nothing wider than the knee
        hw, dd = (gaussian_filter1d(a, SMOOTH_AFTER, mode='nearest') for a in (hw, dd))
        knee_row = int(round(lm['knee']))
        below = ks < knee_row
        hw[below], dd[below] = (np.minimum(a[below], a[~below][0]) for a in (hw, dd))
        for i, k in enumerate(ks):
            if not lm['ankle'] - 1 <= k + 0.5 < lm['crotch']:
                continue
            x = np.interp(k + 0.5, [lm['ankle'], lm['knee'], lm['hip']], [ctx.jx['ankle'], ctx.jx['knee'], ctx.jx['hip']])
            ctx.grid.row(int(k), sign * int(round(x)), 0, max(hw[i], 1), max(dd[i] / 2, 1), max(dd[i] / 2, 1), cross_section.N,
                         thigh if k >= knee_row else shin, colours.leg(ctx, k + 0.5))
