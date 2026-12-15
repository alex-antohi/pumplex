"""Rule: straight legs. Thigh and shin, centred on the joint line, with method 1's thigh-to-knee taper (STYLE-RULE.md, rule 8).
Numbers: legs.json."""
import numpy as np
from scipy.ndimage import gaussian_filter1d

from .. import grid
from . import calf, colours, corners, cross_section, joints_x, leg_gap, numbers, outline, thigh as thigh_shape, widths

TAPER_POWER = 0.7           # method 1's thigh is fuller than a straight line between the knee and the upper thigh
SMOOTH_AFTER = 1.0          # the taper is smoothed again with this many rows


def apply(ctx):
    joints_x.apply(ctx)
    mesh, mm, lm = ctx.mesh, ctx.mm, ctx.lm
    centre = mesh['v'][mesh['t']].mean(1)
    skin = (mesh['arm'][mesh['t']] < 0.5).all(1)
    taper = numbers('legs')['knee_over_thigh'][ctx.sex]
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
            top, end = arr[i_top], arr[i_top] * float(corners(taper[what], ctx.muscle, ctx.fat))
            arr[i_top:] = top                                                                  # above thigh_high: constant
            arr[i_knee:i_top + 1] = end + (top - end) * np.linspace(0, 1, i_top - i_knee + 1) ** TAPER_POWER                  # thigh_high -> knee: method 1's taper
            arr[:i_knee + 1] = np.minimum.accumulate(arr[:i_knee + 1][::-1])[::-1]             # below the knee: no row wider than the one above
        hw, dd = (gaussian_filter1d(a, SMOOTH_AFTER, mode='nearest') for a in (hw, dd))
        knee_row = int(round(lm['knee']))
        below = ks < knee_row
        hw[below], dd[below] = (np.minimum(a[below], a[~below][0]) for a in (hw, dd))
        thigh_rows = ks[(ks >= knee_row) & (ks + 0.5 < lm['crotch'])]
        edge = [np.minimum.accumulate(np.maximum(a, 1)[::-1])[::-1] for a in outline.reach(ctx, thigh_rows + 0.5)]      # no bulge: not deeper going down
        off = thigh_shape.offsets(ctx, thigh_rows, knee_row, lm['crotch'])        # rule 23: the round thigh
        edge = [thigh_shape.no_tooth(edge[i] + off[i]) for i in (0, 1)]
        edge = {int(k): (edge[0][j], edge[1][j]) for j, k in enumerate(thigh_rows)}
        shin_rows = ks[below & (ks + 0.5 >= lm['ankle'] - 1)]
        shin_pinch = thigh_shape.pinch(ctx, shin_rows, knee_row)        # rule 23: the knee goes in
        calf_edge = {int(k): (calf.reach(ctx, shin_rows + 0.5)[0][j] - shin_pinch[j], calf.reach(ctx, shin_rows + 0.5)[1][j] - shin_pinch[j]) for j, k in enumerate(shin_rows)}   # rule 22
        idx = [i for i, k in enumerate(ks) if lm['ankle'] - 1 <= k + 0.5 < lm['crotch']]
        zc_rows = ks[idx] + 0.5
        half = np.array([max(hw[i], 1) for i in idx])
        xs_in = np.interp(zc_rows, [lm['ankle'], lm['knee'], lm['hip']], [ctx.jx['ankle'], ctx.jx['knee'], ctx.jx['hip']])
        centre_x = np.maximum(np.round(xs_in), half + 1)
        centre_x, half = leg_gap.even(ctx, zc_rows, centre_x, half)       # rule 27: the gap between the legs, even edges
        for j, i in enumerate(idx):
            k = ks[i]
            front, back = edge[int(k)] if k >= knee_row else calf_edge[int(k)]     # the thigh: method 1's side outline (rule 20); the shin: the calf (rule 22)
            ctx.grid.row(int(k), sign * centre_x[j], 0, half[j], front, back, cross_section.N,
                         thigh if k >= knee_row else shin, colours.leg(ctx, k + 0.5))
        leg_rows = [int(k) for k in ks if lm['ankle'] - 1 <= k + 0.5 < lm['crotch']]
        thigh_shape.carve(ctx, ctx.grid, (thigh, shin), leg_rows, knee_row, lm['crotch'])          # rule 26: the muscle shapes at the front
