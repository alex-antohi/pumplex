"""Rule: the gap between the legs and even leg edges (STYLE-RULE.md, rule 27).
The inner edge of each leg is taken in (the outer line stays) so that light shows between the legs: on fat 0 the gap is 4 cubes from 3 rows under the crotch
(muscle 0) or from 3 rows lower (muscle 4) down to the boots. With fat the legs come together: at fat 3 and 4 the upper thighs may touch (gap 2).
The gap never gets narrower going down. The outer and the inner edge of the leg have no dent: no row is further in than the rows under it (outer edge),
or further out than the rows under it (inner edge)."""
import numpy as np
from scipy.ndimage import median_filter

OPEN_ABOVE = 3.0              # rows under the crotch where the gap opens, at muscle 0
LOWER = 3.0                   # rows lower at muscle 4 (big thighs come closer)
INNER_LEAN, INNER_FAT = 2.1, 1.0       # the inner edge (cubes from the middle) at fat 0 and at fat 4: gap 4 and gap 2. 2.1, not 2: a cube centre on the edge counts out


def open_row(ctx):
    """the row from which the gap is open: 3 rows under the crotch at muscle 0, 6 rows at muscle 4 (cubes above the floor)"""
    top = ctx.lm['crotch'] - OPEN_ABOVE
    return top - LOWER * ctx.muscle / 4.0


def inner_edge(ctx, z):
    """the least distance of the inner edge of a leg from the middle, in cubes, on the rows z (row middles): 1 (a gap of 2) above the opening row"""
    s = ctx.fat / 4.0
    want = INNER_LEAN + (INNER_FAT - INNER_LEAN) * s                  # evenly with fat: gap 4 at fat 0 to 2, gap 2 at fat 3 and 4
    ramp = np.clip((open_row(ctx) - np.asarray(z, float)) / 2.0 + 0.5, 0, 1)
    return 1.0 + (want - 1.0) * ramp


def even(ctx, zc, cx, hw):
    """centre and half width of the leg rows zc (ascending, row middles): even edges, and the gap. cx, hw: the rows as built (cubes, positive x)"""
    outer, inner = cx + hw, cx - hw
    outer = np.maximum.accumulate(median_filter(outer, size=3, mode='nearest'))         # no dent: not further in than the rows under it
    inner = np.minimum.accumulate(median_filter(inner, size=3, mode='nearest'))         # no dent: not further out than the rows under it
    inner = np.minimum(np.maximum(inner, inner_edge(ctx, zc)), outer - 2.0)
    inner = np.minimum.accumulate(inner)
    return (outer + inner) / 2.0, (outer - inner) / 2.0
