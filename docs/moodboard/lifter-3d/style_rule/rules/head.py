"""Rule: head and neck. One big head for each sex, with method 1's hair and visor look. Fat widens the head and the neck; muscle thickens the neck only
(STYLE-RULE.md, rule 14). Numbers: head.json (made by ../measure/make_head.py from method 1)."""
import numpy as np

from .. import grid
from . import colours, corners, cross_section, numbers

HEAD_ROWS = {'M': 24, 'F': 22}      # rows of the head; the neck is under them, down to the neck joint (rule 2)
CHIN_ROWS = 2                       # the last rows of the head (the chin): at least CHIN_OVER cubes wider than the neck, so that the chin shows over it
CHIN_OVER = 2


def head_box(t, d, fat):
    """the outline box [x0, x1, y0, y1] (cubes) of head row d at this fat: method 1's fat 0 head and fat 4 head, in a straight line between"""
    a, b = np.asarray(t['box0'][d], float), np.asarray(t['box4'][d], float)
    return a + (b - a) * fat / 4.0


def neck_box(sex, muscle, fat):
    """the outline box of the neck: method 1's neck at the 4 corners of muscle and fat, bilinear"""
    return corners(numbers('head')[sex]['neck'], muscle, fat)


def _side_code(t, d, y):
    """the painted code of the side of the head at row d and (method 1's) y, or None: the ear, the hair line and the visor tones of method 1"""
    s = t['side']
    i = y - s['y0']
    if not 0 <= i < len(s['rows'][d]) or s['rows'][d][i] < 0:
        return None
    return divmod(s['rows'][d][i], 32)


def apply(ctx):
    sex = ctx.sex
    t = numbers('head')[sex]
    n_head = HEAD_ROWS[sex]
    v0, v1 = t['visor']
    x0, x1, y0, y1 = neck_box(sex, ctx.muscle, ctx.fat)
    for k in range(ctx.neck_row, ctx.top - n_head):
        ctx.grid.row(k, (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2, (y1 - y0) / 2, cross_section.N, colours.HEAD, colours.SKIN)
    for d in range(n_head):
        k = ctx.top - 1 - d
        base = t['rows'][d]
        bx0, bx1, by0, by1 = t['box0'][d]
        tx0, tx1, ty0, ty1 = (int(round(v)) for v in head_box(t, d, ctx.fat))
        if d >= n_head - CHIN_ROWS:
            tx0, tx1 = min(tx0, int(np.floor(x0)) - CHIN_OVER // 2), max(tx1, int(np.ceil(x1)) + CHIN_OVER // 2)
        pending = []                                        # the side paint, put on last
        for y in range(ty0, ty1):
            ys = int(np.floor(by0 + (y + 0.5 - ty0) * (by1 - by0) / max(ty1 - ty0, 1)))
            span = [r for r in base if r[0] == min(max(ys, by0), by1 - 1)]
            if not span:
                continue
            _, sx0, sx1 = span[0]
            a = int(round(tx0 + (sx0 - bx0) * (tx1 - tx0) / (bx1 - bx0)))
            b = int(round(tx0 + (sx1 - bx0) * (tx1 - tx0) / (bx1 - bx0)))
            xs = np.arange(a, max(b, a + 1))
            if d < v0:
                code = np.tile(colours.HAIR, (len(xs), 1))
            elif d < v1:
                code = np.tile(colours.VISOR, (len(xs), 1))
            elif d == v1 or (y >= 0 and (_side_code(t, d, ys) or (0, 0))[0] == 2):      # the hair at the back under the visor follows method 1's hair line
                code = np.tile(colours.HAIR, (len(xs), 1))
            else:
                code = np.tile(colours.SKIN, (len(xs), 1))
            ctx.grid.lab[xs - grid.X0, y - grid.Y0, k] = colours.HEAD
            ctx.grid.code[xs - grid.X0, y - grid.Y0, k] = code
            paint = _side_code(t, d, ys)                    # the side of the head: the cube at each end of the row
            if paint is not None:
                band = v0 - 1 <= d <= v1                    # the visor band is painted round the back corners and the outer 2 cubes of the front ones
                for x, flat, near in ((a, a <= tx0, a <= tx0 + 2), (max(b, a + 1) - 1, b >= tx1, b >= tx1 - 2)):
                    if flat or (band and (y >= 0 or near)):                        # otherwise only the flat side of the head: the rounded front and back corners show in the front view
                        pending.append((x - grid.X0, y - grid.Y0, paint))
        _front(ctx, t, d, k, tx0, tx1, bx0, bx1)
        for i, j, paint in pending:
            ctx.grid.code[i, j, k] = paint


def _front(ctx, t, d, k, tx0, tx1, bx0, bx1):
    """the hair strands, the fringe and the nose: the painted codes of method 1's front, on the most forward cube of each column of row d"""
    f = t['front']
    row = f['rows'][d]
    if all(v < 0 for v in row):
        return
    for x in range(tx0, tx1):
        i = int(np.floor(bx0 + (x + 0.5 - tx0) * (bx1 - bx0) / max(tx1 - tx0, 1))) - f['x0'][d]
        if not 0 <= i < len(row) or row[i] < 0:
            continue
        col = np.flatnonzero(ctx.grid.lab[x - grid.X0, :, k] == colours.HEAD)
        if len(col):
            ctx.grid.code[x - grid.X0, col[0], k] = divmod(row[i], 32)
