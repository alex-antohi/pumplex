"""Rule 23: the thigh in the side view. Round muscle shapes: the quadriceps at the front (one wide soft curve, fullest from the middle of the thigh up, going in
above the knee) and the hamstrings at the back (a softer curve that goes in at the back of the knee). The curves grow with muscle and get softer with fat.
The front view stays straight: the widths do not change (tests/shin_widths.json for the shin; the thigh widths are those of rule 13). Decision: the owner, 15 December 2026."""
import json
import os

import numpy as np

from .common import BODIES, CORNERS, Case, body, rows
from .test_calf import ALL, BETWEEN, edges as shin_edges

HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'm1_calf.json'), encoding='utf-8') as fh:
    PICTURE = json.load(fh)


def thigh_edges(b, side='L'):
    """[(row z, front reach, back reach)] of the thigh rows, from the knee up"""
    c = b['parts']['thigh_' + side]['cubes']
    return [(int(z), -int(c[c[:, 2] == z][:, 1].min()), int(c[c[:, 2] == z][:, 1].max()) + 1) for z in sorted(np.unique(c[:, 2]))]


def bulge(b, k):
    """how far the edge (k = 1 front, 2 back) of the thigh goes out over the straight line between the knee row and the top of the thigh, in cubes"""
    e = np.array(thigh_edges(b), float)
    line = np.interp(e[:, 0], [e[0, 0], e[-1, 0]], [e[0, k], e[-1, k]])
    return float((e[:, k] - line).max())


class Thigh(Case):
    def test_the_front_of_the_thigh_is_round_and_more_with_muscle(self):
        for sex in 'MF':
            lean, strong = body(sex, 175, 0, 0), body(sex, 175, 4, 0)
            with self.subTest(sex=sex):
                self.assertGreaterEqual(bulge(strong, 1), 1.0, 'the quadriceps at muscle 4')
                self.assertGreaterEqual(bulge(strong, 1), bulge(lean, 1) + 1.0, 'muscle 4 against muscle 0')

    def test_the_back_of_the_thigh_is_round_and_more_with_muscle(self):
        for sex in 'MF':
            lean, strong = body(sex, 175, 0, 0), body(sex, 175, 4, 0)
            with self.subTest(sex=sex):
                self.assertGreaterEqual(bulge(strong, 2), 1.0, 'the hamstrings at muscle 4')
                self.assertGreaterEqual(bulge(strong, 2), bulge(lean, 2) + 1.0, 'muscle 4 against muscle 0')

    def test_fat_makes_the_curves_softer_but_the_thigh_stays_full(self):
        for sex in 'MF':
            with self.subTest(sex=sex):
                lean, fat = body(sex, 175, 4, 0), body(sex, 175, 4, 4)
                for k in (1, 2):
                    self.assertLess(bulge(fat, k), bulge(lean, k))
                mid = lambda b: np.mean([e[1] + e[2] for e in thigh_edges(b)])
                self.assertGreater(mid(fat), mid(lean))

    def test_the_knee_is_narrower_in_depth_than_the_thigh_and_the_calf_on_muscular_bodies(self):
        for spec in (('M', 175, 4, 0), ('F', 175, 4, 0), ('M', 175, 3, 1), ('F', 175, 3, 1), ('M', 190, 4, 0), ('F', 160, 4, 0)):
            self.spec = spec
            b = body(*spec)
            margin = 2 if spec[3] == 0 else 1          # fat keeps the knee fuller
            t, s = thigh_edges(b), shin_edges(b)
            knee = t[0][1] + t[0][2]
            thigh = max(e[1] + e[2] for e in t)
            calf = max(f + k for f, k in s.values())
            self.assertGreaterEqual(thigh, knee + margin, 'thigh against knee')
            self.assertGreaterEqual(calf, knee + margin, 'calf against knee')
        self.spec = None

    def test_the_thigh_is_within_2_cubes_of_method_1(self):
        """the side picture of method 1 is the guide for the size: knee row to the top of the thigh"""
        for spec in CORNERS:
            self.spec = spec
            b = body(*spec)
            pic = PICTURE['picture']['%s%d%d' % (spec[0], spec[3], spec[2])]
            J = b['joints']
            for z, f, k in thigh_edges(b):
                h = float(np.interp(z + 142 + 0.5, [J['knee_L'][2] + 142, J['hip_L'][2] + 142], [37.5, 56.5]))
                if h > 40:
                    continue                    # the picture table of the calf ends at row 40; higher rows are checked by rule 20's tests
                i = PICTURE['heights'].index(int(h))
                self.assertLessEqual(abs(f - pic['front'][i]), 2)
                self.assertLessEqual(abs(k - pic['back'][i]), 2)
        self.spec = None

    def test_the_outline_is_smooth_from_the_buttock_to_the_boot(self):
        for b in self.each(BETWEEN):
            for side in 'LR':
                t = thigh_edges(b, side)
                for k in (1, 2):
                    series = np.array([e[k] for e in t])
                    self.assertLessEqual(np.abs(np.diff(series)).max(), 2, 'a step')
                    self.assertLessEqual(np.abs(np.diff(series, 2)).max(), 3, 'a tooth')
                s = shin_edges(b, side)
                for k in (0, 1):                # the shin joins the thigh at the knee
                    self.assertLessEqual(abs(s[max(s)][k] - t[0][k + 1]), 2)

    def test_the_front_view_is_as_before(self):
        """the width of every thigh row is that of rule 13's build"""
        for spec in BETWEEN:
            self.spec = spec
            b = body(*spec)
            for side in 'LR':
                w = rows(b['parts']['thigh_' + side]['cubes'])
                down = [w[z][0] for z in sorted(w)]
                self.assertTrue(all(lo <= up + 1 for up, lo in zip(down[1:], down)), 'the thigh gets wider going up, as before')
        self.spec = None
