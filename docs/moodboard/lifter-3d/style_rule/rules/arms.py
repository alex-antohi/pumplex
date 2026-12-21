"""Rule: arms. Method 1's width and depth, hanging straight, with a flat boxy cap, and the angle they turn out (STYLE-RULE.md, rule 9).
The upper arm width and depth factors are per sex, by muscle and fat, at the elbow end and at the shoulder end (rule 16).
Numbers: trunk_arm.json."""
import numpy as np
from scipy.ndimage import gaussian_filter1d, median_filter

from .. import grid
from . import calm, colours, corners, cross_section, numbers
from .outline import m1_height

CAP_ROWS = 3                # the rows this far under the shoulder joint take the widest arm row (the deltoid cap)
SHARE = 0.5                 # a mesh triangle is arm when all its corners have at least this arm weight
MIDDLE = (0.15, 0.7)        # the part of the upper arm (from the elbow) whose median MakeHuman size is the arm's reference size
SPREAD_MAX, SPREAD_STEP = 45.0, 0.5
TOP_ROUND = (0.5, 0.62, 0.73, 0.82, 0.89, 0.94, 0.98, 1.0)      # width of the last 8 rows of the upper arm (top row first), against the cap: the round corner of method 1's shoulder (front view)
CORNER_ROWS_MIN, CORNER_WIDTH = 2, 6     # the round corner is as many rows high as the arm is wider than CORNER_WIDTH cubes (2 to 8 rows): a thin arm has a small corner, so its shoulder stays square (method 1's M00, F00)
ARM_TOP_BELOW_NECK = 3      # the top row of the arm is this many rows under the neck row: the shirt shows above it (method 1: arm top 104, trunk top 108)
DELTOID_MIN = 0.2          # the share of the deltoid width (over the arm width under it) that muscle 0 keeps
WIDTH_SMOOTH = 4.0          # gaussian, along the height, on the half width of the upper arm (before the round top)
# relief (rule 9): the muscle shapes at the front, cubes deep at muscle 4 and fat 0: (place, width in rows, depth). Place: 0 at the lower joint of the part, 1 at the upper joint.
RELIEF_ON = True
ELBOW_NOTCH = 1            # rows: the outer edge of the top row of the forearm goes in by 1 cube (the elbow is narrow; method 1); the width table is already narrow at the upper arm's lowest rows
ELBOW_MIN = 0.6             # the elbow groove is small but real at every muscle and fat (method 1's M00, F00 and F40 show the elbow)
RELIEF_UPPER = ((0.90, 3.0, 1.0), (0.70, 2.5, -1.4), (0.46, 4.5, 1.2), (0.0, 2.5, -1.8, ELBOW_MIN))          # deltoid, the groove under it, biceps, the elbow groove (a fourth number: the share that every body keeps)
RELIEF_FORE = ((0.78, 4.0, 1.0), (0.04, 2.0, -1.4), (1.0, 2.5, -1.8, ELBOW_MIN))                                  # fullest under the elbow, the step at the wrist, the elbow groove
RELIEF_MIN = 0.1            # the share of the relief that muscle 0 keeps (fat 4 halves it again)
TOP_OVERLAP = 2             # cubes: how far the inner side of the arm top goes into the trunk (the arm cubes there are kept in ctx.arm_extra)
LEVEL_TOLERANCE = 0.5       # cubes: how far the turned top of the arm may be above its inner top cube (the cubes are not on the grid after they turn)
CURVE_SMOOTH = 0.8          # gaussian along the height, like the calf (rule 22)
SHOULDER_GAP = 6            # cubes: the widest air column between shoulder and arm that trunk cubes fill (short fat men have the widest one)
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


def centre_x(ctx, sign, k, hw, slide):
    """the x of the arm row at height k: under the shoulder joint, but moved out (slide) so that it does not cut into the trunk row"""
    x = ctx.jx['shoulder']
    if slide:
        xs = np.argwhere(ctx.grid.lab[:, :, k] == colours.TRUNK)[:, 0] + grid.X0
        if len(xs):
            x = max(x, (xs.max() + 1 if sign > 0 else -xs.min()) + hw)
    return sign * int(round(x))


