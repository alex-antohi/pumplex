"""Rule: look parts. Forearms, fists and boots, one set for each sex, from method 1's art (STYLE-RULE.md, rule 11); the head is rule 14 (head.py).
The art is saved in look_parts.json as cubes with colour codes: the module reads no method 1 file. A part is stamped by looking each target cube
up in the base cubes: x and y are scaled by factors (forearm and fist: by muscle and fat; boot: a width factor and the foot length), the rows are
stretched to the body's height."""
from types import SimpleNamespace

import numpy as np

from .. import grid
from . import arms as arm_rule, colours, corners, cubes, head, numbers

BOOT_TOP = 3                # rows above the ankle joint (method 1: the boot is 21 rows)
ROW_M1 = 175.0              # method 1's height, cm: the base rows are its rows
BOOT_ROWS_M1 = 21
BOOT_GROW = 0.5             # the lower leg of a MakeHuman body grows about half as fast as its height; a boot that grows with the height stands out over the shin


class Base:
    """one base part (left side): cubes with x relative to the anchor, y, and z (cubes above the floor), from the runs of look_parts.json"""

    def __init__(self, runs):
        r = np.asarray(runs, int)                               # z, y, x0, x1 (exclusive), group, column
        self.z0, self.y0, self.x0 = int(r[:, 0].min()), int(r[:, 1].min()), int(r[:, 2].min())
        self.arr = np.full((int(r[:, 0].max()) - self.z0 + 1, int(r[:, 1].max()) - self.y0 + 1, int(r[:, 3].max()) - self.x0, 2), -1, np.int16)
        for z, y, xa, xb, g, c in r:
            self.arr[z - self.z0, y - self.y0, xa - self.x0:xb - self.x0] = (g, c)


def cells(base, k, cx, fx, fy, z_of):
    """the left side cubes of the base part at the target row k: (mask (NX, NY), codes (NX, NY, 2)), or None"""
    xs = np.arange(grid.NX) + grid.X0 + 0.5
    ys = np.arange(grid.NY) + grid.Y0 + 0.5
    zb = z_of(k + 0.5)
    bz = min(max(int(np.floor(zb)) - base.z0, 0), base.arr.shape[0] - 1)           # a row just outside the base repeats its edge row
    sx, sy = fx(zb), fy(zb)
    bx = np.floor((xs - cx) / sx).astype(int) - base.x0
    by = np.floor(ys / sy).astype(int) - base.y0
    okx, oky = (bx >= 0) & (bx < base.arr.shape[2]), (by >= 0) & (by < base.arr.shape[1])
    sub = np.full((grid.NX, grid.NY, 2), -1, np.int16)
    sub[np.ix_(okx, oky)] = base.arr[bz][np.ix_(by[oky], bx[okx])].transpose(1, 0, 2)
    return sub[:, :, 0] >= 0, sub


def stamp(ctx, base, rows, cx, fx, fy, z_of, part, mirror, free, extra=None):
    """put the base part into the grid, rows k of the target. cx: x of the anchor (left side, cubes; a number or a function of the row); fx, fy: base height ->
    scale; z_of: target height -> base height. A cube goes where the grid is empty or holds a label of `free`. A cube that falls into a cube of another part
    is kept in the list `extra` as (part, i, j, k, group, column), if there is one (the arm: method 1's arm and hip overlap in the straight pose)."""
    g = ctx.grid
    for k in rows:
        mask, sub = cells(base, k, cx(k) if callable(cx) else cx, fx, fy, z_of)
        if mirror:
            mask, sub = mask[::-1], sub[::-1]
        room = np.isin(g.lab[:, :, k], (0,) + tuple(free))
        if extra is not None:
            extra.extend((part, i, j, k, *sub[i, j]) for i, j in np.argwhere(mask & ~room))
        mask = mask & room
        g.lab[:, :, k][mask] = part
        g.code[:, :, k][mask] = sub[mask].astype(np.uint8)


def line(vals, knots):
    """a factor that changes in straight lines between its values at the base heights `knots`"""
    return lambda zb: float(np.interp(zb, knots, vals))


def factors(d, ctx, names=('fx', 'fy')):
    """{name: values at the knots} of the muscle and fat factors (bilinear between the 4 corners)"""
    return {m: corners(d[m], ctx.muscle, ctx.fat) for m in names}


