"""Rule: arms. Method 1's width and depth, hanging straight, with a flat boxy cap, and the angle they turn out (STYLE-RULE.md, rule 9).
Numbers: arms.json."""
import numpy as np

from .. import grid
from . import colours, cross_section, numbers, slope

CAP_ROWS = 6                # the rows this far under the shoulder joint take the widest arm row (the deltoid cap)
SHARE = 0.5                 # a mesh triangle is arm when all its corners have at least this arm weight
SPREAD_MAX, SPREAD_STEP = 45.0, 0.5
CLEAR_BELOW_SHOULDER = 10   # cubes: the arm above this may touch the trunk (it is the shoulder)


def hang(ctx, side, start, end, n=90000):
    """arm samples of one side, turned about joint `start` so that the bone start -> end points straight down: (n,3) mm from the start joint,
    and each sample's place along the bone (0 start, 1 end). X is ours (L = -X)."""
    mesh = ctx.mesh
    J = mesh['joints']
    a, b = J[start + '_' + side], J[end + '_' + side]
    u = (b - a) / np.linalg.norm(b - a)
    centre = mesh['v'][mesh['t']].mean(1)
    mask = (mesh['arm'][mesh['t']] >= SHARE).all(1) & (np.sign(centre[:, 0]) == (1 if side == 'L' else -1))
    p = grid.sample(mesh, mask, n)
    t = ((p - a) @ u) / np.linalg.norm(b - a)
    down = np.array([0, 0, -1.0])
    ax = np.cross(u, down)
    K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]])
    R = np.eye(3) + K + K @ K / (1 + u @ down)
    out = (p - a) @ R.T
    out[:, 0] *= -1
    return out, t, float(np.linalg.norm(b - a))


def segment(ctx, side, sign, start, end, z_top, z_end, part, cap=False):
    """one arm segment as rows between the cube heights z_top and z_end; -> (rows, half widths, depths)"""
    f = numbers('arms')
    p, t, length = hang(ctx, side, start, end)
    s = (z_top - z_end) / length                                                    # cubes per mm: the bone takes method 1's length
    keep = (t >= -0.5) & (t <= 1.0 + 1.0 / max(z_top - z_end, 1)) if cap else (t >= 0.0) & (t <= 1.0)
    p = p[keep]
    fw, fd = (slope(f[m], ctx.muscle) for m in ('width', 'depth'))
    q = np.stack((fw * s * p[:, 0], fd * s * p[:, 1], z_top + s * p[:, 2]), 1)
    q = q[(q[:, 2] < z_top + 2) & (q[:, 2] > z_end - 1)]
    ks, hw, dd = grid.profile(q, cross_section.SMOOTH_ROWS)
    if cap:
        high = ks + 0.5 > z_top - CAP_ROWS * ctx.scale
        hw[high], dd[high] = hw.max(), dd.max()
        upper = ks + 0.5 > (z_top + z_end) / 2                          # no notch under the cap: from the middle of the
        hw[upper], dd[upper] = (np.maximum.accumulate(a[upper]) for a in (hw, dd))   # arm up, a row is never thinner than the one under it
    elbow_row = int(round(ctx.lm['elbow']))                                 # the elbow cuts the two segments: upper arm from here up
    keep = ks >= elbow_row if cap else ks < elbow_row
    ks, hw, dd = ks[keep], hw[keep], dd[keep]
    x = sign * int(round(ctx.jx['shoulder']))
    for i, k in enumerate(ks):
        ctx.grid.row(int(k), x, 0, max(hw[i], 1), max(dd[i] / 2, 1), max(dd[i] / 2, 1), cross_section.N, part, colours.SKIN)
    return ks, hw, dd


def apply(ctx):
    lm = ctx.lm
    ctx.fore_end = {}
    for side, sign, upper, fore in (('L', -1, colours.UPPER_L, colours.FORE_L), ('R', 1, colours.UPPER_R, colours.FORE_R)):
        ks, hw, dd = segment(ctx, side, sign, 'shoulder', 'elbow', lm['shoulder'], lm['elbow'], upper, cap=True)
        for k in range(int(ks[-1]) + 1, ctx.neck_row):                              # the flat cap up to the neck joint
            ctx.grid.row(k, sign * int(round(ctx.jx['shoulder'])), 0, max(hw[-1], 1), max(dd[-1] / 2, 1), max(dd[-1] / 2, 1), cross_section.N,
                         upper, colours.SKIN)
        ks, hw, dd = segment(ctx, side, sign, 'elbow', 'wrist', lm['elbow'], lm['wrist'], fore)
        ctx.fore_end[side] = (float(hw[0]), float(dd[0]))                            # half width and depth at the wrist


def rest_abduction(ctx):
    """the smallest turn (0.5 degree steps) at which no arm cube below the shoulder touches the trunk or a leg"""
    g = ctx.grid
    rest = np.isin(g.lab, (colours.TRUNK, colours.THIGH_L, colours.THIGH_R, colours.SHIN_L, colours.SHIN_R, colours.BOOT_L, colours.BOOT_R))
    near = rest.copy()
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                near |= np.roll(rest, (dx, dy, dz), (0, 1, 2))
    idx = np.argwhere(np.isin(g.lab, (colours.UPPER_L, colours.FORE_L, colours.FIST_L)))
    pos = idx + (grid.X0 + 0.5, grid.Y0 + 0.5, 0.5)
    shoulder = np.array([-ctx.jx['shoulder'], 0, ctx.lm['shoulder']])
    pos = pos[pos[:, 2] < shoulder[2] - CLEAR_BELOW_SHOULDER * ctx.scale] - shoulder
    for deg in np.arange(0, SPREAD_MAX, SPREAD_STEP):
        th = np.radians(deg)
        q = np.stack((pos[:, 0] * np.cos(th) + pos[:, 2] * np.sin(th), pos[:, 1], -pos[:, 0] * np.sin(th) + pos[:, 2] * np.cos(th)), 1) + shoulder
        i = np.floor(q - (grid.X0, grid.Y0, 0)).astype(int)
        ok = ((i >= 0) & (i < (grid.NX, grid.NY, grid.NZ))).all(1)
        if not near[i[ok, 0], i[ok, 1], i[ok, 2]].any():
            return float(deg)
    return SPREAD_MAX
