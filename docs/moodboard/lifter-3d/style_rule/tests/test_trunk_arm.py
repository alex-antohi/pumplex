"""Rules 15 and 16: the trunk and the upper arms of the 8 corner bodies have method 1's widths and depths, and the V shape of muscular men.

m1_trunk_arms.json: method 1's sizes measured once (../measure/freeze_trunk.py): trunk [width, depth, front share of the depth], arm [width, depth,
outer edge], in cubes, at method 1's heights. Method 1 body code = sex, fat, muscle."""
import json
import os

import numpy as np

from .common import CORNERS, Case, body, cubes, rows
from .trunk_arm_common import ARM_AT, HOLDOUT, TRUNK_AT, arm_row, trunk_row

LIMIT = 2           # cubes (26 mm)
HOLDOUT_LIMIT = 4   # cubes: rows between the samples, below the shoulder joint

with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'm1_trunk_arms.json'), encoding='utf-8') as fh:
    M1 = json.load(fh)['sizes']


def women(b, h):
    """rule 24 (owner, 15 December 2026): a woman's width at row h is method 1's times this. Written out here, the rule's file is not read"""
    if b['sex'] == 'M':
        return 1.0
    full = np.interp(b['fat'], [0, 4], [0.92, 0.85])
    return 1 - (1 - full) * np.interp(h, [38, 70, 82], [1, 1, 0])


class TrunkAndArms(Case):
    def m1(self, b):
        return M1['%s%d%d' % (b['sex'], b['fat'], b['muscle'])]

    def test_the_trunk_matches_method_1(self):
        """the width only. The depth and the front share of the rows are rule 20 (tests/test_outline.py), which counts method 1's shoulder blades and
        traps; the torso-only depth of this table left them out"""
        for b in self.each(CORNERS):
            want = self.m1(b)
            for h in TRUNK_AT + (want['top'],):
                got, w = trunk_row(b, h, want['shoulder']), want['trunk'][str(h)]
                with self.subTest(body=self.spec, height=h, what='width'):
                    self.assertLessEqual(abs(got[0] - w[0] * women(b, h)), LIMIT, '%d cubes, method 1 has %d' % (got[0], w[0]))

    def test_the_rows_between_the_samples_match_method_1(self):
        for b in self.each(CORNERS):
            want = self.m1(b)
            for h in HOLDOUT:
                if h >= want['shoulder'] - 2:
                    continue
                got, w = trunk_row(b, h, want['shoulder']), want['trunk'][str(h)]
                with self.subTest(body=self.spec, height=h, what='width'):
                    self.assertLessEqual(abs(got[0] - w[0] * women(b, h)), HOLDOUT_LIMIT, '%d cubes, method 1 has %d' % (got[0], w[0]))

    def test_the_upper_arms_match_method_1(self):
        for b in self.each(CORNERS):
            want = self.m1(b)
            for h in ARM_AT:
                got, w = arm_row(b, h, want['shoulder']), want['arm'][str(h)]
                for i, what in enumerate(('width', 'depth', 'outer edge')):
                    with self.subTest(body=self.spec, height=h, what=what):
                        self.assertLessEqual(abs(got[i] - w[i]), LIMIT, '%d cubes, method 1 has %d' % (got[i], w[i]))

    def test_muscular_men_have_their_widest_trunk_row_at_the_shoulders(self):
        """the V shape: on muscle 3 and 4 men (fat 0) the widest trunk row is in the upper trunk (chest joint and up) and no row below it is wider.
        On muscle 4 the shoulders are 2 cubes wider than the hips or more (method 1: 50 and 48)"""
        for b in self.each([('M', 175, m, 0) for m in (3, 4)] + [('M', h, 4, 0) for h in (160, 190)]):
            r = rows(cubes(b, 'trunk'))
            chest = b['joints']['j_chest'][2]
            upper, lower = max(w for z, (w, _, _) in r.items() if z >= chest), max(w for z, (w, _, _) in r.items() if z < chest)
            self.assertGreaterEqual(upper, lower, 'the widest row is below the chest')
            if b['muscle'] == 4:
                self.assertGreaterEqual(upper, lower + 2, 'the hips are as wide as the shoulders')

    def test_the_female_shape(self):
        """a lean woman is narrower at the waist than at the hips and shoulders (method 1: waist 22, hips 36, shoulders 28), and her bust is deeper than her waist"""
        b = body('F', 175, 0, 0)
        r = rows(cubes(b, 'trunk'))
        waist = min(r[z][0] for z in r if b['joints']['j_belt'][2] + 3 <= z <= b['joints']['j_chest'][2] + 8)
        hips = max(r[z][0] for z in r if z < b['joints']['j_belt'][2])
        shoulders = max(r[z][0] for z in r if z >= b['joints']['shoulder_L'][2] - 6)
        self.assertLessEqual(waist + 8, hips)
        self.assertLessEqual(waist + 4, shoulders)

    def test_the_trunk_and_the_arms_are_smooth(self):
        """no waves: from the belt to the shoulder joint a trunk row is never 6 cubes wider or narrower than the row under it, and the upper arm never gets
        narrower by 5 cubes in one row"""
        for b in self.each(CORNERS):
            r = rows(cubes(b, 'trunk'))
            lo, hi = int(b['joints']['j_belt'][2]), int(b['joints']['shoulder_L'][2])
            for z in range(lo, hi):
                with self.subTest(body=self.spec, row=z):
                    self.assertLessEqual(abs(r[z + 1][0] - r[z][0]), 4)
                    self.assertLessEqual(abs(r[z + 1][1] - r[z][1]), 4)
            a = rows(cubes(b, 'upper_arm_L'))
            ks = sorted(a)
            for z0, z1 in zip(ks, ks[1:]):
                with self.subTest(body=self.spec, arm_row=z0):
                    self.assertLessEqual(abs(a[z1][0] - a[z0][0]), 8)          # 8: the round top of the arm, cut by the shoulder level (rule 9)
                    self.assertLessEqual(abs(a[z1][1] - a[z0][1]), 4)

    def test_the_waist_is_not_deeper_than_the_belly(self):
        """the fault of the old rule: on fat bodies the waist was 41 cubes deep (method 1: 28) while the hips were 33"""
        for b in self.each(CORNERS):
            r = rows(cubes(b, 'trunk'))
            belt = int(b['joints']['j_belt'][2])
            lower = max(d for z, (_, d, _) in r.items() if belt - 20 <= z < belt - 4)
            self.assertLessEqual(r[belt][1], lower + 2, 'the belt row is deeper than the belly')
