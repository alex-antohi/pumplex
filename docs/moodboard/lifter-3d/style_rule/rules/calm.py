"""Rule: a calm outline in the front view (STYLE-RULE.md, rule 29, ticket 19). It moves only the side edges of a part, row by row: cubes are cut at the edge, or
copies of the edge cube are added in the same depth line, so the side view does not change.
- no teeth: a run of 1 or 2 rows that stands out (or in) from the rows over and under it takes the nearer of their two values;
- legs: an edge goes in by 1 cube per row at most; over the boot it leaves the boot's cuff by 1 cube in 2 rows at most (no point over the boot);
- the trunk has no dent under the armpit;
- the outer corner of the shoulder is round;
- the forearm has no bulge: from the elbow to the fist an edge does not go out and then in again;
- the inner edge of the forearm goes one way only, away from the hip, 1 cube in a row at most, with 3 rows or more between two steps;
- at the hem of the shorts: the hip has no point and no notch, and no hole of 1 to 3 cubes stays between arm and hip;
- the outer edge of the upper arm has no small point under the round of the shoulder;
- over the boot the leg is never further in than the cuff;
- the forearm has one straight inner line with the fist, and an outer edge without a waist (ticket 19, round 4: the owner picked this);
- no dark skin patches of method 1's art on forearm and fist."""
import numpy as np
from scipy.ndimage import label

SHORT_RUN = 2               # rows: a tooth or a notch of the arm up to this long goes (the fist keeps its shape: 1 row only)
CORNER = (4, 2, 1)          # rows that the outer columns of the shoulder lose, the outermost first
ANKLE_ROWS = 12             # rows over the boot with the slow taper
ARMPIT_ROWS = 16            # rows under the shoulder slope with no dent
BUMP_ROWS = 8               # rows: a bulge of the forearm up to this long goes; a longer one is the shape of the arm
STEP_ROWS = 3               # rows: the least distance between two steps of the inner edge of the forearm
FIST_ROWS = 4               # rows under the wrist that the inner edge rule reaches (the top of the fist)
SHOULDER_ROWS = 7           # rows under the top of the arm that the shoulder keeps as they are
HEM_ROWS = 8                # rows over and under the hem with a calm hip
HOLE = 3                    # cubes (front view): a smaller hole between arm and body is filled


def edge(cubes, z, s):
    """the outermost cube of the row z in the direction s (+1 = +x), as s * x, or None"""
    x = cubes[cubes[:, 2] == z, 0]
    return int((x * s).max()) if len(x) else None


def move(cubes, extra, z, s, target, taken=()):
    """the edge of the row z moves to target (s * x). extra: the data of each cube (colour codes, part), copied with it. taken: cells that stay empty"""
    now = edge(cubes, z, s)
    if now is None or target == now:
        return cubes, extra
    row = cubes[:, 2] == z
    if target < now:
        if target <= -edge(cubes, z, -s):                       # never the whole row
            return cubes, extra
        keep = ~(row & (cubes[:, 0] * s > target))
        return cubes[keep], extra[keep]
    new_c, new_e = [cubes], [extra]
    for i in np.flatnonzero(row & (cubes[:, 0] * s == now)):
        for v in range(now + 1, target + 1):
            c = cubes[i].copy()
            c[0] = v * s
            if tuple(c) not in taken:
                new_c.append(c[None])
                new_e.append(extra[i:i + 1])
    return np.concatenate(new_c), np.concatenate(new_e)


def no_teeth(values, lengths, keep_notch=()):
    """values: one edge, row by row, as s * x. A run of at most lengths[i] rows that is out of, or in from, both of its neighbours takes the nearer one.
    keep_notch: row numbers where a notch stays (the elbow)"""
    v = list(values)
    changed = True
    while changed:
        changed = False
        i = 1
        while i < len(v) - 1:
            j = i
            while j + 1 < len(v) and v[j + 1] == v[i]:
                j += 1
            if j < len(v) - 1 and j - i + 1 <= min(lengths[i:j + 1]):
                a, b = v[i - 1], v[j + 1]
                new = max(a, b) if v[i] > max(a, b) else min(a, b) if v[i] < min(a, b) and not set(range(i, j + 1)) & set(keep_notch) else v[i]
                if new != v[i]:
                    v[i:j + 1] = [new] * (j - i + 1)
                    changed = True
            i = j + 1
    return v


