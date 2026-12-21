"""A body under 175 cm, one rule (ticket 10, heights/CHECKLIST.md): the finished 175 cm body of the same sex, muscle and fat made smaller by height / 175 about the
sole, cube by cube (straight pose and turned pose), then rule 34 (no spikes). Nothing else is done to it. The finished 175 cm bodies are kept in
style_rule/cache/small175/, one file per body and per version of the code."""
import hashlib
import os
import pickle

import numpy as np
from scipy.ndimage import label

FILLED = 0.5        # the share of a cube that must lie in the 175 cm cubes (exact volume)
FLOOR = -142        # the sole: the fixed row of the scaling (grid.FLOOR_Z)
ARM = tuple(p + s for p in ('upper_arm_', 'forearm_', 'fist_') for s in 'LR')
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(HERE, 'cache', 'small175')


def resample(parts, u):
    """{name: {cubes, codes}} made u times smaller: a new cube is there when half of it or more lies in old cubes; it takes the part with the largest share and, in
    that part, the colour code with the largest share"""
    names = list(parts)
    cubes = np.concatenate([parts[n]['cubes'] for n in names]).astype(int)
    part = np.concatenate([np.full(len(parts[n]['cubes']), i) for i, n in enumerate(names)])
    codes = np.concatenate([parts[n]['codes'] for n in names])
    kinds, kind = np.unique(np.column_stack([part, codes]), axis=0, return_inverse=True)        # one label for each (part, colour code)
    origin = np.array((0.0, 0.0, FLOOR))
    lo = cubes.min(0)
    shape = cubes.max(0) - lo + 1
    low = np.floor((lo - origin) * u + origin).astype(int) - 1
    high = np.ceil((cubes.max(0) + 1 - origin) * u + origin).astype(int) + 1
    share = []                              # per axis: share[new cube, old cube] = how much of the new cube's side lies in the old cube
    for a in range(3):
        start = (np.arange(low[a], high[a]) - origin[a]) / u + origin[a]
        old = lo[a] + np.arange(shape[a])
        share.append(np.clip(np.minimum(start[:, None] + 1 / u, old + 1) - np.maximum(start[:, None], old), 0, None) * u)
    at = tuple((cubes - lo).T)
    n = tuple(high - low)
    total = np.zeros((len(names), *n), np.float32)
    best = np.zeros((len(names), *n), np.float32)
    best_kind = np.zeros((len(names), *n), np.int16)
    for k in range(len(kinds)):
        mine = kind.ravel() == k
        box_lo, box_hi = (cubes[mine] - lo).min(0), (cubes[mine] - lo).max(0) + 1
        t = np.zeros(box_hi - box_lo, np.float32)
        t[tuple((cubes[mine] - lo - box_lo).T)] = 1
        cut, near = [], []
        for a in range(3):
            w = share[a][:, box_lo[a]:box_hi[a]]
            rows = np.flatnonzero(w.any(1))
            cut.append(slice(rows[0], rows[-1] + 1))
            near.append(w[cut[-1]].astype(np.float32))
        for a in range(3):
            t = np.moveaxis(np.tensordot(near[a], t, axes=(1, a)), 0, a)
        i = kinds[k, 0]
        where = (i, *cut)
        total[where] += t
        better = t > best[where]
        best[where] = np.where(better, t, best[where])
        best_kind[where] = np.where(better, k, best_kind[where])
    full = total.sum(0) >= FILLED - 1e-6
    cells = np.argwhere(full)
    owner = total[:, full].argmax(0)
    picked = best_kind[(owner, *cells.T)]
    cells = cells + low
    out = {}
    for i, name in enumerate(names):
        m = owner == i
        out[name] = dict(parts[name], cubes=cells[m].astype(parts[name]['cubes'].dtype), codes=kinds[picked[m], 1:].astype(parts[name]['codes'].dtype))
    return out


VIEWS = ((1, 1), (1, -1), (0, 1), (0, -1))     # (the axis of sight, +1: the lowest cube is seen, -1: the highest): front, back, both sides


