"""The posed body in whole cubes, without Blender (ticket 14). render_blender.py draws it, shoulders.py checks it."""
import numpy as np

SUB = 3
SPIKE = 2          # level() and join(): most rows they take away from a column
SEAM = 8           # join(): rows under the top of the arm in which a hole between trunk side and arm is closed
TURN = 8.0         # shifts(): a part that turns less than this (degrees) is moved in whole cubes, not resampled
HOLD = .6          # shifts(): how far (cubes) the exact value must be from the shift of now before the shift changes
UNITS = (('head', 'chest', 'belly', 'pelvis'), ('thigh_L', 'shin_L', 'shoe_L', 'thigh_R', 'shin_R', 'shoe_R'))
GROUPS = {'armL': ('hand_L', 'forearm_L', 'upper_arm_L', 'shoulder_cap_L'), 'armR': ('hand_R', 'forearm_R', 'upper_arm_R', 'shoulder_cap_R'),
          'trunk': ('chest', 'belly', 'pelvis'), 'head': ('head',), 'legL': ('shoe_L', 'shin_L', 'thigh_L'), 'legR': ('shoe_R', 'shin_R', 'thigh_R')}
# name in the picture's mesh: the names blender_render.py knows
NAME = {'hand_L': 'fist_L', 'hand_R': 'fist_R', 'shoulder_cap_L': 'upper_arm_L', 'shoulder_cap_R': 'upper_arm_R'}


def resample(parts):
    """parts = [(name, cubes, codes, M 4x4 rest -> posed)] -> (cubes (n,3), code id (n), part index (n)) on the whole-cube grid"""
    data, lo, hi = [], [], []
    for _, cubes, codes, M in parts:
        a, b = cubes.min(0) - 1, cubes.max(0) + 2
        index = np.full(tuple(b - a), -1, np.int32)
        index[tuple((cubes - a).T)] = codes[:, 0].astype(np.int32) * 256 + codes[:, 1]
        inv = np.linalg.inv(M)
        data.append((index, a, inv))
        corner = np.array([[x, y, z, 1.0] for x in (a[0], b[0]) for y in (a[1], b[1]) for z in (a[2], b[2])]) @ M.T
        lo.append(corner[:, :3].min(0)); hi.append(corner[:, :3].max(0))
    lo, hi = np.floor(np.min(lo, 0)).astype(int), np.ceil(np.max(hi, 0)).astype(int)
    grid = np.stack(np.meshgrid(*[np.arange(lo[i], hi[i]) for i in range(3)], indexing='ij'), -1).reshape(-1, 3)
    off = (np.arange(SUB) + .5) / SUB
    code = np.full((len(grid), SUB ** 3), -1, np.int32)
    part = np.full((len(grid), SUB ** 3), -1, np.int8)
    for s, o in enumerate([(x, y, z) for x in off for y in off for z in off]):
        p = grid + o
        for k, (index, a, inv) in enumerate(data):
            q = np.floor(p @ inv[:3, :3].T + inv[:3, 3] + 1e-7).astype(int) - a
            ok = np.all((q >= 0) & (q < index.shape), axis=1) & (part[:, s] < 0)
            i = np.nonzero(ok)[0]
            c = index[tuple(q[i].T)]
            code[i[c >= 0], s] = c[c >= 0]
            part[i[c >= 0], s] = k
    there = (code >= 0).sum(1) * 2 > SUB ** 3
    code, part, grid = code[there], part[there], grid[there]
    most = lambda a: (lambda kinds: kinds[np.argmax(np.stack([(a == k).sum(1) for k in kinds], 1), axis=1)])(np.unique(a[a >= 0]))
    # a drawn line is 1 cube high and can lose the majority: a third of the samples is enough for it
    lines = np.where(is_line(code), code, -1)
    plain = most(code)
    if (lines >= 0).any():
        plain = np.where((lines >= 0).sum(1) * 3 >= SUB ** 3, most(np.where((lines >= 0).any(1, keepdims=True), lines, 0)), plain)
    return grid, plain, most(part.astype(np.int32))