def no_bulge(values, first):
    """values: one edge, top row first, as s * x. A run of at most BUMP_ROWS rows that starts at row `first` or later and stands out from both neighbours
    takes the further out of the two"""
    v = list(values)
    changed = True
    while changed:
        changed = False
        i = 1
        while i < len(v) - 1:
            j = i
            while j + 1 < len(v) and v[j + 1] == v[i]:
                j += 1
            if i >= first and j < len(v) - 1 and j - i + 1 <= BUMP_ROWS and v[i] > max(v[i - 1], v[j + 1]):
                v[i:j + 1] = [max(v[i - 1], v[j + 1])] * (j - i + 1)
                changed = True
            i = j + 1
    return v


def steady(v, below=None):
    """True if the edge v (top row first, as distance from the middle) goes only up, by 1 at a time, with STEP_ROWS rows or more between two steps"""
    v = list(v) + ([] if below is None else [below])
    at = [i for i in range(1, len(v)) if v[i] != v[i - 1]]
    return all(v[i] - v[i - 1] == 1 for i in at) and all(b - a >= STEP_ROWS for a, b in zip(at, at[1:]))


def steady_edge(old, low, high, below, soft):
    """the steady edge closest to old, with low[i] <= v[i] <= high[i], that starts at old[0] and ends at, or 1 before, the row below. soft: rows where a step costs more"""
    best = {(old[0], STEP_ROWS): (0.0, [old[0]])}                   # (value, rows since the last step) -> (cost, edge)
    for i in range(1, len(old)):
        new = {}
        for (v, run), (cost, path) in best.items():
            for step in (0, 1):
                u = v + step
                if (step and run < STEP_ROWS) or not low[i] <= u <= high[i]:
                    continue
                key = (u, 1 if step else min(run + 1, STEP_ROWS))
                c = cost + abs(u - old[i]) + (1.5 if step and i in soft else 0)
                if key not in new or c < new[key][0]:
                    new[key] = (c, path + [u])
        best = new
    if not best:
        return None
    end = lambda kv: kv[1][0] + (0 if below is None else 20 * max(0, -(below - kv[0][0]), below - kv[0][0] - 1))
    return min(best.items(), key=end)[1][1]


def no_overhang(values):
    """the upper arm, top row first: a run of at most BUMP_ROWS rows that stands out over a longer dent is cut (the round shoulder must not hang over)"""
    v = list(values)
    while True:
        at = [0] + [i for i in range(1, len(v)) if v[i] != v[i - 1]] + [len(v)]     # where the runs start
        for a, b, c, d in zip(at, at[1:], at[2:], at[3:]):
            if a and b - a <= BUMP_ROWS and b - a < c - b and v[a] > max(v[a - 1], v[b]) and v[c] > v[b]:
                v[a:b] = [max(v[a - 1], v[b])] * (b - a)
                break
        else:
            return v


