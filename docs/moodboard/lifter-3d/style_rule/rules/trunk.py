"""The trunk part, one rigid part from the crotch to the neck joint. It uses rules 3 (width), 5, 6 (shoulders), 7 (depth) and 10 (colours)."""
import numpy as np

from .. import grid
from . import colours, cross_section, shoulders, side_depth, widths


def apply(ctx):
    mesh, mm = ctx.mesh, ctx.mm
    centre = mesh['v'][mesh['t']].mean(1)
    skin = (mesh['arm'][mesh['t']] < 0.5).all(1)
    mask = skin & (centre[:, 2] >= mm['crotch']) & (centre[:, 2] <= mm['neck'])
    p = grid.sample(mesh, mask, 330000)
    fw = widths.factors(ctx, widths.TRUNK, 'width', p[:, 2])
    q = np.stack((fw * ctx.s_trunk * p[:, 0], ctx.s_trunk * p[:, 1], ctx.height_of(p[:, 2])), 1)
    ks, hw, _ = grid.profile(q, cross_section.SMOOTH_ROWS)
    keep = (ks + 0.5 >= ctx.lm['crotch']) & (ks < ctx.neck_row)
    ks, hw = ks[keep], hw[keep]
    ks = np.arange(ks[0], ctx.neck_row)                                     # the top row is under the neck joint
    hw = np.interp(ks, ks[:len(hw)], hw)
    hw = shoulders.apply(ctx, ks, hw)
    front, back = side_depth.apply(ctx, ks)
    for i, k in enumerate(ks):
        mid = -int(round((back[i] - front[i]) * cross_section.KAPPA))            # the row's own middle on the body line
        code = colours.trunk(ctx, k + 0.5)
        ctx.grid.row(int(k), 0, mid, max(hw[i], 1), front[i], back[i], cross_section.N, colours.TRUNK, code)