def _seen(parts, axis, way):
    """{(a, z): (part, index)} of the cube of each column of a view that is seen; a is the other level axis"""
    best = {}
    for n, p in parts.items():
        for k, c in enumerate(p['cubes'].tolist()):
            column, deep = (c[1 - axis], c[2]), c[axis] * way
            if column not in best or deep < best[column][0]:
                best[column] = (deep, n, k)
    return {column: v[1:] for column, v in best.items()}


def _to_small(a, z, u):
    return (int(np.floor((a + 0.5) * u)), int(np.floor((z + 0.5 - FLOOR) * u)) + FLOOR)


def keep_lines(small, big, u):
    """_keep_lines on the body and on each arm part on its own: an arm in front of the hip takes no colour from it; a line of the body (the shorts hem) may
    cross from one part to the next (in place)"""
    body = [n for n in small if n not in ARM]
    for names in [body] + [[n] for n in small if n in ARM]:
        names = [n for n in names if len(small[n]['cubes']) and len(big[n]['cubes'])]
        if names:
            _keep_lines({n: small[n] for n in names}, {n: big[n] for n in names}, u)


def _lines(front):
    """{(a, z): colour code} of a view -> (the view without its lines, the cubes of the lines: 1 cube thick)"""
    plain, lines = dict(front), set()
    for (x, z), code in front.items():
        for a, b in (((x - 1, z), (x + 1, z)), ((x, z - 1), (x, z + 1))):
            if a in front and b in front and front[a] != code and front[b] != code:
                lines.add((x, z))
                plain[(x, z)] = front[b] if front[a] != front[b] else front[a]
                break
    return plain, lines


