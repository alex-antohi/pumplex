"""Rule 34: no single-cube spike in any silhouette, whatever step made it (ticket 10, owner 18 December 2026: "why do they still appear").
A spike is a cube in a silhouette (the front, the two sides, and the two turned views at 45 degrees) that touches only 1 other cube of that silhouette. It is the LAST
step of build() and of turn.posed(), after every rule that moves or adds cubes (even legs, hem, arm turn, hand), so no later rule can make a new one.
Every cube of the spike's cell is taken away, but only if the other pictures keep a cube at its place (the front picture for a spike seen from the side or at 45 degrees, and
both side pictures for a spike seen from the front); the cube behind it then shows. A spike that cannot go (the other pictures need the cube) is moved
1 cube along the line of sight of its view, onto an empty place, where it is no spike and makes none (the front picture and the other pictures keep their cubes).
What neither does stays and is reported by find(): tests/test_no_spikes.py fails on it.
Bodies of SPIKE_FREE_BELOW cm and shorter only: the bodies of 175 cm and taller are the approved ones, cube by cube (they have a few fist and boot spikes at 45 degrees:
KNOWN_175 in the test); set SPIKE_FREE_BELOW to 1000 after the owner has seen them clean."""
import numpy as np

SPIKE_FREE_BELOW = 175.0
VIEWS = (0, 45, -45, 90, -90)               # degrees: the front, the turned views, the sides
PASSES = 6


def _cells(c, deg):
    """the picture cell (across, z) of every cube centre c (n,3) seen at deg degrees"""
    r = np.radians(deg)
    return np.floor(c[:, 0] * np.cos(r) - c[:, 1] * np.sin(r)).astype(int), np.floor(c[:, 2]).astype(int)


def _spike_cells(x, z):
    """-> list of (x, z) cells of the silhouette with at most 1 neighbour cell (4-neighbourhood)"""
    lo = np.array([x.min() - 1, z.min() - 1])
    a = np.zeros((x.max() - lo[0] + 2, z.max() - lo[1] + 2), bool)
    a[x - lo[0], z - lo[1]] = True
    n = sum(np.roll(a, s, ax) for s in (1, -1) for ax in (0, 1))
    return [tuple(q + lo) for q in np.argwhere(a & (n <= 1))]


def find(parts, views=VIEWS):
    """[(view degrees, across, z, names of the parts in that cell)] of the spikes of the parts' silhouettes"""
    names, cs = [], []
    for n, p in parts.items():
        cs.append(p['cubes'])
        names += [n] * len(p['cubes'])
    c = np.concatenate(cs).astype(float) + 0.5
    names = np.array(names)
    out = []
    for deg in views:
        x, z = _cells(c, deg)
        for i, j in _spike_cells(x, z):
            out.append((deg, int(i), int(j), sorted(set(names[(x == i) & (z == j)]))))
    return out


def apply(parts, views=VIEWS):
    """takes the spikes away; parts changed in place"""
    names = list(parts)
    owner = np.concatenate([np.full(len(parts[n]['cubes']), i) for i, n in enumerate(names)])
    cubes = np.concatenate([parts[n]['cubes'] for n in names])
    codes = np.concatenate([parts[n]['codes'] for n in names])
    c = cubes.astype(float) + 0.5
    alive = np.ones(len(cubes), bool)
    for _ in range(PASSES):
        changed = False
        for deg in views:
            x, z = _cells(c[alive], deg)
            at = np.flatnonzero(alive)
            for i, j in _spike_cells(x, z):
                here = at[(x == i) & (z == j)]
                if _kept(cubes, alive, here, deg):
                    alive[here] = False
                    changed = True
                elif len(here) == 1 and _shift(cubes, alive, here[0], deg, views):
                    c[here[0]] = cubes[here[0]] + 0.5
                    changed = True
        if not changed:
            break
    if alive.all():
        return
    for i, n in enumerate(names):
        m = alive[owner == i]
        parts[n] = dict(parts[n], cubes=cubes[owner == i][m], codes=codes[owner == i][m])


def _kept(cubes, alive, here, deg):
    """True if the front picture (not for the front view itself) and both side pictures (not for a side view itself) keep a cube at the place of every cube in `here`"""
    live, gone = cubes[alive], cubes[here]
    for axis in ([1] if deg == 0 else [0] if abs(deg) == 90 else [0, 1]):
        for q in gone:
            left = ((live[:, axis] == q[axis]) & (live[:, 2] == q[2])).sum() - ((gone[:, axis] == q[axis]) & (gone[:, 2] == q[2])).sum()
            if left < 1:
                return False
    return True


def _count(cubes, alive, views):
    c = cubes[alive].astype(float) + 0.5
    return sum(len(_spike_cells(*_cells(c, deg))) for deg in views)


def _shift(cubes, alive, i, deg, views):
    """moves cube i by 1 cube along the line of sight of the view (the picture seen from there does not change, for the front and the side views) to an empty place, if that
    leaves fewer spikes in all the views; True if it did"""
    r = np.radians(deg)
    along = [(0, 1), (0, -1)] if deg == 0 else [(1, 0), (-1, 0)] if abs(deg) == 90 else [(1, 0), (-1, 0), (0, 1), (0, -1)]
    taken = {tuple(q) for q in cubes[alive].tolist()}
    before = _count(cubes, alive, views)
    old = cubes[i].copy()
    for dx, dy in along:
        new = old + np.array([dx, dy, 0])
        if tuple(new.tolist()) in taken:
            continue
        cubes[i] = new
        if _count(cubes, alive, views) < before:
            return True
        cubes[i] = old
    return False
