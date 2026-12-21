"""Picture step: the arms turned out by the rest angle, put back on the cube grid. A turned cube does not sit on the pixel grid, and the outline got small
teeth from that. Here the whole arm (upper arm, forearm, fist) is sampled again in whole cubes, and its left and right edges are made even over a few rows.
For the still pictures only: the body itself (entry.build) stays straight, and a moving arm needs the same step for each frame (ticket 14)."""
import math

import numpy as np
from scipy.ndimage import median_filter

from ..rules import calm, corners_turned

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
    kinds, kind = np.unique(look, axis=0, return_inverse=True)
    hit = np.where(index >= 0, kind.ravel()[index], -1)[bx, 1:-1, bz].transpose(2, 0, 1)        # (depth layers, cells, samples) -> kind of cube, -1 empty
    y, i = np.nonzero((hit >= 0).sum(2) * 2 > SUB * SUB)
    count = (hit[y, i, :, None] == np.arange(len(kinds))).sum(1)                                  # the most frequent kind; a tie: the first one
    return np.column_stack([x[i], y + lo[1] + 1, z[i]]), kinds[count.argmax(1)]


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
            x = np.arange(a, b + 1)
            out.append(np.column_stack([x, np.full(len(x), y), np.full(len(x), z)]))
            pick.append(look[r[np.abs(cubes[r, 0] - x[:, None]).argmin(1)]])
    return np.concatenate(out), np.concatenate(pick)


def level(cubes, trunk, sign):
    """which arm cubes stay (sign: +1 for the arm on the +X side): from the neck outward the top line of trunk and arm never goes up again (no notch, no spike on
    the shoulder); the arm cubes above the lowest top so far are taken away"""
    ax, tx = cubes[:, 0] * sign, trunk[:, 0] * sign
    stay = np.ones(len(cubes), bool)
    inside = tx == ax.min() - 1                 # the trunk column next to the arm: the line starts there
    low = cubes[:, 2].max()
    if inside.any() and trunk[inside, 2].max() > (cubes[:, 2].min() + low) / 2:     # not when that column is only belly or hip: there is no shoulder there
        low = trunk[inside, 2].max()
    for x in range(ax.min(), ax.max() + 1):
        here = ax == x
        stay[here] = cubes[here, 2] <= low
        top = [c[m, 2].max() for c, m in ((cubes, here & stay), (trunk, tx == x)) if m.any()]
        if top:
            low = min(low, max(top))
    return stay


def touches(cubes, others, sign, elbow, gap=3):
    """True if in any row from the elbow (at the waist) down to the fist bottom the arm is nearer than `gap` (3) empty cubes to the rest of the body: then no white
    pixel is left between the two outlines"""
    others = others[others[:, 0] * sign > 0]
    for z in np.unique(cubes[cubes[:, 2] <= elbow, 2]):
        row = others[others[:, 2] == z, 0] * sign
        if len(row) and (cubes[cubes[:, 2] == z, 0] * sign).min() - row.max() - 1 < gap:
            return True
    return False


MORE_DEGREES = 8             # short bodies with a wide hip need up to 5
BEND = ('upper_arm_L', 'upper_arm_R', 'forearm_L', 'forearm_R')      # the parts whose corners the turn makes


def smallest_turn(body):
    """the arms turn out this far: the rest angle of the arms rule, plus the smallest whole number of degrees from 0 to MORE_DEGREES that keeps a gap from the waist to
    the fist and a wrist of two thirds of the fist or more"""
    fixed = _fixed(body['parts'])
    for more in range(MORE_DEGREES + 1):
        deg = body['rest_abduction_deg'] + more
        if _posed(body, deg, fixed, stop=True)[1]:
            break
    return deg


def posed(body):
    """the output of build() with the arms turned out and rest_abduction_deg 0"""
    if '_turned' in body:                   # under 175 cm: made smaller from the turned 175 cm body (rules/smaller.py)
        return dict(body, parts=dict(body['_turned']), rest_abduction_deg=0.0)
    parts = _posed(body, body['rest_abduction_deg'])[0]
    corners_turned.apply(parts, BEND)          # the turn makes new corners
    return dict(body, parts=parts, rest_abduction_deg=0.0)


def _fixed(parts):
    """the cells of the parts that are not arms: the same at every angle"""
    arms = {p + s for p in ARM for s in 'LR'}
    return {tuple(q) for n, p in parts.items() if n not in arms for q in p['cubes'].tolist()}


def _posed(body, deg, fixed=None, stop=False):
    """-> (parts with the arms turned out by deg, True if both arms are clear of the body and the wrists are thick enough).
    stop: the parts are not wanted when the answer is False, so the second arm is not posed when the first one fails"""
    good = True
    parts = dict(body['parts'])
    if '_turned' in body:
        return dict(body['_turned']), True             # the 175 cm pose made smaller
    fixed = _fixed(parts) if fixed is None else fixed
    for side, sign in (('L', 1), ('R', -1)):
        names = [p + side for p in ARM]
        cubes = np.vstack([parts[n]['cubes'] for n in names])
        look = np.vstack([np.column_stack([parts[n]['codes'], np.full(len(parts[n]['cubes']), i)]) for i, n in enumerate(names)])      # colour codes + part
        cubes, look = turn(cubes, look, body['joints']['shoulder_' + side], deg * sign)
        fist = look[:, -1] == 2
        c, k = even(cubes[~fist], look[~fist])
        if 'trunk' in parts:
            stay = level(c, parts['trunk']['cubes'], -1 if side == 'L' else 1)
            c, k = c[stay], k[stay]
        cubes, look = np.vstack([c, cubes[fist]]), np.vstack([k, look[fist]])
        taken = fixed | {tuple(q) for p in ARM for n in [p + ('R' if side == 'L' else 'L')] if n in parts for q in parts[n]['cubes'].tolist()}
        cubes, look = calm.arm(cubes, look, sign * -1, body['joints']['wrist_' + side][2], body['joints']['elbow_' + side][2], taken)    # rule 29
        others = np.vstack([p['cubes'] for n, p in parts.items() if n not in names])
        cubes, look = calm.holes(cubes, look, others)
        elbow = int(round(body['joints']['elbow_' + side][2]))
        shorts = parts['thigh_' + side]['cubes'][parts['thigh_' + side]['codes'][:, 0] == 5]
        cubes, look, (wrist, hand) = calm.one_line(cubes, look, sign * -1, taken, elbow, int(shorts[:, 2].min()) if len(shorts) else None)     # None: no shorts on the thigh (a test build)
        cubes, look = calm.no_waist(cubes, look, sign * -1, elbow, taken)
        cubes, look = calm.holes(cubes, look, others)
        good &= not touches(cubes, others, sign * -1, elbow) and wrist * 3 >= hand * 2
        for i, n in enumerate(names):
            m = look[:, -1] == i
            parts[n] = dict(parts[n], cubes=cubes[m], codes=look[m][:, :-1])
        if stop and not good:
            break
    return parts, good
