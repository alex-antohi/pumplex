"""Picture step: the arms turned out by the rest angle, put back on the cube grid. A turned cube does not sit on the pixel grid, and the outline got small
teeth from that. Here the whole arm (upper arm, forearm, fist) is sampled again in whole cubes, and its left and right edges are made even over a few rows.
For the still pictures only: the body itself (entry.build) stays straight, and a moving arm needs the same step for each frame (ticket 14)."""
import math

import numpy as np
from scipy.ndimage import median_filter

ARM = ('upper_arm_', 'forearm_', 'fist_')
SUB = 3         # sample points per cube, each way
ROWS = 7        # rows of the running median on the edges


def turn(cubes, look, joint, deg):
    """cubes (n, 3) turned about the joint in the front plane -> (cubes, look); a new cube is there when most of its sample points are in the arm"""
    th = math.radians(deg)
    s, c = math.sin(th), math.cos(th)
    lo, hi = cubes.min(0) - 1, cubes.max(0) + 2
    index = np.full(hi - lo, -1)
    index[tuple((cubes - lo).T)] = np.arange(len(cubes))
    corner = np.array([[x - joint[0], z - joint[2]] for x in (lo[0], hi[0]) for z in (lo[2], hi[2])])
    X, Z = corner[:, 0] * c + corner[:, 1] * s + joint[0], corner[:, 1] * c - corner[:, 0] * s + joint[2]
    x, z = [a.ravel() for a in np.meshgrid(np.arange(math.floor(X.min()), math.ceil(X.max())), np.arange(math.floor(Z.min()), math.ceil(Z.max())))]
    off = (np.arange(SUB) + .5) / SUB
    ox, oz = [a.ravel() for a in np.meshgrid(off, off)]
    dx, dz = x[:, None] + ox - joint[0], z[:, None] + oz - joint[2]
    bx = np.clip(np.floor(dx * c - dz * s + joint[0]).astype(int) - lo[0], 0, index.shape[0] - 1)      # the border of index is empty
    bz = np.clip(np.floor(dx * s + dz * c + joint[2]).astype(int) - lo[2], 0, index.shape[2] - 1)
    out, pick = [], []
    for y in range(1, index.shape[1] - 1):
        hit = index[bx, y, bz]
        for i in np.nonzero((hit >= 0).sum(1) * 2 > SUB * SUB)[0]:
            h = hit[i][hit[i] >= 0]
            kinds, count = np.unique(look[h], axis=0, return_counts=True)
            out.append((x[i], y + lo[1], z[i]))
            pick.append(kinds[count.argmax()])
    return np.array(out), np.array(pick)


def even(cubes, look):
    """for each depth layer: the left and right edge, row by row, without in-and-out steps"""
    out, pick = [], []
    for y in np.unique(cubes[:, 1]):
        m = np.nonzero(cubes[:, 1] == y)[0]
        zs = np.unique(cubes[m, 2])
        rows = [m[cubes[m, 2] == z] for z in zs]
        left = median_filter([cubes[r, 0].min() for r in rows], ROWS, mode='nearest')
        right = median_filter([cubes[r, 0].max() for r in rows], ROWS, mode='nearest')
        for z, r, a, b in zip(zs, rows, left, right):
            for x in range(a, b + 1):
                out.append((x, y, z))
                pick.append(look[r[np.argmin(abs(cubes[r, 0] - x))]])
    return np.array(out), np.array(pick)


def level(cubes, trunk, sign):
    """which arm cubes stay (sign: +1 for the arm on the +X side): from the neck outward the top line of trunk and arm never goes up again (no notch, no spike on
    the shoulder); the arm cubes above the lowest top so far are taken away"""
    ax, tx = cubes[:, 0] * sign, trunk[:, 0] * sign
    stay = np.ones(len(cubes), bool)
    inside = tx == ax.min() - 1                 # the trunk column next to the arm: the line starts there
    low = trunk[inside, 2].max() if inside.any() else cubes[:, 2].max()
    for x in range(ax.min(), ax.max() + 1):
        here = ax == x
        stay[here] = cubes[here, 2] <= low
        top = [c[m, 2].max() for c, m in ((cubes, here & stay), (trunk, tx == x)) if m.any()]
        if top:
            low = min(low, max(top))
    return stay


def posed(body):
    """the output of build() with the arms turned out and rest_abduction_deg 0"""
    parts = dict(body['parts'])
    for side, sign in (('L', 1), ('R', -1)):
        names = [p + side for p in ARM]
        cubes = np.vstack([parts[n]['cubes'] for n in names])
        look = np.vstack([np.column_stack([parts[n]['codes'], np.full(len(parts[n]['cubes']), i)]) for i, n in enumerate(names)])      # colour codes + part
        cubes, look = turn(cubes, look, body['joints']['shoulder_' + side], body['rest_abduction_deg'] * sign)
        fist = look[:, -1] == 2
        c, k = even(cubes[~fist], look[~fist])
        if 'trunk' in parts:
            stay = level(c, parts['trunk']['cubes'], -1 if side == 'L' else 1)
            c, k = c[stay], k[stay]
        cubes, look = np.vstack([c, cubes[fist]]), np.vstack([k, look[fist]])
        for i, n in enumerate(names):
            m = look[:, -1] == i
            parts[n] = dict(parts[n], cubes=cubes[m], codes=look[m][:, :-1])
    return dict(body, parts=parts, rest_abduction_deg=0.0)
