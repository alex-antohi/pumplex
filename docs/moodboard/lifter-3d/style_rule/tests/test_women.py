"""Rules 24 and 25. The women's hips, shorts, thighs and knees are narrower (0.92 at fat 0, 0.85 at fat 4, by fat; the full change from method 1 row 38 to
70, half of it at row 20, none at row 14 and none at row 82). Bodies between the corners lie between them (the mesh bulk).
Decisions: the owner, 15 December 2026 ("in general the female characters have the lower body a little big in proportions"; he chose B for lean women, C for heavy).
women_before.json: the widths of the build before these rules (measure/freeze_women_before.py)."""
import json
import os

import numpy as np

from .common import CORNERS, HIP_PARTS, Case, body, cubes, rows, section

HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'women_before.json'), encoding='utf-8') as fh:
    BEFORE = json.load(fh)
with open(os.path.join(HERE, 'm1_legs_hips.json'), encoding='utf-8') as fh:
    M1 = json.load(fh)

HIPS_ROW = M1['heights']['hips']
LIMIT = 2
BETWEEN = [(s, h, m, f) for s in 'MF' for h in (160, 175, 190) for m, f in ((2, 2), (1, 3), (3, 1), (2, 0), (0, 2), (4, 2), (2, 4))]


def women_factor(fat, row):
    """written out here on purpose: the rule's own file is not read"""
    full = 0.92 + (0.85 - 0.92) * fat / 4
    return 1 - (1 - full) * float(np.interp(row, [14, 20, 38, 70, 82], [0, .5, 1, 1, 0]))


def hips(b):
    return section(b, HIP_PARTS, HIPS_ROW)[0]


def corner_mean(sex, muscle, fat, height=175):
    """the hip width the 4 corners of the sex give at this muscle and fat (bilinear)"""
    w = {k: hips(body(sex, height, *mf)) for k, mf in dict(a=(0, 0), b=(4, 0), c=(0, 4), d=(4, 4)).items()}
    m, f = muscle / 4, fat / 4
    return w['a'] * (1 - m) * (1 - f) + w['b'] * m * (1 - f) + w['c'] * (1 - m) * f + w['d'] * m * f


class Women(Case):
    def test_the_women_corners_are_narrower_by_the_factor(self):
        """the hips of the 4 women corners: method 1's width times the factor, within 2 cubes"""
        for spec in [c for c in CORNERS if c[0] == 'F']:
            b = body(*spec)
            want = M1['sizes']['F%d%d' % (spec[3], spec[2])]['hips'][0] * women_factor(spec[3], HIPS_ROW)
            with self.subTest(body=spec):
                self.assertLessEqual(abs(hips(b) - want), LIMIT, 'the hips are %d, method 1 times the factor is %.1f' % (hips(b), want))

    def test_the_men_legs_are_as_before(self):
        """the men's legs are as wide as before these rules, to 2 cubes (rule 27 takes the gap between the legs from the inner side, and makes the edges even)"""
        for spec in [c for c in CORNERS if c[0] == 'M']:
            b = body(*spec)
            before = BEFORE['M%d%d' % (spec[3], spec[2])]
            for part in ('thigh_L', 'shin_L'):
                got = {str(z): r[0] for z, r in rows(cubes(b, part)).items()}
                for z, w in before[part].items():
                    with self.subTest(body=spec, part=part, row=z):
                        self.assertLessEqual(abs(got[z] - w), 2)

    def test_a_body_between_the_corners_lies_between_them(self):
        """rule 25: the hips of a body between the corners are the corners' own mix (within 3 cubes), on both sexes and at 3 heights"""
        for sex, height, muscle, fat in BETWEEN:
            with self.subTest(body=(sex, height, muscle, fat)):
                got = hips(body(sex, height, muscle, fat))
                self.assertLessEqual(abs(got - corner_mean(sex, muscle, fat, height)), 3, 'the hips are %d' % got)

    def test_the_average_woman_lies_between_the_lean_and_the_heavy(self):
        lean = hips(body('F', 175, 0, 0)), hips(body('F', 175, 4, 0))
        heavy = hips(body('F', 175, 0, 4)), hips(body('F', 175, 4, 4))
        f22 = hips(body('F', 175, 2, 2))
        self.assertGreater(f22, max(lean) + 1, 'wider than both lean women')
        self.assertLess(f22, min(heavy) + 1 - 2, 'narrower than both heavy women')
        self.assertLessEqual(abs(f22 - np.mean(lean + heavy)), 3)

    def test_the_hips_do_not_get_narrower_with_more_fat_or_muscle(self):
        for sex in 'MF':
            for k in range(1, 5):
                with self.subTest(sex=sex, step=k):
                    self.assertGreaterEqual(hips(body(sex, 175, 2, k)), hips(body(sex, 175, 2, k - 1)))
                    self.assertGreaterEqual(hips(body(sex, 175, k, 2)), hips(body(sex, 175, k - 1, 2)))

    def test_the_women_waist_shoulders_and_chest_are_as_before(self):
        """rows from 83 up of the trunk are the same as before (the arms and the shoulders are other rules)"""
        for spec in [c for c in CORNERS if c[0] == 'F']:
            b = body(*spec)
            before = BEFORE['F%d%d' % (spec[3], spec[2])]['trunk']
            got = {str(z): r[0] for z, r in rows(cubes(b, 'trunk')).items()}
            with self.subTest(body=spec):
                for z, w in before.items():
                    if 83 <= int(z) + 142 <= 96:          # above that: the shoulders and the neck, ticket 08 and 09
                        self.assertLessEqual(abs(got[z] - w), 2, 'row %s' % z)       # the chest is ticket 08's: within 2 cubes

    def test_the_change_is_full_from_the_knee_to_the_hips_and_fades_to_the_boots(self):
        """the thigh is narrower by the factor, the shin at the boots is as before (the factor is 1 at row 14)"""
        for spec in [c for c in CORNERS if c[0] == 'F']:
            b = body(*spec)
            before = BEFORE['F%d%d' % (spec[3], spec[2])]
            thigh = {str(z): r[0] for z, r in rows(cubes(b, 'thigh_L')).items()}
            zs = sorted(int(z) for z in before['thigh_L'])
            mid = zs[len(zs) // 2]
            with self.subTest(body=spec):
                self.assertLess(thigh[str(mid)], before['thigh_L'][str(mid)], 'thigh narrower')
                low = {str(z): r[0] for z, r in rows(cubes(b, 'shin_L')).items()}
                lowest = min(int(z) for z in before['shin_L'])
                self.assertLessEqual(abs(low[str(lowest)] - before['shin_L'][str(lowest)]), 2, 'the shin above the boot')

    def test_the_hip_and_knee_joints_move_in_with_the_legs(self):
        """the joint is in the middle of its leg (within 1.5 cubes), on the women and on the men"""
        for spec in [('F', 175, 0, 0), ('F', 175, 4, 4), ('F', 175, 2, 2), ('M', 175, 4, 0)]:
            b = body(*spec)
            for joint, part in (('hip_L', 'thigh_L'), ('knee_L', 'thigh_L')):
                z = int(np.floor(b['joints'][joint][2]))
                z = min(z, max(rows(cubes(b, part))) - 1) if joint == 'hip_L' else z
                c = cubes(b, part)
                r = c[c[:, 2] == z]
                with self.subTest(body=spec, joint=joint):
                    self.assertGreater(len(r), 0)
                    self.assertLessEqual(abs(b['joints'][joint][0] - (r[:, 0].min() + r[:, 0].max() + 1) / 2), 1.5)