def even(cubes, code, part, rows_=7):
    """render/turn.py `even` without scipy: per depth layer the left and right edge, row by row, without in-and-out steps. A row with a gap in it is left as it is."""
    out = []
    for y in np.unique(cubes[:, 1]):
        m = np.nonzero(cubes[:, 1] == y)[0]
        zs = np.unique(cubes[m, 2])
        rows = [m[cubes[m, 2] == z] for z in zs]
        one = [np.ptp(cubes[r, 0]) + 1 == len(r) for r in rows]
        edge = []
        for f in (np.min, np.max):
            v = np.array([f(cubes[r, 0]) for r in rows])
            pad = np.pad(v, rows_ // 2, mode='edge')
            edge.append(np.median(np.lib.stride_tricks.sliding_window_view(pad, rows_), axis=1).astype(int))
        for z, r, ok, a, b in zip(zs, rows, one, *edge):
            if not ok:
                out += [(cubes[i], code[i], part[i]) for i in r]
                continue
            for x in range(a, b + 1):
                i = r[np.argmin(abs(cubes[r, 0] - x))]
                out.append((np.array([x, y, z]), code[i], part[i]))
    return np.array([o[0] for o in out]), np.array([o[1] for o in out]), np.array([o[2] for o in out])


def level(cubes, trunk, sign):
    """which upper arm cubes stay (sign: +1 for the arm on the +X side). The line over the shoulder is the highest row of trunk and upper arm, column by column from
    the trunk column next to the arm outward. Only a bump of one or two columns above that line is taken away, and at most SPIKE rows of it: the round top stays."""
    ax = cubes[:, 0] * sign
    xs = range(ax.min() - 1, ax.max() + 1)
    top = shoulder_line(cubes, trunk, sign)
    low = np.lib.stride_tricks.sliding_window_view(np.pad(top, 1, mode='edge'), 3).min(1)
    opened = np.lib.stride_tricks.sliding_window_view(np.pad(low, 1, mode='edge'), 3).max(1)          # opening: bumps of 1 or 2 columns are gone, the rest is as before
    most = np.maximum(opened, top - SPIKE)
    return cubes[:, 2] <= most[ax - xs[0]]


def shoulder_line(cubes, trunk, sign):
    """highest row of trunk and arm per column, from the trunk column next to the arm to the outer end of the arm"""
    ax, tx = cubes[:, 0] * sign, trunk[:, 0] * sign
    line = []
    for x in range(ax.min() - 1, ax.max() + 1):
        z = np.concatenate([cubes[ax == x, 2], trunk[tx == x, 2]])
        line.append(z.max() if len(z) else line[-1] if line else cubes[:, 2].max())
    return np.array(line)


def join(cubes, look, trunk, sign, top):
    """upper arm and trunk as one shoulder. cubes are the upper arm, look one value per cube (colour code and part) -> (cubes, look).
    1. The inner point goes: the arm is not higher than the trunk's row next to it, but loses SPIKE rows at most.
    2. The top line from the middle of the body outward does not go down and then up again: the empty cells are filled with arm cubes.
    3. A hole between trunk side and arm just under that line is filled the same way."""
    ax, tx = cubes[:, 0] * sign, trunk[:, 0] * sign
    beside = trunk[tx == ax.min() - 1, 2]
    cap = max(beside.max() if len(beside) else trunk[:, 2].max(), top - SPIKE)          # top: the arm before level()
    cubes, look, ax = cubes[cubes[:, 2] <= cap], look[cubes[:, 2] <= cap], ax[cubes[:, 2] <= cap]
    new, kinds = [], []

    def fill(x, z):          # a cell of the front picture: depth and colour from the nearest arm column, at this row or the nearest one
        col = np.nonzero(ax == ax[ax >= x].min())[0]
        row = cubes[col, 2]
        for i in col[row == row[np.argmin(abs(row - z))]]:
            new.append((x * sign, cubes[i, 1], z)); kinds.append(look[i])

    line = np.array([np.concatenate([cubes[ax == x, 2], trunk[tx == x, 2], [-10 ** 6]]).max() for x in range(0, ax.max() + 1)])
    full = np.minimum(np.maximum.accumulate(line), np.maximum.accumulate(line[::-1])[::-1])
    for x in np.nonzero(full > line)[0]:
        for z in range(max(line[x] + 1, full[x] - SEAM), full[x] + 1):
            fill(x, z)
    for z in range(cap, cap - SEAM, -1):
        a, t = ax[cubes[:, 2] == z], tx[(trunk[:, 2] == z) & (tx >= 0)]
        if not len(a) or not len(t):
            continue
        there = set(a.tolist()) | set(t.tolist())
        holes = [x for x in range(t.max() + 1, a.min()) if x not in there]
        if not holes:
            break
        for x in holes:
            if not (x < len(full) and line[x] < z <= full[x]):          # step 2 has it already
                fill(x, z)
    if new:
        cubes, look = np.vstack([cubes, np.array(new)]), np.concatenate([look, np.array(kinds)])
    return cubes, look


def is_line(code):
    """code id (group * 256 + column) -> a drawn detail line of the trunk: a darker tone of the shirt or of the skin"""
    return (code >= 0) & np.isin(code // 256, (1, 4)) & (code % 256 < 2)


def shifts(rest, frames):
    """frames = the fk result of every track frame, in order (a cycle) -> per frame {part name: (n,3) whole-cube shift of every cube of that part}.
    A part of UNITS that turns less than TURN degrees in every frame is not resampled: its cubes move as they are. A lean moves each row (the same z) by whole cubes
    in x and y, a unit moves by one whole number in z. A shift changes only when the exact value is more than HOLD away from it, also over the end of the cycle."""
    calm = lambda n: all(np.trace(R['parts'][n][:3, :3]) >= 1 + 2 * np.cos(np.radians(TURN)) for R in frames)
    out = [{} for _ in frames]
    for unit in UNITS:
        names = [n for n in unit if n in rest and calm(n)]
        if not names:
            continue
        cubes = np.vstack([rest[n][0] for n in names])
        p = cubes + .5
        rows, row = np.unique(cubes[:, 2], return_inverse=True)
        move = [np.vstack([(rest[n][0] + .5) @ R['parts'][n][:3, :3].T + R['parts'][n][:3, 3] for n in names]) - p for R in frames]
        side = hold(np.array([[m[row == i, :2].mean(0) for i in range(len(rows))] for m in move]))          # (frames, rows, x y)
        up = hold(np.array([m[:, 2].mean() for m in move]))
        for f in range(len(frames)):
            whole = np.column_stack([side[f][row], np.full(len(cubes), up[f])])
            for n, part in zip(names, np.split(whole, np.cumsum([len(rest[n][0]) for n in names])[:-1])):
                out[f][n] = part
    return out


def hold(exact):
    """(frames, ...) exact shifts -> whole numbers that do not go to and fro"""
    now, out = np.zeros(exact.shape[1:], int), np.zeros(exact.shape, int)
    for _ in range(2):          # the second round starts where the cycle ends
        for f, v in enumerate(exact):
            now = np.where(abs(v - now) > HOLD, np.rint(v).astype(int), now)
            out[f] = now
    return out


def group_picture(rest, R, names, shift):
    """-> (cubes, code id, part index in names) of one group on the grid: moved as they are when `shift` has all its parts, else resampled"""
    if all(n in shift for n in names):
        cubes = np.vstack([rest[n][0] + shift[n] for n in names])
        code = np.concatenate([rest[n][1][:, 0].astype(np.int32) * 256 + rest[n][1][:, 1] for n in names])
        return cubes, code, np.concatenate([np.full(len(rest[n][0]), i) for i, n in enumerate(names)])
    return resample([(n, rest[n][0], rest[n][1], R['parts'][n]) for n in names])


def posed_parts(rest, R, shift, seen=None):
    """-> {mesh name: (cubes, codes)} of one posed frame, on the grid. shift: shifts()[frame]. seen (a dict) gets per side the upper arm before level() and the trunk"""
    done, trunk = {}, None
    for g in ('trunk', 'head', 'legL', 'legR', 'armL', 'armR'):
        names = [n for n in GROUPS[g] if n in rest]
        cubes, code, part = group_picture(rest, R, names, shift)
        if g == 'trunk':
            trunk = cubes
        if g.startswith('arm'):
            hand = part == names.index('hand_' + g[-1])
            c, k, p = even(cubes[~hand], code[~hand], part[~hand])
            upper = np.isin(p, [names.index(n + g[-1]) for n in ('upper_arm_', 'shoulder_cap_')])
            stay = np.ones(len(c), bool)
            stay[upper] = level(c[upper], trunk, -1 if g[-1] == 'L' else 1)
            if seen is not None:
                seen[g[-1]] = (c[upper], trunk)
            top, look = join(c[upper & stay], np.stack([k[upper & stay], p[upper & stay]], 1), trunk, -1 if g[-1] == 'L' else 1, c[upper, 2].max())
            low = stay & ~upper
            cubes = np.vstack([c[low], top, cubes[hand]])
            code, part = np.concatenate([k[low], look[:, 0], code[hand]]), np.concatenate([p[low], look[:, 1], part[hand]])
        for i, n in enumerate(names):
            m = part == i
            if m.any():
                old = done.get(NAME.get(n, n))
                new = (cubes[m], np.stack([code[m] // 256, code[m] % 256], 1))
                done[NAME.get(n, n)] = new if old is None else (np.vstack([old[0], new[0]]), np.vstack([old[1], new[1]]))
    return done
