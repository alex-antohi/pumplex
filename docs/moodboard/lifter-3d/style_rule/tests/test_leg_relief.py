"""Rule 26: small real muscle shapes at the front of the legs. The thigh has a soft front curve that runs round to the sides, the knee has a groove between the
thigh and the shin with a small knee cap in the middle, and the shin has a soft curve under the knee. 1 to 2 cubes deep, clear at muscle 4, almost flat at
muscle 0, softer with fat. The outline does not change: the width and the front and back reach of every row are as before.
Decision: the owner, 15 December 2026 ("the details can be painted, but shadows will come from lighting": the shape must give the light something to shade).
legs_before_relief.json: x range, y range and number of cubes of every row before this rule (measure/freeze_legs_before_relief.py).
The outline test builds without the calm leg edges of rule 29: that rule moves the outline on purpose, after this one."""
import json
import os

import numpy as np

from style_rule import build
from style_rule.rules import calm, corners_turned, hem_cover

from .body_cache import variant
from .common import Case, body, cubes

HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'legs_before_relief.json'), encoding='utf-8') as fh:
    BEFORE = json.load(fh)


def key(spec):
    return '%s_%d_%d_%d' % spec


def specs():
    return [tuple(int(p) if p.isdigit() else p for p in k.split('_')) for k in BEFORE]


def carved(b, spec, part, rows=None):
    """cubes the rule took away from the rows of the part (the number of cubes before, less the number now)"""
    c = cubes(b, part)
    out = {}
    for z, v in BEFORE[key(spec)][part].items():
        out[int(z)] = v[4] - int((c[:, 2] == int(z)).sum())
    return out if rows is None else {z: out[z] for z in out if z in rows}


def knee_z(b):
    return int(round(b['joints']['knee_L'][2]))


def thigh_rows(b):
    c = cubes(b, 'thigh_L')
    zs = sorted(set(c[:, 2].tolist()))
    return zs


def total(d):
    return sum(d.values())


@variant
def without_corners(sex, height_cm, muscle, fat):
    """without the trims of corners that stick out on a turned body (and of the thigh under the shorts): they take cubes at the corners of the thigh, which are not relief"""
    real = corners_turned.apply, corners_turned.joined, hem_cover.apply
    corners_turned.apply = corners_turned.joined = lambda parts, names: None
    hem_cover.apply = lambda parts: None
    try:
        return build(sex, height_cm, muscle, fat)
    finally:
        corners_turned.apply, corners_turned.joined, hem_cover.apply = real


@variant
def without_calm(sex, height_cm, muscle, fat):
    real = calm.apply
    calm.apply = lambda parts: None
    try:
        return build(sex, height_cm, muscle, fat)
    finally:
        calm.apply = real


class LegRelief(Case):
    def test_the_outline_does_not_change(self):
        for spec in specs():
            b = without_calm(*spec)
            for part in ('thigh_L', 'shin_L'):
                c = cubes(b, part)
                for z, v in BEFORE[key(spec)][part].items():
                    r = c[c[:, 2] == int(z)]
                    with self.subTest(body=spec, part=part, row=z):
                        self.assertEqual([int(r[:, 0].min()), int(r[:, 0].max()), int(r[:, 1].min()), int(r[:, 1].max())], v[:4])

    def test_the_thigh_front_is_round_and_more_with_muscle(self):
        for sex in 'MF':
            lean, strong = (sex, 175, 0, 0), (sex, 175, 4, 0)
            top = lambda s: (lambda zs: {z for z in zs[len(zs) // 3:]})(thigh_rows(body(*s)))
            with self.subTest(sex=sex):
                c0, c4 = carved(without_corners(*lean), lean, 'thigh_L', top(lean)), carved(without_corners(*strong), strong, 'thigh_L', top(strong))
                self.assertGreaterEqual(total(c4), 12, 'cubes taken away at the sides of the thigh at muscle 4')
                self.assertLessEqual(total(c0), 3, 'almost flat at muscle 0')

    def test_the_knee_has_a_groove_and_a_knee_cap(self):
        for sex in 'MF':
            spec = (sex, 175, 4, 0)
            b = body(*spec)
            k = knee_z(b)
            with self.subTest(sex=sex):
                above = carved(b, spec, 'thigh_L', range(k, k + 4))
                self.assertGreaterEqual(total(above), 6, 'the groove above the knee cap')
                c = cubes(b, 'thigh_L', 'shin_L')
                cap = c[(c[:, 2] >= k - 2) & (c[:, 2] <= k + 1)]
                # the knee cap: in the middle of each row the front is the most forward
                for z in range(k - 2, k + 2):
                    r = cap[cap[:, 2] == z]
                    mid = (r[:, 0].min() + r[:, 0].max()) / 2
                    ymin = r[:, 1].min()
                    self.assertLessEqual(abs(r[r[:, 1] == ymin][:, 0].mean() - mid), 2, 'the most forward cubes are in the middle (row %d)' % z)

    def test_the_shin_has_a_soft_curve_under_the_knee(self):
        for sex in 'MF':
            spec = (sex, 175, 4, 0)
            with self.subTest(sex=sex):
                self.assertGreaterEqual(total(carved(body(*spec), spec, 'shin_L')), 6)

    def test_fat_makes_the_shapes_softer(self):
        for sex in 'MF':
            lean, fat = (sex, 175, 4, 0), (sex, 175, 4, 4)
            with self.subTest(sex=sex):
                a = sum(total(carved(body(*s), s, p)) for p in ('thigh_L', 'shin_L') for s in (lean,))
                f = sum(total(carved(body(*s), s, p)) for p in ('thigh_L', 'shin_L') for s in (fat,))
                self.assertLess(f, a)

    def test_the_shapes_are_wide_and_smooth_no_single_cubes(self):
        """no column of the front is further out, and no row is further in, than both its neighbours by more than a cube (inside the leg, not at its sides)"""
        for spec in specs():
            b = body(*spec)
            c = cubes(b, 'thigh_L', 'shin_L')
            front = {}
            for z in set(c[:, 2].tolist()):
                r = c[c[:, 2] == z]
                for x in set(r[:, 0].tolist()):
                    front[(x, z)] = int(r[r[:, 0] == x][:, 1].min())
            bad = []
            for (x, z), y in front.items():
                if (x - 1, z) in front and (x + 1, z) in front and y < min(front[(x - 1, z)], front[(x + 1, z)]) - 1 and \
                        (x, z - 1) in front and (x, z + 1) in front and y < min(front[(x, z - 1)], front[(x, z + 1)]):
                    bad.append((x, z))
            with self.subTest(body=spec):
                self.assertEqual(bad, [], 'a single cube sticks out')

    def test_no_more_than_2_cubes_deep(self):
        for spec in specs():
            b = body(*spec)
            for part in ('thigh_L', 'shin_L'):
                for z, n in carved(b, spec, part).items():
                    w = BEFORE[key(spec)][part][str(z)]
                    with self.subTest(body=spec, part=part, row=z):
                        self.assertLessEqual(n, 2 * (w[1] - w[0] + 1))