def arm(cubes, extra, sign, wrist, elbow, taken):
    """one whole arm after the turn (sign +1: the arm on the +X side): both edges without teeth, then the round corner of the shoulder"""
    top = int(cubes[:, 2].max())
    above = None                                            # under the elbow the outer edge goes out by 1 cube per row at most (no ledge on the fist)
    for z in sorted((int(z) for z in np.unique(cubes[:, 2]) if z <= elbow), reverse=True):
        now = edge(cubes, z, sign)
        if above is not None and now > above + 1:
            cubes, extra = move(cubes, extra, z, sign, above + 1)
        above = edge(cubes, z, sign)
    for s in (sign, -sign):
        zs = [int(z) for z in np.unique(cubes[:, 2]) if z <= top - len(CORNER) - 1]
        old = [edge(cubes, z, s) for z in zs]
        keep = [i for i, z in enumerate(zs) if elbow - 2 <= z <= elbow]
        new = no_teeth(old, [1 if z < wrist else SHORT_RUN for z in zs], keep)
        for z, a, b in zip(zs, old, new):
            if a != b:
                cubes, extra = move(cubes, extra, z, s, b, taken)
    wrist, elbow = int(round(wrist)), int(round(elbow))
    zs = [z for z in range(int(cubes[:, 2].max()) - SHOULDER_ROWS + 1, elbow - 1, -1) if edge(cubes, z, sign) is not None]   # no point under the shoulder
    old = [edge(cubes, z, sign) for z in zs]
    for z, a, b in zip(zs, old, no_bulge(old, 1)):
        if a != b:
            cubes, extra = move(cubes, extra, z, sign, b)
    zs = [z for z in range(elbow + 3, wrist - 3, -1) if edge(cubes, z, sign) is not None]       # the forearm, top row first
    for s in (sign, -sign):
        old = [edge(cubes, z, s) for z in zs]
        for z, a, b in zip(zs, old, no_bulge(old, sum(z > elbow for z in zs))):
            if a != b:
                cubes, extra = move(cubes, extra, z, s, b, taken)
    zs = [z for z in range(elbow, wrist - FIST_ROWS - 1, -1) if edge(cubes, z, -sign) is not None]
    old = [-edge(cubes, z, -sign) for z in zs]                  # the inner edge as distance from the middle
    under = edge(cubes, zs[-1] - 1, -sign)
    under = None if under is None else -under
    if not steady(old, under):
        new = None
        for more in (0, 1, 2, 3):                               # at most 1 cube thinner; more only if there is no other way
            high = [v + 1 + more for v in old]
            low = [v - 2 - more for v in old]
            new = steady_edge(old, low, high, under, {i for i, z in enumerate(zs) if wrist - 5 <= z <= wrist + 1})
            if new is not None:
                break
        for z, a, b in zip(zs, old, new or old):
            if a != b:
                cubes, extra = move(cubes, extra, z, -sign, -b, taken)
    x = cubes[:, 0] * sign
    outer = x[cubes[:, 2] > top - 7].max()
    stay = np.ones(len(cubes), bool)
    for i, drop in enumerate(CORNER):
        stay &= ~((x == outer - i) & (cubes[:, 2] > top - drop))
    cubes, extra = cubes[stay], extra[stay]
    zs = [z for z in range(int(cubes[:, 2].max()), elbow - 1, -1) if edge(cubes, z, sign) is not None]        # after the corner: it changes the top rows
    old = [edge(cubes, z, sign) for z in zs]
    for z, a, b in zip(zs, old, no_overhang(old)):
        if a != b:
            cubes, extra = move(cubes, extra, z, sign, b, taken)
    return cubes, extra


def holes(cubes, extra, others):
    """holes of at most HOLE cubes in the front view (x, z) that touch the arm are filled with copies of the arm cube next to them. others: the cubes of the rest"""
    cells = np.concatenate([cubes[:, [0, 2]], others[:, [0, 2]]]).astype(int)
    lo = cells.min(0) - HOLE - 2                            # an empty border: the space around the body is one big region
    full = np.zeros(cells.max(0) - lo + HOLE + 3, bool)
    full[tuple((cells - lo).T)] = True
    empty = label(~full)[0]                                 # regions joined over the sides, not over the corners
    size = np.bincount(empty.ravel())
    near = np.array(((-1, 0), (1, 0), (0, -1), (0, 1)))
    xz = cubes[:, [0, 2]].astype(int)
    first = np.sort(np.unique(xz, axis=0, return_index=True)[1])               # the cells of the arm, in the order of their first cube
    order = np.lexsort((cubes[:, 1], xz[:, 1], xz[:, 0]))                      # per cell the front cube (the first one on a tie)
    front = order[np.r_[True, (np.diff(xz[order], axis=0) != 0).any(1)]]
    mine = np.full(full.shape, -1)
    mine[tuple((xz[front] - lo).T)] = front
    mine_at = lambda q: mine[tuple((q - lo).T)]
    start = (xz[first][:, None] + near).reshape(-1, 2)     # the four neighbours of every arm cell
    of = np.repeat(first, 4)
    region = empty[tuple((start - lo).T)]
    small = (region > 0) & (size[region] <= HOLE)
    start, of, region = start[small], of[small], region[small]
    new_c, new_e = [cubes], [extra]
    for k in np.sort(np.unique(region, return_index=True)[1]):                 # each hole once, in the order in which the arm meets it
        cell = xz[of[k]]
        for q in np.argwhere(empty == region[k]) + lo:                         # sorted by x, then z
            by = mine_at(q + near)
            by = by[by >= 0]
            i = by[0] if len(by) else mine_at(cell)
            c = cubes[i].copy()
            c[0], c[2] = q
            new_c.append(c[None])
            new_e.append(extra[i:i + 1])
    return np.concatenate(new_c), np.concatenate(new_e)


