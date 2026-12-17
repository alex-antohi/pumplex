"""Rule: no corner cube sticks out over the rows above and below when the body is turned (17 December 2026; owner: spikes on M44 and F44 at 45 degrees). The width and
the depth of a row are rounded to whole cubes one by one, so the round corner of one row can be 1 cube further out than the rows next to it. Such a cube is taken
away, only where the front picture and both side pictures keep a cube at its place; the cube behind it takes its colour, so those pictures keep outline and colours."""
import numpy as np

DIRS = [(s * np.cos(np.radians(a)), s * np.sin(np.radians(a))) for s in (1, -1) for a in (15, 30, 45, 60, 75, -15, -30, -45, -60, -75)]
ROWS = 3             # a bump is 1 to 3 rows high
LEAST = 0.5          # cubes: a one-cube corner shows as 0.7 cubes at 45 degrees
PASSES = 4
# the pictures that must not change: (axis that looks, sign toward the eye, axis across): front, left side, right side
VIEWS = ((1, -1, 0), (0, -1, 1), (0, 1, 1))


def smooth(cubes, codes):
    """-> (cubes, codes) of one part"""
    if not len(cubes):
        return cubes, codes
    order = np.argsort(cubes[:, 2], kind='stable')
    c, code = cubes[order], codes[order].copy()
    alive = np.ones(len(c), bool)
    rows, start = np.unique(c[:, 2], return_index=True)
    end = np.r_[start[1:], len(c)]
    row_of = np.repeat(np.arange(len(rows)), end - start)
    joined = np.r_[False, np.diff(rows) == 1]                       # the row under this one is its neighbour
    lines = [{}, {}]                                                # lines[across][(across place, row)] = the cubes of that line of sight
    for across in (0, 1):
        for i, key in enumerate(zip(c[:, across].tolist(), c[:, 2].tolist())):
            lines[across].setdefault(key, []).append(i)

    cell, live = c.tolist(), [True] * len(c)                        # the same as plain lists: one value at a time is much faster there

    def front(axis, sign, across, i):
        """the cube the eye sees where cube i is"""
        on = [j for j in lines[across][cell[i][across], cell[i][2]] if live[j]]
        return max(on, key=lambda j: cell[j][axis] * sign)

    def trim(i):
        if any(sum(live[j] for j in lines[across][cell[i][across], cell[i][2]]) < 2 for _, _, across in VIEWS):
            return False
        was = [v for v in VIEWS if front(*v, i) == i]
        alive[i] = live[i] = False
        for v in was:
            j = front(*v, i)
            if v == VIEWS[0] or front(*VIEWS[0], j) != j:           # a side colour never changes a cube that the front picture shows
                code[j] = code[i]
        return True

    u = [(c[:, 0] + 0.5) * dx + (c[:, 1] + 0.5) * dy for dx, dy in DIRS]
    for _ in range(PASSES):
        changed = False
        for d in u:
            top = np.maximum.reduceat(np.where(alive, d, -1e9), start)
            for k in range(1, ROWS + 1):
                if len(rows) < k + 2:
                    break
                for z in range(1, len(rows) - k):
                    if not joined[z:z + k + 1].all():
                        continue
                    near = max(top[z - 1], top[z + k])
                    if min(top[z:z + k]) - near < LEAST:
                        continue
                    a, b = start[z], end[z + k - 1]
                    for i in (a + np.flatnonzero(alive[a:b] & (d[a:b] - near >= LEAST))).tolist():
                        if trim(i):
                            changed = True
                    for r in range(z, z + k):
                        top[r] = np.where(alive[start[r]:end[r]], d[start[r]:end[r]], -1e9).max()
        if not changed:
            break
    return c[alive], code[alive]


def joined(parts, names):
    """the parts `names` as one body: where two parts meet (the hem of the shorts) a corner can stick out that neither part shows alone"""
    names = [n for n in names if n in parts and len(parts[n]['cubes'])]
    if not names:
        return
    cubes = np.concatenate([parts[n]['cubes'] for n in names])
    owner = {tuple(c): i for i, n in enumerate(names) for c in parts[n]['cubes'].tolist()}
    kept, codes = smooth(cubes, np.concatenate([parts[n]['codes'] for n in names]))
    part = np.array([owner[tuple(c)] for c in kept.tolist()])
    for i, n in enumerate(names):
        parts[n] = dict(parts[n], cubes=kept[part == i], codes=codes[part == i])


def apply(parts, names):
    """the parts `names` of a body, each on its own"""
    for name in names:
        if name in parts:
            cubes, codes = smooth(parts[name]['cubes'], parts[name]['codes'])
            parts[name] = dict(parts[name], cubes=cubes, codes=codes)
