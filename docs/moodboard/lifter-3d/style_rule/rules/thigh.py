"""Rule: the round thigh in the side view (STYLE-RULE.md, rule 23). Real anatomy on top of method 1's side outline (rule 20) and the calf (rule 22):
the quadriceps at the front are one wide soft curve, fullest in the upper half, going in above the knee; the hamstrings at the back are a softer curve
that goes in at the back of the knee. The knee is the narrow place between the thigh and the calf. The curves grow with muscle and get softer with fat.
Only the depth: the front view does not change. The offsets stay small (less than 2 cubes) so the edge stays near method 1's picture."""
import numpy as np

FRONT = 1.3          # cubes, at muscle 4, fat 0: the quadriceps
BACK = 0.9           # the hamstrings: softer
PINCH = 1.1          # cubes at each edge: the knee goes in, at muscle 4, fat 0
PINCH_ROWS = 2.5     # how far the knee pinch reaches up and down, in rows
FAT_SOFT = 0.5       # fat 4 takes this share of the curves away


def level(ctx):
    """0 at muscle 0, 1 at muscle 4; fat makes it softer"""
    return ctx.muscle / 4.0 * (1 - FAT_SOFT * ctx.fat / 4.0)


def pinch(ctx, k, knee_row):
    """how much the edge goes in at the knee, on the rows k (row index, the knee boundary at knee_row), both thigh and shin"""
    d = (np.asarray(k, float) + 0.5) - knee_row
    return PINCH * level(ctx) * (1 - 0.6 * ctx.fat / 4.0) * np.exp(-(d / PINCH_ROWS) ** 2)


def offsets(ctx, k, knee_row, crotch_z):
    """(front, back) change of the reach of the thigh rows k, in cubes (positive = deeper)"""
    k = np.asarray(k, float)
    t = np.clip((k + 0.5 - knee_row) / max(crotch_z - knee_row, 1.0), 0, 1)
    bump = np.sin(np.pi * t ** 0.8)
    p = pinch(ctx, k, knee_row)
    m = level(ctx)
    return m * FRONT * bump - p, m * BACK * bump ** 1.5 - p


def no_tooth(a):
    """round the reach to whole cubes and take out a row that is further out or further in than both of its neighbours"""
    a = np.rint(np.asarray(a, float))
    for i in range(1, len(a) - 1):
        lo, hi = min(a[i - 1], a[i + 1]), max(a[i - 1], a[i + 1])
        a[i] = min(max(a[i], lo), hi)
    return a


# rule 26: the muscle shapes at the front of the legs. Cubes are taken away at the front of the columns at the sides of a row (the middle column keeps its
# front, so the outline does not change): the cut is TH * u^2 cubes (u = 0 in the middle, 1 at the side).
TH = 2.0             # the thigh at the sides, fullest where the thigh is fullest (less cut), cubes at muscle 4, fat 0
GROOVE = 2.0         # the groove above the knee cap: all columns but the knee cap
SHIN = 1.4           # the soft curve of the shin under the knee
CAP = 0.35           # the knee cap: this share of the half width, in the middle, is not cut by the groove
RELIEF_MIN = 0.15    # the share that muscle 0 keeps (fat 4 halves the relief)


def relief_level(ctx):
    return (RELIEF_MIN + (1 - RELIEF_MIN) * ctx.muscle / 4.0) * (1 - 0.5 * ctx.fat / 4.0)


def cuts(ctx, k, knee_row, crotch_z):
    """(side cut, groove cut) in cubes for the leg row k (the cut at the side of the row, and the cut of the groove, before the share across the row)"""
    z = k + 0.5
    lvl = relief_level(ctx)
    t = np.clip((z - knee_row) / max(crotch_z - knee_row, 1.0), 0, 1)
    if z >= knee_row:
        full = np.sin(np.pi * t ** 0.8)                                       # fullest in the upper half
        top = np.clip((1 - t) / 0.2, 0, 1)                                    # the top of the thigh joins the shorts: no cut there
        side = TH * (1 - 0.6 * full) * top * lvl
        groove = GROOVE * np.exp(-((z - (knee_row + 2.5)) / 1.3) ** 2) * lvl
    else:
        d = knee_row - z
        side = SHIN * (0.5 + 0.5 * np.exp(-d / 5.0)) * lvl                    # a soft curve under the knee
        groove = GROOVE * 0.6 * np.exp(-((d - 0.5) / 1.0) ** 2) * lvl         # the lower edge of the knee cap
    return side, groove


def carve(ctx, g, ids, rows, knee_row, crotch_z):
    """takes cubes away at the front of the columns of the leg parts `ids` in the rows (see cuts). The width of the row and its front-most column stay."""
    from scipy.ndimage import median_filter
    cut = np.array([cuts(ctx, k, knee_row, crotch_z) for k in rows], float)
    cut = median_filter(cut, size=(3, 1), mode='nearest') if len(rows) > 2 else cut            # wide and smooth along the height
    for (side, groove), k in zip(cut, rows):
        mask = np.isin(g.lab[:, :, k], ids)
        if not mask.any() or side + groove < 0.5:
            continue
        xs = np.flatnonzero(mask.any(1))
        c, hw = (xs[0] + xs[-1] + 1) / 2.0, (xs[-1] - xs[0] + 1) / 2.0
        for x in xs:
            u = abs(x + 0.5 - c) / hw
            n = int(round(side * u ** 2 + groove * (1 - np.exp(-(u / CAP) ** 2))))
            ys = np.flatnonzero(mask[x])
            for y in ys[:max(min(n, len(ys) - 2, 2), 0)]:
                g.lab[x, y, k], g.code[x, y, k] = 0, 0