def segment(ctx, side, sign, start, end, z_top, z_end, part, cap=False):
    """one arm segment as rows between the cube heights z_top and z_end; -> (rows, half widths, depths)"""
    f = numbers('trunk_arm')[ctx.sex]['arm']
    p, t, length = hang(ctx, side, start, end)
    s = (z_top - z_end) / length                                                    # cubes per mm: the bone takes method 1's length
    keep = (t >= -0.5) & (t <= 1.0 + 1.0 / max(z_top - z_end, 1)) if cap else (t >= 0.0) & (t <= 1.0)
    p = p[keep]
    low, high = ({m: float(corners(f[m][end], ctx.muscle, ctx.fat)) for m in ('width', 'depth')} for end in ('low', 'high'))
    z = z_top + s * p[:, 2]
    fw, fd = low['width'], low['depth']                                             # the forearm keeps the factor of the elbow
    q = np.stack((fw * s * p[:, 0], fd * s * p[:, 1], z), 1)
    q = q[(q[:, 2] < z_top + 2) & (q[:, 2] > z_end - 1)]
    ks, hw, dd = grid.profile(q, cross_section.SMOOTH_ROWS)
    if cap:
        # the MakeHuman arm gets thin and lumpy where it meets the shoulder, so only its size in the middle is used: the rows then change in a
        # straight line from the factor at the elbow to the factor at the shoulder (no lumps)
        mid = (ks + 0.5 > z_end + MIDDLE[0] * (z_top - z_end)) & (ks + 0.5 < z_end + MIDDLE[1] * (z_top - z_end))
        ref = np.median(hw[mid]) / low['width'], np.median(dd[mid]) / low['depth']
        ks = np.arange(int(round(ctx.lm['elbow'])), int(np.ceil(z_top)))
        up = np.clip((ks + 0.5 - z_end) / (z_top - z_end), 0, 1)
        hw, dd = (ref[i] * (low[m] + (high[m] - low[m]) * up) for i, m in enumerate(('width', 'depth')))
        cap_rows = ks + 0.5 > z_top - CAP_ROWS * ctx.scale
        share = DELTOID_MIN + (1 - DELTOID_MIN) * ctx.muscle / 4.0               # the deltoid bulge grows with the muscle: thin arms have an even edge
        base = np.median(hw[~cap_rows & (ks + 0.5 > (z_top + z_end) / 2)])
        bulge = (hw.max() - base) * share
        hw[cap_rows], dd[cap_rows] = base + bulge, dd.max()
        if bulge < 1.0:                                                       # less than a cube of deltoid: no bump, the upper half of the arm has one even width
            hw[ks + 0.5 > (z_top + z_end) / 2] = base
        upper = ks + 0.5 > (z_top + z_end) / 2                          # no notch under the cap: from the middle of the
        hw[upper], dd[upper] = (np.maximum.accumulate(a[upper]) for a in (hw, dd))   # arm up, a row is never thinner than the one under it
    elbow_row = int(round(ctx.lm['elbow']))                                 # the elbow cuts the two segments: upper arm from here up
    keep = ks >= elbow_row if cap else ks < elbow_row
    ks, hw, dd = ks[keep], hw[keep], dd[keep]
    front = back = dd / 2
    if cap:                                                                 # rule 9: the cap up to just under the neck, round in both views
        top = ctx.neck_row - ARM_TOP_BELOW_NECK
        more = np.arange(int(ks[-1]) + 1, top + 1)
        ks, hw, dd = np.concatenate([ks, more]), np.concatenate([hw, np.full(len(more), hw[-1])]), np.concatenate([dd, np.full(len(more), dd[-1])])
        ks, hw, dd = ks[ks <= top], hw[ks <= top], dd[ks <= top]
        front, back = curve_reach(ctx, ks + 0.5)
        W = np.maximum(np.round(width_rows(ctx, ks + 0.5)), 2)                # method 1's front width, whole cubes: the widest place is the shoulder, the arm gets narrower down to the elbow
        n = min(len(W), len(TOP_ROUND))                                       # the last rows: the outer edge goes in by `o` cubes: at least 1 cube every 2 rows (no wall over 2 rows
        o = np.zeros(len(W))                                                  # high) and by the TOP_ROUND ratio of the width
        j = np.arange(1, n + 1)                                               # 1 at the lowest taper row ... n at the top row
        m = int(np.clip(round(W.max() / ctx.scale) - CORNER_WIDTH, CORNER_ROWS_MIN, n))         # the rows of the corner, by the arm width
        ratio = np.array(TOP_ROUND[::-1])[-n:] if m == n else np.interp(np.arange(1, m + 1) / m, np.arange(1, n + 1) / n, np.array(TOP_ROUND[::-1])[-n:])
        o[len(W) - m:] = np.maximum(np.arange(1, m + 1) // 2, np.round((1 - ratio) * W[len(W) - m:]))
        o = np.maximum.accumulate(o)
        o = np.where(ks <= int(np.floor(ctx.lm['shoulder'])), np.minimum(o, W // 2 - 1), o)     # the shoulder joint stays inside the upper arm (rule 12): up to its row, its cell is 1 cube in
        o = np.minimum(o, W - 2)                                              # a row is at least 2 cubes wide
        over = np.zeros(len(W))                                               # the top rows: the inner side goes 1, then 2 cubes into the trunk (a ramp): no gap after the arm turns
        over[len(W) - n:] = np.minimum(TOP_OVERLAP, j // 2)
        inner = W // 2 + over                                                 # cubes from the axis: only the outer side of the top is round, the inner side stays full, against the trunk
        outer = W - W // 2 - o
        hw, dd, centre = (inner + outer) / 2.0 + 0.01, front + back, (outer - inner) / 2.0
    for i, k in enumerate(ks):
        ctx.arm_layer.row(int(k), centre_x(ctx, sign, int(k), hw[i], False) + (sign * centre[i] if cap else 0), 0, max(hw[i], 1), max(front[i], 1), max(back[i], 1),
                          cross_section.N, part, colours.SKIN)
    if cap and RELIEF_ON:
        apply_relief(ctx.arm_layer, [part], ks, relief_depth(ctx, ks + 0.5, RELIEF_UPPER, ctx.lm['elbow'], ctx.lm['shoulder']), skip_top=len(TOP_ROUND))
    return ks, hw, dd


def width_rows(ctx, z):
    """the width in cubes of the upper arm at the heights z (row middles): method 1's front picture, soft, by sex, muscle and fat (rule 9); the rows are placed with
    method 1's height, the width grows with the body size"""
    tab = numbers('arm_width')
    heights = np.array(tab['heights'], float)
    h = np.clip(m1_height(ctx, np.asarray(z, float)), heights[0], heights[-1])
    table = np.array([corners({c: tab[ctx.sex][c][i] for c in tab[ctx.sex] if not c.startswith('fore_')}, ctx.muscle, ctx.fat) for i in range(len(heights))])
    return np.interp(h, heights, table) * ctx.scale


def fore_width_rows(ctx, z):
    """the width in cubes of the forearm at the heights z: method 1's front picture as one hump (the widths change direction only at the elbow, the fullest place just
    under it and the wrist), by sex, muscle and fat"""
    tab = numbers('arm_width')
    heights = np.array(tab['fore_heights'], float)
    h = np.clip(m1_height(ctx, np.asarray(z, float)), heights[0], heights[-1])
    table = np.array([corners({c[5:]: tab[ctx.sex][c][i] for c in tab[ctx.sex] if c.startswith('fore_')}, ctx.muscle, ctx.fat) for i in range(len(heights))])
    return np.interp(h, heights, table) * ctx.scale


def curve_reach(ctx, z):
    """(front reach, back reach) in cubes of the upper arm at the heights z (row middles): method 1's side view, smooth, by sex, muscle and fat (rule 9);
    the rows are placed with method 1's height (the joints are the anchors, as for the calf)"""
    tab = numbers('arm_curve')
    heights = np.array(tab['heights'], float)
    h = np.clip(m1_height(ctx, np.asarray(z, float)), heights[0], heights[-1])
    out = []
    for edge in ('front', 'back'):
        table = np.array([corners({c: tab[ctx.sex][c][edge][i] for c in tab[ctx.sex]}, ctx.muscle, ctx.fat) for i in range(len(heights))])
        reach = np.interp(h, heights, table) * ctx.scale
        out.append(np.maximum(gaussian_filter1d(reach, CURVE_SMOOTH, mode='nearest') if reach.size > 2 else reach, 1))
    return out[0], out[1]


def apply(ctx):
    lm = ctx.lm
    ctx.arm_layer = grid.Grid()                    # the arm is built whole in its own layer: the trunk and the legs cannot cut it (rule 11 puts it in the body)
    for side, sign, upper in (('L', -1, colours.UPPER_L), ('R', 1, colours.UPPER_R)):                    # the forearm and the fist are rule 11
        segment(ctx, side, sign, 'shoulder', 'elbow', lm['shoulder'], lm['elbow'], upper, cap=True)


def level_shoulder(parts, joints, deg, short_rows=()):
    """the shoulder line in the turned pose (rule 9). Turning the arm by `deg` about the shoulder joint lifts its outer top, so the cubes of the upper arm whose
    turned height is above the turned height of the top row's inner cube are taken away: the line over the shoulder never goes up again. Then the outer ends of
    the trunk go down from the neck in an even slope of 1 cube per row (the trapezius) and end at that height: neck, shoulder and arm are one line."""
    if 'shoulder_L' not in joints:
        return
    t = np.radians(deg)
    trunk = parts.get('trunk', dict(cubes=np.zeros((0, 3), int), codes=np.zeros((0, 2), np.uint8)))
    cut = np.zeros(len(trunk['cubes']), bool)
    rows = []
    for side, sign in (('L', -1), ('R', 1)):
        part = parts['upper_arm_' + side]
        c = part['cubes']
        sx, sz = joints['shoulder_' + side][0], joints['shoulder_' + side][2]
        d, h = sign * (c[:, 0] + 0.5 - sx), c[:, 2] + 0.5 - sz                  # d: outward from the joint; h: up from it
        top = c[:, 2] == c[:, 2].max()
        z = h * np.cos(t) + d * np.sin(t)
        z0 = z[top & (d == d[top].min())].max()
        keep = (z <= z0 + LEVEL_TOLERANCE) | (h < 0)
        part['cubes'], part['codes'] = c[keep], part['codes'][keep]
        row0 = int(np.floor(sz + z0))                                           # the row of the turned top cube at the trunk: the slope ends here
        rows.append(row0)
        tc = trunk['cubes']
        at = tc[tc[:, 2] == row0, 0]
        if not len(at):
            continue
        above = tc[:, 2] > row0
        edge = at.min() + (tc[:, 2] - row0) if sign < 0 else at.max() - (tc[:, 2] - row0)
        cut |= above & ((tc[:, 0] < edge) if sign < 0 else (tc[:, 0] > edge))
    if 'trunk' not in parts:
        return
    trunk['cubes'], trunk['codes'] = trunk['cubes'][~cut], trunk['codes'][~cut]
    fill_shoulder_gap(trunk, parts, joints, rows, short_rows)
    if 'j_belt' in joints and rows:
        even_trunk_sides(trunk, int(np.floor(joints['j_belt'][2])), min(rows) - 1, short_rows)
        calm.armpit(trunk, min(rows) - 1)


PLAIN = 2                       # the colour column of a cube without a drawn line (0 and 1 are the line tones)


def widen(c, code, row, sign, by, xs=None, short=False):
    """the row `row` (a mask) grows `by` cubes to the side `sign` and stays round: every depth line grows from its own outer end, so the shape of the edge moves out as it
    is (lines filled up to one edge made a box, and its corners stuck out as spikes in a turned view). The front view keeps the colours it had with every line filled: in each
    column the front cube takes the code of the front line that reached it (`code` is changed for a front cube that was there before). xs: the columns that line was filled
    out to (None: from its own end). short: the row holds an ab bar, which keeps its length: the new front columns are plain -> (new cubes, their codes: copies of each line's outer cube)"""
    ys, line = np.unique(c[row, 1], return_inverse=True)
    idx = np.flatnonzero(row)
    order = np.lexsort((sign * c[idx, 0], line))
    ends = idx[order][np.r_[line[order][1:] != line[order][:-1], True]]          # the outer cube of each depth line
    new = np.repeat(c[ends], by, 0)
    new[:, 0] += sign * np.tile(np.arange(1, by + 1), len(ends))
    new_code = np.repeat(code[ends], by, 0)
    front = idx[c[idx, 1] == ys[0]]
    end = c[ends[0]]                                                             # the outer cube of the front line
    fill = end[0] + sign * np.arange(1, int((sign * c[ends, 0]).max() - sign * end[0]) + by + 1) if xs is None else xs      # the line, filled to the new edge
    shown = {int(x): code[ends[0]].copy() for x in fill}                         # column -> the code the front view showed there
    for x in np.unique(np.r_[c[idx, 0], fill]):
        on = idx[c[idx, 0] == x]
        if len(on):
            first = on[np.argmin(c[on, 1])]
            if int(x) not in shown or c[first, 1] < ys[0]:
                shown[int(x)] = code[first].copy()
    if short and code[ends[0]][1] < PLAIN:                                      # the front line ends in the bar
        own = {}
        for i in idx[np.argsort(c[idx, 1], kind='stable')]:
            own.setdefault(int(c[i, 0]), code[i].copy())
        plain = np.array((code[ends[0]][0], PLAIN), code.dtype)
        shown = {x: own.get(x, plain) for x in shown}
    for x, want in shown.items():
        mine = np.flatnonzero(new[:, 0] == x)
        old = idx[c[idx, 0] == x]
        best_new = mine[np.argmin(new[mine, 1])] if len(mine) else None
        best_old = old[np.argmin(c[old, 1])] if len(old) else None
        if best_new is not None and (best_old is None or new[best_new, 1] < c[best_old, 1]):
            new_code[best_new] = want
        elif best_old is not None:
            code[best_old] = want
    return new, new_code


def fill_shoulder_gap(trunk, parts, joints, rows, short_rows=()):
    """no air column between the inner side of the upper arm and the outer end of the trunk, from the shoulder joint row up to the slope (15 December 2026: a notch of 3 cubes
    in the shoulder line when the arm is narrower than the trunk's shoulder): the row grows by the width of the gap (widen: it stays round)"""
    new_c, new_code = [trunk['cubes']], [trunk['codes']]
    c, code = trunk['cubes'], trunk['codes']
    for (side, sign), top in zip((('L', -1), ('R', 1)), rows):
        a = parts['upper_arm_' + side]['cubes']
        for z in range(int(np.floor(joints['shoulder_' + side][2])), top + 1):
            ar, tr = a[:, 2] == z, c[:, 2] == z
            if not ar.any() or not tr.any():
                continue
            xi = a[ar, 0].max() if sign < 0 else a[ar, 0].min()                 # the inner cell of the arm
            te = c[tr, 0].min() if sign < 0 else c[tr, 0].max()                 # the outer cell of the trunk
            xs = np.arange(xi + 1, te) if sign < 0 else np.arange(te + 1, xi)
            if not 0 < len(xs) <= SHOULDER_GAP:
                continue
            add_c, add_code = widen(c, code, tr, sign, len(xs), xs, short=z in short_rows)
            new_c.append(add_c)
            new_code.append(add_code)
    trunk['cubes'], trunk['codes'] = np.concatenate(new_c), np.concatenate(new_code)


def even_trunk_sides(trunk, low, high, short_rows=()):
    """the side edges of the trunk (rule 9, 15 December 2026): from the belt row `low` to the row `high` under the shoulder slope, the outer x edge of each row is the median
    of the 7 rows around it, so the shirt edge is one even line (a slope of the waist stays, a lump of 1 to 3 rows goes). A lump is cut at the edge; a notch grows out (widen)."""
    c, code = trunk['cubes'], trunk['codes']
    zs = np.arange(low, high + 1)
    if len(zs) < 7:
        return
    new_c, new_code = [c], [code]
    drop = np.zeros(len(c), bool)
    for sign in (-1, 1):
        edge = np.array([(c[c[:, 2] == z, 0].min() if sign < 0 else c[c[:, 2] == z, 0].max()) if (c[:, 2] == z).any() else 0 for z in zs])
        pad = np.pad(edge, 3, mode='edge')
        target = np.array([int(np.median(pad[i:i + 7])) for i in range(len(zs))])
        for z, e, t in zip(zs, edge, target):
            if e == t:
                continue
            row = c[:, 2] == z
            if sign * (t - e) < 0:                                              # a bump: cut the cubes outside the target
                drop |= row & ((c[:, 0] < t) if sign < 0 else (c[:, 0] > t))
            else:                                                               # a notch: the row grows out to the target
                add_c, add_code = widen(c, code, row, sign, abs(int(t - e)), short=int(z) in short_rows)
                new_c.append(add_c)
                new_code.append(add_code)
    out_c, out_code = np.concatenate(new_c), np.concatenate(new_code)
    keep = np.concatenate([~drop, np.ones(len(out_c) - len(c), bool)])
    trunk['cubes'], trunk['codes'] = out_c[keep], out_code[keep]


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
    extra = ctx.arm_extra[np.isin(ctx.arm_extra[:, 0], (colours.UPPER_L, colours.FORE_L, colours.FIST_L)), 1:4]          # arm cubes that overlap the hip (rule 11)
    idx = np.concatenate([idx, extra])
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


def relief_depth(ctx, z, shapes, lower, upper):
    """the relief at the heights z: the sum of the smooth bumps `shapes` placed between the joint heights lower and upper (cubes); muscle and fat set the size"""
    share = (RELIEF_MIN + (1 - RELIEF_MIN) * ctx.muscle / 4.0) * (1 - 0.5 * ctx.fat / 4.0)
    z = np.asarray(z, float)
    return ctx.scale * sum(max(share, ms[0] if ms else 0.0) * a * np.exp(-0.5 * ((z - (lower + c * (upper - lower))) / w) ** 2) for c, w, a, *ms in shapes)


def apply_relief(g, ids, rows, depth, skip_top=0):
    """depth only: in each row of `rows`, each column x of the cubes labelled `ids` gets its front moved by round(depth * weight) cubes, the weight being 1 in the
    middle of the row and 0 at its sides (a parabola): the width of the row does not change. A negative depth takes cubes away (2 stay in the column)"""
    depth = median_filter(np.round(depth), size=5, mode='nearest')            # whole cubes, and no feature of 1 or 2 rows: wide and smooth
    lut = np.zeros(256, bool)                                                   # one lookup table in place of np.isin in every row (speed)
    lut[list(ids)] = True
    for k, d in zip(rows, depth):
        mask = lut[g.lab[:, :, k]]
        if not mask.any() or abs(d) < 0.5:
            continue
        xs = np.flatnonzero(mask.any(1))
        c, hw = (xs[0] + xs[-1] + 1) / 2.0, (xs[-1] - xs[0] + 1) / 2.0
        for x in xs:
            n = int(round(d * max(0.0, 1 - ((x + 0.5 - c) / hw) ** 2)))
            ys = np.flatnonzero(mask[x])
            if n > 0:
                ref = (g.lab[x, ys[0], k], g.code[x, ys[0], k])
                for y in range(ys[0] - n, ys[0]):
                    if g.lab[x, y, k] == 0:
                        g.lab[x, y, k], g.code[x, y, k] = ref
            elif n < 0:
                for y in ys[:max(min(-n, len(ys) - 2), 0)]:
                    g.lab[x, y, k], g.code[x, y, k] = 0, 0
    rows = list(rows)                                                           # no tooth: a front that is out for 1 row only is cut back to its neighbours
    used = np.flatnonzero(lut[g.lab[:, :, rows]].any((1, 2))) if rows else []   # only the columns that hold the part
    for x in used:
        front = {}
        for k in rows:
            ys = np.flatnonzero(lut[g.lab[x, :, k]])
            if len(ys):
                front[k] = ys[0]
        for k in rows:
            if k - 1 in front and k + 1 in front and k in front and front[k] < min(front[k - 1], front[k + 1]):
                for y in range(front[k], min(front[k - 1], front[k + 1])):
                    if lut[g.lab[x, y, k]]:
                        g.lab[x, y, k], g.code[x, y, k] = 0, 0
    steps = list(rows)[:len(rows) - skip_top] if skip_top else list(rows)       # the front of a column goes in or out by 1 cube per row at most (a step of 2 is a thin light line in the picture)
    for x in used:
        front = {}
        for k in steps:
            ys = np.flatnonzero(lut[g.lab[x, :, k]])
            if len(ys):
                front[k] = int(ys[0])
        ks = sorted(front)
        want = dict(front)
        for a, b in zip(ks, ks[1:]):
            if b == a + 1:
                want[b] = min(max(want[b], want[a] - 1), want[a] + 1)
        for a, b in zip(ks[::-1], ks[::-1][1:]):
            if b == a - 1:
                want[b] = min(max(want[b], want[a] - 1), want[a] + 1)
        for k in ks:
            if want[k] < front[k]:                                               # too far back: fill the cells in front, like the front cube
                ref = (g.lab[x, front[k], k], g.code[x, front[k], k])
                for y in range(want[k], front[k]):
                    if g.lab[x, y, k] == 0:
                        g.lab[x, y, k], g.code[x, y, k] = ref
            elif want[k] > front[k]:                                             # too far forward: cut
                for y in range(front[k], want[k]):
                    if lut[g.lab[x, y, k]]:
                        g.lab[x, y, k], g.code[x, y, k] = 0, 0