def rows_of_part(name, d, r, elbow):
    """the target rows of a forearm (one row under method 1's lowest row, up to the elbow row) or a fist (method 1's rows and one above)"""
    if name == 'fore':
        return range(int(np.floor(d['z_min'] * r)) - 1, elbow)
    return range(int(np.floor(d['z_min'] * r)), min(int(np.ceil((d['z_max'] + 2) * r)), elbow))


def commit_upper_arms(ctx):
    """the upper arms were built whole in ctx.arm_layer: a cube goes into the grid where it is empty; a cube that falls into a cube of another part is kept
    in ctx.arm_extra, like the forearm's (nothing cuts the arm, and the arm cuts nothing)"""
    g, lay = ctx.grid, ctx.arm_layer
    for k in range(grid.NZ):
        mask = lay.lab[:, :, k] > 0
        if not mask.any():
            continue
        room = g.lab[:, :, k] == 0
        ctx.arm_extra.extend((lay.lab[i, j, k], i, j, k, *lay.code[i, j, k]) for i, j in np.argwhere(mask & ~room))
        put = mask & room
        g.lab[:, :, k][put] = lay.lab[:, :, k][put]
        g.code[:, :, k][put] = lay.code[:, :, k][put]


EDGE_WINDOW = 9         # rows: the outer edge of the forearm and fist is the median of this many rows (method 1's edge is straight, the fit leaves 1 to 2 cube teeth)


def fit_forearm_width(ctx, sc, fore, sign, wrist):
    """the forearm rows (from the wrist row up) get method 1's front width as one soft hump (rule 9, 15 December 2026): the inner x edge stays, the outer edge is cut or
    cubes are added to it (a copy of the outermost cube of each line), so that the width of the row is the table's, in whole cubes"""
    lab, code = sc.grid.lab, sc.grid.code
    mine = lab == fore
    rows = [k for k in range(wrist, mine.shape[2]) if mine[:, :, k].any()]
    if not rows:
        return
    want = np.maximum(np.round(arm_rule.fore_width_rows(ctx, np.array(rows) + 0.5)), 2).astype(int)
    elbow = int(round(ctx.lm['elbow']))
    want = want - ((np.array(rows) >= elbow - arm_rule.ELBOW_NOTCH) & (np.array(rows) < elbow))       # the elbow is narrow: the top rows of the forearm lose 1 cube on the outer side
    for k, w in zip(rows, want):
        xs = np.flatnonzero(mine[:, :, k].any(1))
        inner, outer = (xs.max(), xs.min()) if sign < 0 else (xs.min(), xs.max())
        target = inner + sign * (w - 1)                                       # the outermost x that the row may have
        if sign * (target - outer) < 0:                                       # too wide: cut the cubes outside the target
            for x in (range(outer, target) if sign < 0 else range(target + 1, outer + 1)):
                cut = lab[x, :, k] == fore
                lab[x, :, k][cut], code[x, :, k][cut] = 0, 0
        elif sign * (target - outer) > 0:                                     # too narrow: add columns like the outermost one
            for x in (range(target, outer) if sign < 0 else range(outer + 1, target + 1)):
                col = mine[outer, :, k]
                for y in np.flatnonzero(col):
                    if lab[x, y, k] == 0:
                        lab[x, y, k], code[x, y, k] = fore, code[outer, y, k]


def meet_at_elbow(ctx, sc, fore, upper, elbow):
    """no step in the front surface at the elbow (15 December 2026, a thin light line across the arm): the front of the forearm rows under the elbow row goes forward by
    1 cube per row at most from the front of the upper arm's elbow row (cubes in front of that are cut)"""
    top = np.argwhere(ctx.arm_layer.lab[:, :, elbow] == upper)
    if not len(top):
        return
    front = top[:, 1].min()
    for k in range(elbow - 1, elbow - 4, -1):
        limit = front - (elbow - k)
        cells = (sc.grid.lab[:, :, k] == fore)
        cells[:, max(limit, 0):] = False
        sc.grid.lab[:, :, k][cells] = 0
        sc.grid.code[:, :, k][cells] = 0


