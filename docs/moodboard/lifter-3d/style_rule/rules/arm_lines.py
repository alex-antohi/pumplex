"""Rule: detail lines of the arm (STYLE-RULE.md, rule 9, 15 December 2026). Thin lines of a darker tone of the skin, painted, as method 1 draws them (no shadows, no
patches): a short curved line under the shoulder cap over the outer part of the upper arm, and the crease across the arm at the elbow. They set colour codes only, on the
front cube of each column; the shape does not change. The same strength for women and men at the same muscle. Method 1's rows (the F04 and M44 front pictures)
times the scale; the places across the arm are shares of its width from the outer edge (0) to the inner edge (1).
Columns of the skin: 0 dark, 1 mid-dark, 2 plain."""
import numpy as np

from . import colours
from .detail_lines import Canvas, _k

CAP_ON = 0.5            # the cap line is drawn from this muscle share up (muscle 2): clear at muscle 4, none at muscle 0
# the cap line: (method 1 row, share from, share to): lowest at the outer end, going up toward the inside (the lower edge of the shoulder muscle)
CAP_LINE = ((95, 0.0, 0.30), (96, 0.30, 0.50), (97, 0.50, 0.70))
CAP_DARK = (96, 0.30, 0.50)     # the middle of the line is dark at muscle 4
# the elbow crease (all bodies, also muscle 0): the row over the elbow row; the two ends are 1 row higher (slightly curved); the middle is dark from muscle 2
CREASE = (0.2, 1.0)
CREASE_ENDS = ((0.2, 0.35), (0.85, 1.0))
CREASE_DARK = (0.5, 0.75)
MID, DARK = 1, 0


def _cubes(c, k, ext, frm, to, sign, rank):
    """column rank on the cubes of row k whose share across the arm (outer 0, inner 1) is in [frm, to]"""
    lo, hi = ext
    w = hi - lo + 1
    for x in range(lo, hi + 1):
        share = ((x - lo + 0.5) / w) if sign < 0 else ((hi - x + 0.5) / w)
        if frm <= share <= to:
            c.tone(k, x, rank)


def apply(ctx):
    muscle = ctx.muscle / 4.0
    elbow = int(round(ctx.lm['elbow']))
    for sign, part in ((-1, colours.UPPER_L), (1, colours.UPPER_R)):
        c = Canvas(ctx, (part,))
        if muscle >= CAP_ON:
            for z, a, b in CAP_LINE:
                k = _k(ctx, z)
                ext = c.extent(k)
                if ext:
                    _cubes(c, k, ext, a, b, sign, DARK if (z, a, b) == CAP_DARK and ctx.muscle >= 4 else MID)
        r = elbow + 1
        ext = c.extent(r)
        if ext:
            _cubes(c, r, ext, CREASE[0], CREASE[1], sign, MID)
            if ctx.muscle >= 2:
                _cubes(c, r, ext, CREASE_DARK[0], CREASE_DARK[1], sign, DARK)
        ext = c.extent(r + 1)
        if ext:
            for a, b in CREASE_ENDS:
                _cubes(c, r + 1, ext, a, b, sign, MID)
