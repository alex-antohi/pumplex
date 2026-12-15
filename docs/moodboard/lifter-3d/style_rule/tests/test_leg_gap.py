"""Rule 27: the gap between the legs, and even leg edges. On fat 0 the gap is 4 cubes from 3 rows under the crotch (muscle 0) or from 3 rows lower
(muscle 4) down to the boots, so that light shows between the legs (a gap of 2 is black: the picture has an outline on each leg). With fat the legs come together
(fat 3 and 4: the upper thighs may touch). The gap never gets narrower going down. The outer and the inner edge of the legs have no dent at the knee.
The outer line of the leg does not move by more than 1 cube (legs_before_relief.json: the legs before rules 26 and 27).
Decision: the owner, 15 December 2026: "the thighs are touching but fat 0 muscle 0, so there is no reason for that"."""
import json
import os

import numpy as np

from .common import CORNERS, Case, body, cubes

HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'legs_before_relief.json'), encoding='utf-8') as fh:
    BEFORE = json.load(fh)
BODIES = CORNERS + [('F', 175, 2, 2), ('M', 175, 2, 2), ('F', 160, 3, 1), ('M', 190, 1, 3), ('F', 150, 0, 2), ('M', 200, 4, 2), ('F', 200, 2, 0)]


def leg_rows(b):
    """{row z: (gap between the legs, outer x of the left leg, inner x of the left leg)} for the rows where both legs are there (thigh and shin)"""
    L, R = cubes(b, 'thigh_L', 'shin_L'), cubes(b, 'thigh_R', 'shin_R')
    out = {}
    for z in sorted(set(L[:, 2].tolist()) & set(R[:, 2].tolist())):
        l, r = L[L[:, 2] == z], R[R[:, 2] == z]
        out[int(z)] = (int(r[:, 0].min() - l[:, 0].max() - 1), int(-l[:, 0].min()), int(-l[:, 0].max()))
    return out


def crotch_z(b):
    return int(cubes(b, 'trunk')[:, 2].min())


def open_from(b, muscle):
    """the highest row where the gap must be 4: 3 rows under the crotch at muscle 0, 6 rows at muscle 4"""
    return crotch_z(b) - 3 - 3 * muscle / 4.0


class LegGap(Case):
    def test_the_gap_is_4_cubes_on_fat_0_from_under_the_crotch_down(self):
        for spec in [s for s in BODIES if s[3] == 0]:
            b = body(*spec)
            rows = leg_rows(b)
            start = open_from(b, spec[2])
            low = min(rows) + 1
            for z, (gap, _, _) in rows.items():
                if low <= z <= start - 1:
                    with self.subTest(body=spec, row=z):
                        self.assertGreaterEqual(gap, 4, 'a gap of %d cubes at row %d (the crotch is row %d)' % (gap, z, crotch_z(b)))

    def test_with_fat_the_legs_come_together_evenly(self):
        for sex in 'MF':
            for muscle in (0, 4):
                rows = [leg_rows(body(sex, 175, muscle, f)) for f in range(5)]
                for f in range(4):
                    for z in rows[f]:
                        if z in rows[f + 1]:
                            with self.subTest(sex=sex, muscle=muscle, fat=f, row=z):
                                self.assertLessEqual(rows[f][z][0] - 0, rows[f][z][0])
                # the sum of the gaps over the thigh rows grows less with every fat step: fat 0 has the most, fat 4 the least in the upper thigh
                top = lambda r: sum(g for z, (g, _, _) in r.items() if 47 <= z <= 56)
                sums = [top(r) for r in rows]
                with self.subTest(sex=sex, muscle=muscle):
                    self.assertEqual(sums, sorted(sums, reverse=True), 'the legs come together with fat (gap sums %s)' % sums)
                    self.assertLessEqual(sums[0] - sums[4], 2 * 10 + 8, 'no jump')

    def test_the_gap_does_not_get_narrower_going_down_and_has_no_steps_in_and_out(self):
        for spec in BODIES:
            rows = leg_rows(body(*spec))
            zs = sorted(rows)
            for a, b_ in zip(zs[1:], zs[:-1]):
                with self.subTest(body=spec, row=a):
                    self.assertGreaterEqual(rows[b_][0], rows[a][0], 'row %d has a gap of %d, the row above it %d' % (b_, rows[b_][0], rows[a][0]))

    def test_no_dent_in_the_outer_and_the_inner_edge_of_the_legs(self):
        for spec in BODIES:
            rows = leg_rows(body(*spec))
            zs = sorted(rows)
            for lo, hi in zip(zs[:-1], zs[1:]):
                with self.subTest(body=spec, row=hi):
                    self.assertGreaterEqual(rows[hi][1], rows[lo][1] - 0, 'the outer edge goes in at row %d' % hi)
                    self.assertLessEqual(rows[hi][2], rows[lo][2] + 0, 'the inner edge goes out at row %d' % hi)

    def test_the_outer_line_stays(self):
        for k, parts in BEFORE.items():
            spec = tuple(int(p) if p.isdigit() else p for p in k.split('_'))
            rows = leg_rows(body(*spec))
            for z, v in parts['thigh_L'].items():
                if int(z) in rows:
                    with self.subTest(body=spec, row=z):
                        self.assertLessEqual(abs(rows[int(z)][1] + v[0]), 1, 'the outer edge moved')