def hem(parts, side):
    """the side of the hip at the hem of the shorts (trunk over thigh): it goes out by at most 1 cube per row going down (the shorts get wider, the thigh is not
    cut), and has no notch of 1 or 2 rows"""
    names = ['trunk', 'thigh_' + side]
    cubes = np.concatenate([parts[n]['cubes'] for n in names])
    extra = np.concatenate([np.column_stack([parts[n]['codes'], np.full(len(parts[n]['cubes']), i)]) for i, n in enumerate(names)])
    s = 1 if parts[names[1]]['cubes'][:, 0].mean() > 0 else -1
    bottom = int(parts['trunk']['cubes'][:, 2].min())
    zs = [z for z in range(bottom + HEM_ROWS, bottom - HEM_ROWS - 1, -1) if (cubes[:, 2] == z).any()]
    mid = cubes[cubes[:, 0] * s >= 0]                       # this side of the body only
    rest, rest_e = cubes[cubes[:, 0] * s < 0], extra[cubes[:, 0] * s < 0]
    mid_e = extra[cubes[:, 0] * s >= 0]
    want = [edge(mid, z, s) for z in zs]
    for i in range(len(want) - 2, -1, -1):
        want[i] = max(want[i], want[i + 1] - 1)
    for i in range(1, len(want) - 1):                       # no notch
        for n in (1, 2):
            if i + n < len(want):
                low = min(want[i - 1], want[i + n])
                want[i:i + n] = [max(v, low) for v in want[i:i + n]]
    for z, v in zip(zs, want):
        mid, mid_e = move(mid, mid_e, z, s, v)
    cubes, extra = np.concatenate([rest, mid]), np.concatenate([rest_e, mid_e])
    for i, name in enumerate(names):
        m = extra[:, -1] == i
        parts[name] = dict(parts[name], cubes=cubes[m], codes=extra[m][:, :-1].astype(np.uint8))