def _keep_lines(small, big, u):
    """a line or a mark that is 1 cube thick (mouth, visor edge, ear, chest line) is thinner than a small cube, so the share rule loses or breaks it: in the front,
    back and side views the other cubes take the colour without the lines, then every line cube is drawn at its own place times u (in place)"""
    for axis, way in VIEWS:
        front = {column: tuple(big[n]['codes'][k].tolist()) for column, (n, k) in _seen(big, axis, way).items()}
        plain, lines = _lines(front)
        seen = _seen(small, axis, way)
        for (x, z), (n, k) in seen.items():
            at = (int(np.floor((x + 0.5) / u)), int(np.floor((z + 0.5 - FLOOR) / u)) + FLOOR)
            if at in plain:
                small[n]['codes'][k] = plain[at]
        runs, done = [], set()              # a run: line cubes side by side in one row
        for x, z in sorted(lines, key=lambda c: (-c[1], c[0])):
            if (x, z) not in done:
                run = [(x, z)]
                while (run[-1][0] + 1, z) in lines:
                    run.append((run[-1][0] + 1, z))
                done.update(run)
                runs.append(run)
        size, left = {}, set(lines)         # line cube -> the number of cubes of its mark (touching cubes of one colour)
        while left:
            mark = [left.pop()]
            for x, z in mark:
                near = [(x + i, z + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]
                new = [c for c in near if c in left and front[c] == front[(x, z)]]
                left.difference_update(new)
                mark += new
            size.update(dict.fromkeys(mark, len(mark)))
        at_small = {}                       # small cell -> the line cubes that fall there
        for x, z in lines:
            at_small.setdefault(_to_small(x, z, u), []).append((x, z))

        def fuses(t, c):
            """a smaller mark would touch a bigger one of its colour that it does not touch in the 175 cm body (the dot inside the ear)"""
            return any(size[b] > size[c] and front[b] == front[c] and max(abs(b[0] - c[0]), abs(b[1] - c[1])) > 1
                       for i in (-1, 0, 1) for j in (-1, 0, 1) for b in at_small.get((t[0] + i, t[1] + j), ()))

        taken = {}                          # small cell -> (code, row in the 175 cm body), top runs first
        for run in runs:
            z = run[0][1]
            to = [_to_small(x, z, u) for x, _ in run]
            hit = sum(t in taken and taken[t][1] == z + 1 and taken[t][2] >= 4 and taken[t][0] != front[c] for t, c in zip(to, run))
            if len(run) >= 4 and 2 * hit >= len(run):       # a long line on a long line (not a dot or two)
                to = [(a, b - 1) for a, b in to]        # two lines on top of each other fall in one row: the lower one goes a row down, none is lost
            for t, c in zip(to, run):
                if fuses(t, c):
                    continue
                old = taken.get(t)
                if old and len(run) < 4 and (old[2] >= 4 or old[0][1] < front[c][1]):
                    continue                        # a dot takes no cube from a long line (the nose under the visor) or from a darker dot (the ear)
                if t in seen:
                    taken[t] = (front[c], z, len(run))
                    n, k = seen[t]
                    small[n]['codes'][k] = front[c]


def one_piece(parts):
    """each part stays one piece (cube faces touch): the share rule can leave a cube or two off its part. Such a cube goes to a part that it touches by a face;
    one that touches none goes (in place)"""
    main, loose = {}, []
    for n, p in parts.items():
        if not len(p['cubes']):
            continue
        low = p['cubes'].min(0)
        grid = np.zeros(p['cubes'].max(0) - low + 1, bool)
        grid[tuple((p['cubes'] - low).T)] = True
        piece = label(grid)[0][tuple((p['cubes'] - low).T)]
        big = piece == np.bincount(piece).argmax()
        main[n] = {tuple(c) for c in p['cubes'][big].tolist()}
        if not big.all():
            loose += [(n, c, code) for c, code in zip(p['cubes'][~big].tolist(), p['codes'][~big])]
            parts[n] = dict(p, cubes=p['cubes'][big], codes=p['codes'][big])
    more = True
    while more and loose:
        more = False
        for item in list(loose):
            own, (x, y, z), code = item
            near = [(x - 1, y, z), (x + 1, y, z), (x, y - 1, z), (x, y + 1, z), (x, y, z - 1), (x, y, z + 1)]
            to = next((n for n in [own, *main] if any(c in main[n] for c in near)), None)
            if to:
                loose.remove(item)
                more = True
                if (x, y, z) not in main[to]:
                    main[to].add((x, y, z))
                    p = parts[to]
                    parts[to] = dict(p, cubes=np.concatenate([p['cubes'], np.array([(x, y, z)], p['cubes'].dtype)]), codes=np.concatenate([p['codes'], code[None]]))


def joints(of, u):
    """the joints of the 175 cm body made u times smaller about the sole"""
    return {k: type(v)((v[0] * u, v[1] * u, (v[2] - FLOOR) * u + FLOOR)) if isinstance(v, (list, tuple)) else (np.asarray(v, float) - (0, 0, FLOOR)) * u + (0, 0, FLOOR)
            for k, v in of.items()}


def _version():
    h = hashlib.sha1()
    for folder, names in (('', ['entry.py']), ('render', ['turn.py']), ('rules', sorted(os.listdir(os.path.join(HERE, 'rules'))))):
        for n in names:
            if n.endswith(('.py', '.json')) and n != 'smaller.py':
                with open(os.path.join(HERE, folder, n), 'rb') as fh:
                    h.update(fh.read())
    return h.hexdigest()[:12]


def full(sex, muscle, fat, make):
    """(the finished 175 cm body, its turned pose): from the cache, or made by make() and saved"""
    path = os.path.join(CACHE, '%s%d%d_%s.pkl' % (sex, fat, muscle, _version()))
    try:
        with open(path, 'rb') as fh:
            return pickle.load(fh)
    except (OSError, EOFError, pickle.UnpicklingError):
        pass
    made = make()
    os.makedirs(CACHE, exist_ok=True)
    with open(path + '.%d' % os.getpid(), 'wb') as fh:
        pickle.dump(made, fh, pickle.HIGHEST_PROTOCOL)
    os.replace(path + '.%d' % os.getpid(), path)
    return made