def smooth_outer_edge(ctx, fore, fist, sign, wrist):
    """no teeth on the outer edge of the forearm and the fist (rule 9: one smooth outline): in each row the outermost cubes are cut or added so that the
    outer x edge is the median of the EDGE_WINDOW rows around it. The fist rows (under the wrist) only get cubes added. Cubes are added only in empty cells."""
    lab, code = ctx.grid.lab, ctx.grid.code
    mine = (lab == fore) | (lab == fist)
    rows = [k for k in range(mine.shape[2]) if mine[:, :, k].any()]
    if len(rows) < 3:
        return
    edge = np.array([np.argwhere(mine[:, :, k])[:, 0].min() if sign < 0 else np.argwhere(mine[:, :, k])[:, 0].max() for k in rows])
    pad = np.pad(edge, EDGE_WINDOW // 2, mode='edge')
    target = np.array([int(np.median(pad[i:i + EDGE_WINDOW])) for i in range(len(rows))])
    for k, e, t in zip(rows, edge, target):
        if e == t:
            continue
        lines = np.unique(np.argwhere(mine[:, :, k])[:, 1])
        for y in lines:
            xs = np.argwhere(mine[:, y, k])[:, 0]
            x0 = xs.min() if sign < 0 else xs.max()
            ref = (lab[x0, y, k], code[x0, y, k])
            if sign * (t - x0) < 0:                                   # a bump: cut the cubes outside the target (not in the fist: it keeps its width)
                if k < wrist:
                    continue
                cut = np.arange(min(x0, t), t) if sign < 0 else np.arange(t + 1, x0 + 1)
                for x in cut:
                    if mine[x, y, k]:
                        lab[x, y, k], code[x, y, k] = 0, 0
            else:                                                       # a notch: add cubes out to the target, in empty cells
                add = np.arange(t, x0) if sign < 0 else np.arange(x0 + 1, t + 1)
                for x in add:
                    if lab[x, y, k] == 0:
                        lab[x, y, k], code[x, y, k] = ref[0], ref[1]


def forearm_fists(ctx):
    """the forearm (rows under the elbow row) and the fist, both sides, in method 1's shape and place. Method 1's arm and hip overlap in the straight
    pose (the arm turns out in the picture): the cubes of the arm that fall into a cube of the trunk or a leg are kept in ctx.arm_extra, and join the arm
    parts in the finished body (merge_arm_overlap). rest_abduction (rule 9) turns the arm out so that it touches nothing."""
    data = numbers('look_parts')[ctx.sex]
    elbow = int(round(ctx.lm['elbow']))
    r = ctx.height_cm / ROW_M1
    z_of = lambda zc: zc * ROW_M1 / ctx.height_cm
    ctx.arm_extra = []
    commit_upper_arms(ctx)
    sc = SimpleNamespace(grid=grid.Grid())                  # the forearm and the fist are made alone first (no trunk or leg in the way), smoothed, then committed
    for name, parts in (('fore', (colours.FORE_L, colours.FORE_R)), ('hand', (colours.FIST_L, colours.FIST_R))):
        d = data[name]
        f = factors(d, ctx)
        ox, c0 = corners(d['ox'], ctx.muscle, ctx.fat), -int(round(ctx.jx['shoulder']))
        cx = lambda k, ox=ox, c0=c0, kn=d['knots']: c0 + float(np.interp(z_of(k + 0.5), kn, ox))      # the arm's place against the joint, at each height
        for mirror, part in zip((False, True), parts):
            stamp(sc, Base(d['runs']), rows_of_part(name, d, r, elbow), cx, line(f['fx'], d['knots']), line(f['fy'], d['knots']), z_of, part, mirror,
                  (colours.FORE_L, colours.FORE_R))
    # method 1's forearm and hand overlap at the wrist: the union keeps its shape; the forearm owns it from the wrist joint up, the fist under it
    wrist = int(np.floor(ctx.lm['wrist']))
    lab = sc.grid.lab
    for fore, fist in ((colours.FORE_L, colours.FIST_L), (colours.FORE_R, colours.FIST_R)):
        both = (lab == fore) | (lab == fist)
        lab[:, :, wrist:][both[:, :, wrist:]] = fore
        lab[:, :, :wrist][both[:, :, :wrist]] = fist
        smooth_outer_edge(sc, fore, fist, -1 if fore == colours.FORE_L else 1, wrist)
        fit_forearm_width(ctx, sc, fore, -1 if fore == colours.FORE_L else 1, wrist)
        meet_at_elbow(ctx, sc, fore, colours.UPPER_L if fore == colours.FORE_L else colours.UPPER_R, elbow)
    if arm_rule.RELIEF_ON:                                        # the muscle shapes at the front of the forearm (rule 9), before it meets the body
        ks = np.flatnonzero((np.isin(lab, (colours.FORE_L, colours.FORE_R, colours.FIST_L, colours.FIST_R))).any((0, 1)))
        ks = ks[ks >= wrist]
        arm_rule.apply_relief(sc.grid, (colours.FORE_L, colours.FORE_R), ks, arm_rule.relief_depth(ctx, ks + 0.5, arm_rule.RELIEF_FORE, ctx.lm['wrist'], ctx.lm['elbow']))
    g = ctx.grid
    for k in range(grid.NZ):                                  # a cube goes where the body grid is empty; into another part's cube: kept in arm_extra
        mask = sc.grid.lab[:, :, k] > 0
        if not mask.any():
            continue
        room = g.lab[:, :, k] == 0
        ctx.arm_extra.extend((sc.grid.lab[i, j, k], i, j, k, *sc.grid.code[i, j, k]) for i, j in np.argwhere(mask & ~room))
        put = mask & room
        g.lab[:, :, k][put] = sc.grid.lab[:, :, k][put]
        g.code[:, :, k][put] = sc.grid.code[:, :, k][put]
    arms = np.array(ctx.arm_extra, int).reshape(-1, 6)
    _, last = np.unique(arms[::-1, 1:4], axis=0, return_index=True)                                  # a cube twice (forearm, then fist): the last one stays
    arms = arms[::-1][np.sort(last)][::-1]
    for fore, fist in ((colours.FORE_L, colours.FIST_L), (colours.FORE_R, colours.FIST_R)):
        mine = np.isin(arms[:, 0], (fore, fist))
        arms[mine, 0] = np.where(arms[mine, 3] >= wrist, fore, fist)
    ctx.arm_extra = arms


def merge_arm_overlap(ctx, parts):
    """adds the arm cubes that fell into a cube of another part (forearm_L, fist_L, ...) to the finished parts"""
    for pid in (colours.UPPER_L, colours.UPPER_R, colours.FORE_L, colours.FORE_R, colours.FIST_L, colours.FIST_R):
        e = ctx.arm_extra[ctx.arm_extra[:, 0] == pid]
        if not len(e):
            continue
        name = colours.PART_NAMES[pid]
        cube = e[:, 1:4] + (grid.X0, grid.Y0, grid.FLOOR_Z)
        parts[name] = dict(cubes=np.concatenate([parts[name]['cubes'], cube]), codes=np.concatenate([parts[name]['codes'], e[:, 4:6].astype(np.uint8)]))


def foot_cubes(ctx):
    """the MakeHuman foot length in cubes"""
    mesh, mm = ctx.mesh, ctx.mm
    foot = mesh['v'][(mesh['v'][:, 2] < mm['ankle']) & (mesh['arm'] < 0.5) & (mesh['v'][:, 0] > 0)]
    return float(np.ptp(foot[:, 1])) / cubes.CUBE_MM


def boots(ctx):
    d = numbers('look_parts')[ctx.sex]['boot']
    base = Base(d['runs'])
    top = int(np.floor(ctx.lm['ankle'])) + BOOT_TOP
    fy = foot_cubes(ctx) * d['length_k'] / d['length_m1']                            # the boot follows the foot length
    w = factors(d, ctx, ('fx',))['fx']
    grow = (ctx.height_cm / ROW_M1) ** BOOT_GROW                                      # as wide as the lower leg grows: slower than the height
    z_of = lambda zc: zc * BOOT_ROWS_M1 / top
    cx = -int(round(ctx.jx['ankle'])) + float(corners(d['ox'], ctx.muscle, ctx.fat))
    for mirror, shin, part in ((False, colours.SHIN_L, colours.BOOT_L), (True, colours.SHIN_R, colours.BOOT_R)):
        low = ctx.grid.lab[:, :, :top]
        low[low == shin] = 0                                                           # the boot takes the whole lower shin
        stamp(ctx, base, range(top), cx, line(w * grow, d['knots']), lambda zb: fy, z_of, part, mirror, ())


def apply(ctx):
    head.apply(ctx)
    forearm_fists(ctx)
    boots(ctx)