def one_line(cubes, extra, sign, taken, elbow, hem):
    """the forearm gives way, not the fist: the inner edge goes out slowly from the elbow and is on the fist's inner line at least 6 rows over the hem; from there
    to the round bottom of the fist it is one straight line. A wrist more than 4 cubes thinner than the fist, or under
    two thirds of it: the fist gets up to 2 cubes narrower outside.
    extra: codes + part (2 = fist). -> cubes, extra, (thinnest wrist, fist) width in cubes"""
    fist = cubes[extra[:, -1] == 2, 2]
    top, bottom = int(fist.max()), int(fist.min())
    line = max(-edge(cubes, z, -sign) for z in range(bottom + 3, top + 1))
    join = top + 1 if hem is None else max(hem + 6, top + 1)
    start = -edge(cubes, elbow, -sign)
    for z in range(elbow - 1, bottom - 1, -1):
        u = -edge(cubes, z, -sign)
        if z < bottom + 3:
            want = max(u, line)
        elif z <= join:
            want = line
        else:
            want = max(u, int(round(start + (line - start) * (elbow - z) / max(1, elbow - join))))
        if want != u:
            cubes, extra = move(cubes, extra, z, -sign, -want, taken)
    width = lambda z: edge(cubes, z, sign) + edge(cubes, z, -sign) + 1
    wrist = min(width(z) for z in range(top + 1, join + 1))
    hand = int(np.median([width(z) for z in range(bottom + 3, top + 1)]))
    cut = min(2, max(hand - wrist - 4, hand - wrist * 3 // 2))          # and the wrist stays two thirds of the fist or more
    for z in range(bottom, top + 1):
        if cut > 0:
            cubes, extra = move(cubes, extra, z, sign, edge(cubes, z, sign) - cut)
    return cubes, extra, (wrist, hand - max(0, cut))


def no_waist(cubes, extra, sign, elbow, taken):
    """the outer edge of the forearm, after the turn: from under the elbow to the fist it keeps one direction, so a dent of up to BUMP_ROWS rows is filled
    (no nub over the fist)"""
    top = int(cubes[extra[:, -1] == 2, 2].max())
    zs = [z for z in range(elbow - 2, top - 3, -1) if edge(cubes, z, sign) is not None]
    old = [edge(cubes, z, sign) for z in zs]
    for z, a, b in zip(zs, old, [-v for v in no_bulge([-v for v in old], 1)]):
        if a != b:
            cubes, extra = move(cubes, extra, z, sign, b, taken)
    return cubes, extra


def plain_skin(parts):
    """the two darkest skin codes of method 1's forearm and fist art become plain skin (the light still shades them): on the forearm both, on the fist the
    darkest; the drawn lines of the fingers and knuckles (mid-dark) stay. The upper arm keeps its drawn lines"""
    for name, part in parts.items():
        kind = name.split('_')[0]
        if kind in ('forearm', 'fist'):
            codes = part['codes'].copy()
            codes[(codes[:, 0] == 1) & (codes[:, 1] < (2 if kind == 'forearm' else 1)), 1] = 2
            parts[name] = dict(part, codes=codes)


def legs(parts, names):
    """one leg (thigh, shin, boot): the outer and the inner edge of thigh and shin; the boot is not changed. parts: {name: {cubes, codes}}; changed in place"""
    boot = parts[names[2]]['cubes']
    boot_top = int(boot[:, 2].max())
    cubes = np.concatenate([parts[n]['cubes'] for n in names[:2]])
    extra = np.concatenate([np.column_stack([parts[n]['codes'], np.full(len(parts[n]['cubes']), i)]) for i, n in enumerate(names[:2])])
    outward = 1 if cubes[:, 0].mean() > 0 else -1
    high = int(parts[names[0]]['cubes'][:, 2].max()) - 2            # under the join with the trunk
    for s in (outward, -outward):
        for z in range(high - 1, boot_top, -1):                     # going down: in by 1 cube per row at most
            above = edge(cubes, z + 1, s)
            if edge(cubes, z, s) < above - 1:
                cubes, extra = move(cubes, extra, z, s, above - 1)
        cuff = edge(boot, boot_top, s)                              # the top row of the boot
        for n in range(1, ANKLE_ROWS + 1):                          # over the boot: from the cuff out by 1 cube in 2 rows at most
            z = boot_top + n
            if edge(cubes, z, s) > cuff + n // 2:
                cubes, extra = move(cubes, extra, z, s, cuff + n // 2)
        for z in range(boot_top + 1, min(boot_top + 3 * ANKLE_ROWS, high)):    # never further in than the cuff, up to the knee (no dent over the cuff)
            if edge(cubes, z, s) < cuff:
                cubes, extra = move(cubes, extra, z, s, cuff)
    for i, name in enumerate(names[:2]):
        m = extra[:, -1] == i
        parts[name] = dict(parts[name], cubes=cubes[m], codes=extra[m][:, :-1].astype(np.uint8))


def armpit(trunk, top):
    """no dent in the side of the trunk in the ARMPIT_ROWS rows under the row `top`: a row is not further in than both the widest row over it and the widest under it"""
    cubes, codes = trunk['cubes'], trunk['codes']
    zs = [z for z in range(top - ARMPIT_ROWS, top + 1) if (cubes[:, 2] == z).any()]
    for s in (-1, 1):
        e = [edge(cubes, z, s) for z in zs]
        for i, z in enumerate(zs):
            want = min(max(e[:i + 1]), max(e[i:]))
            if want > e[i]:
                cubes, codes = move(cubes, codes, z, s, want)
    trunk['cubes'], trunk['codes'] = cubes, codes


def apply(parts):
    """the finished body, before the arms turn: the hem, the legs and the skin of forearm and fist"""
    plain_skin(parts)
    for side in 'LR':
        if 'trunk' in parts and 'thigh_' + side in parts:
            hem(parts, side)
        names = ['thigh_' + side, 'shin_' + side, 'boot_' + side]
        if all(n in parts for n in names):
            legs(parts, names)
