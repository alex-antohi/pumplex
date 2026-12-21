"""The overlay check (heights/CHECKLIST.md): the small body part by part against the 175 cm body made smaller by height / 175. The turned pose."""
import math

import numpy as np

from style_rule.render import turn

PARTS = ('head', 'trunk', 'upper_arm', 'forearm', 'fist', 'thigh', 'shin', 'boot')
SIDED = ('upper_arm', 'forearm', 'fist', 'thigh', 'shin', 'boot')
SLACK = 1.0      # cubes
SHARE = 0.08
ANGLE = 3.0      # degrees
AXES = ('width', 'depth', 'length')


def extents(c):
    return (np.ptp(c, axis=0) + 1).astype(float)


def thickness(c):
    """width and depth of an arm part: the median over its rows. The full extent of a slanted arm holds its lean and the place where it is cut from the next part"""
    rows = [np.ptp(c[c[:, 2] == z][:, :2], axis=0) + 1 for z in np.unique(c[:, 2])]
    return np.array((*np.median(rows, axis=0), np.ptp(c[:, 2]) + 1), float)


def neck(b):
    """width and depth of the neck: the middle one of the 3 rows of the head part from the neck joint up (one row alone moves with the rounding of the joint)"""
    c = b['parts']['head']['cubes']
    z = int(round(b['joints']['neck'][2]))
    rows = [np.ptp(c[c[:, 2] == k][:, :2], axis=0) + 1 for k in range(z, z + 3) if (c[:, 2] == k).any()]
    return np.median(rows, axis=0) if rows else extents(c)[:2]


def arm(b, side):
    return np.concatenate([b['parts'][n + side]['cubes'] for n in ('upper_arm_', 'forearm_', 'fist_')])


def gap(b, side):
    """the smallest number of empty cubes in a row between the arm and the rest of the body, from the elbow down (front view)"""
    sign = -1 if side == 'L' else 1
    a = arm(b, side)
    rest = np.concatenate([p['cubes'] for n, p in b['parts'].items() if not n.startswith(('upper_arm', 'forearm', 'fist'))])
    rest = rest[rest[:, 0] * sign > 0]
    out = []
    for z in np.unique(a[a[:, 2] <= b['joints']['elbow_' + side][2], 2]):
        row = rest[rest[:, 2] == z, 0] * sign
        if len(row):
            out.append((a[a[:, 2] == z, 0] * sign).min() - row.max() - 1)
    return float(min(out)) if out else None


def off(got, want):
    """more than 1 cube or 8 percent apart, whichever is larger (1 cube of rounding is normal at 150 cm)"""
    return abs(got - round(want)) > max(SLACK, SHARE * want)          # a size is a whole number of cubes: compare with the nearest one


def angle(b, side):
    """degrees from straight down of the line shoulder joint - middle of the fist, front view"""
    s = b['joints']['shoulder_' + side]
    f = b['parts']['fist_' + side]['cubes'].mean(0) + 0.5
    return math.degrees(math.atan2(abs(f[0] - s[0]), s[2] - f[2]))


def failures(small, big):
    """[(part, measure, small value, wanted value)]"""
    u = small['height_cm'] / 175.0
    a, b = turn.posed(small), turn.posed(big)
    out = []
    for part in PARTS:
        names = [part + '_L', part + '_R'] if part in SIDED else [part]
        for n in names:
            size = thickness if part in ('upper_arm', 'forearm', 'fist') else extents
            got, want = size(a['parts'][n]['cubes']), size(b['parts'][n]['cubes']) * u
            out += [(n, AXES[i], got[i], round(want[i], 1)) for i in range(3) if off(got[i], want[i])]
    got, want = neck(a), neck(b) * u
    out += [('neck', AXES[i], got[i], round(want[i], 1)) for i in range(2) if off(got[i], want[i])]
    for side in 'LR':
        got, want = gap(a, side), gap(b, side)
        if got is not None and want is not None and off(got, want * u):
            out.append(('gap_' + side, 'cubes', got, round(want * u, 1)))
        got, want = angle(a, side), angle(b, side)
        if abs(got - want) > ANGLE:
            out.append(('arm_' + side, 'angle', round(got, 1), round(want, 1)))
    return out
