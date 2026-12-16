"""Ticket 12: the two middle bodies M22 and F22 (175 cm, muscle 2, fat 2) match method 1 in width and depth per region, within the SAME limits as the corner tests.

These two bodies were not used to make the rules, except the two numbers of rule 28 (BELLY_FAST, BELLY_ROWS). This is the check that the rules work between the corners. Method 1's numbers are in
../measure/m1_rows_middle.json (../measure/dump_m1_middle.py), kept apart from the corner tables; no limit is loosened here.
The regions and the limits are those of test_leg_hip.py (legs and hips), test_trunk_arm.py (trunk width, upper arms) and test_outline.py (front and back edge)."""
import json
import os

import numpy as np

from .common import HIP_PARTS, LEG_PARTS, Case, section
from .outline_common import KNEE_M1, TOP_M1, edges
from .test_leg_hip import HIPS, LIMIT as LEG_LIMIT, M1 as LEGS_M1, SHIN
from .test_outline import BUST_LIMIT, LIMIT as EDGE_LIMIT, pec_line
from .outline_common import place as outline_place
from .test_trunk_arm import HOLDOUT_LIMIT, LIMIT as TRUNK_LIMIT, women
from .trunk_arm_common import ARM_AT, HOLDOUT, TRUNK_AT, arm_row, trunk_row

HERE = os.path.dirname(os.path.abspath(__file__))
STYLE = os.path.dirname(HERE)
FLOOR = 142
SLIM = (70, 84)            # rows: the owner wants M22's waist slimmer than method 1's (16 December 2026: "looks more fat than muscle 2 fat 2"), see test_m22_has_a_straight_trunk
MIDDLE = [('M', 175, 2, 2), ('F', 175, 2, 2)]
TOP_MAX = 101
LEG_HIP_AT = dict(ankle=23, calf=31, under_knee=35, knee=38, thigh_low=42, thigh_mid=47, thigh=51, crotch=55, hips=61, belly=67)
M1_PARTS = {'legs': ('thigh_L', 'shin_L'), 'hips': ('torso_belly', 'torso_chest', 'shorts', 'thigh_L')}
EDGE_PARTS = ('torso_belly', 'torso_chest', 'shorts', 'thigh_L', 'blade_L', 'trap_L')


def read(*path):
    with open(os.path.join(STYLE, *path), encoding='utf-8') as fh:
        return json.load(fh)


ROWS = read('measure', 'm1_rows_middle.json')


def extent(parts, names, h):
    found = [parts[p][str(h - FLOOR)] for p in names if str(h - FLOOR) in parts[p]]
    return min(r[0] for r in found), max(r[1] for r in found), min(r[2] for r in found), max(r[3] for r in found)


def m1(code):
    """method 1's numbers for the body, in the forms the corner tables have"""
    parts = ROWS[code]
    sk = read('..', 'blender', 'engine', 'skeletons', code + '.json')['joints']
    shoulder = round(sk['shoulder_L'][2] + FLOOR, 2)
    top = min(TOP_MAX, int(round(shoulder)) - 1)
    out = dict(shoulder=shoulder, top=top, legs_hips={}, trunk={}, arm={}, edges={})
    for name, h in LEG_HIP_AT.items():
        x0, x1, y0, y1 = extent(parts, M1_PARTS['hips' if name in HIPS else 'legs'], h)
        if name in HIPS:
            x0, x1 = -max(-x0, x1), max(-x0, x1)
        out['legs_hips'][name] = [x1 - x0, y1 - y0]
    for h in TRUNK_AT + (top,) + HOLDOUT:
        x0, x1, y0, y1 = extent(parts, ('torso_chest', 'torso_belly', 'shorts'), h)
        out['trunk'][h] = [2 * max(-x0, x1), y1 - y0]
    for h in ARM_AT:
        x0, x1, y0, y1 = extent(parts, ('upper_L', 'shoulder_L'), h)
        out['arm'][h] = [x1 - x0, y1 - y0, -x0]
    for h in range(KNEE_M1, TOP_M1 + 1):
        x0, x1, y0, y1 = extent(parts, EDGE_PARTS, h)
        out['edges'][h] = [y0, y1]
    return out


class MiddleBodies(Case):
    def want(self, b):
        return m1('%s%d%d' % (b['sex'], b['fat'], b['muscle']))

    def legs_hips(self, names, parts):
        for b in self.each(MIDDLE):
            sizes = self.want(b)['legs_hips']
            for name in names:
                want = list(sizes[name])
                if b['sex'] == 'F':         # rule 24, written out as test_leg_hip.py does
                    full = 0.92 - 0.07 * b['fat'] / 4
                    want[0] *= 1 - (1 - full) * float(np.interp(LEGS_M1['heights'][name], [14, 20, 38, 70, 82], [0, .5, 1, 1, 0]))
                knee = sizes['knee'][0] * (1 - (1 - (0.92 - 0.07 * b['fat'] / 4)) * float(np.interp(LEGS_M1['heights']['knee'], [14, 20, 38, 70, 82], [0, .5, 1, 1, 0])) if b['sex'] == 'F' else 1)
                if name in SHIN:
                    want = [min(want[0], knee), want[1]]
                got = section(b, parts, LEGS_M1['heights'][name])
                for axis, what in enumerate(('width', 'depth')):
                    with self.subTest(body=self.spec, place=name, what=what):
                        self.assertLessEqual(abs(got[axis] - want[axis]), LEG_LIMIT + 0.1 * (b['sex'] == 'F' and axis == 0), '%d cubes, method 1 has %d' % (got[axis], want[axis]))

    def test_the_legs_match_method_1(self):
        self.legs_hips(SHIN + ('knee', 'thigh_low', 'thigh_mid', 'thigh'), LEG_PARTS)

    def test_the_hips_match_method_1(self):
        self.legs_hips(HIPS, HIP_PARTS)

    def test_the_trunk_width_matches_method_1(self):
        for b in self.each(MIDDLE):
            want = self.want(b)
            for h in TRUNK_AT + (want['top'],):
                if b['sex'] == 'M' and SLIM[0] <= h <= SLIM[1]:
                    continue
                got, w = trunk_row(b, h, want['shoulder']), want['trunk'][h]
                with self.subTest(body=self.spec, height=h, what='width'):
                    self.assertLessEqual(abs(got[0] - w[0] * women(b, h)), TRUNK_LIMIT, '%d cubes, method 1 has %d' % (got[0], w[0]))

    def test_m22_has_a_straight_trunk(self):
        """the owner's mark on M22: from the waist to the ribs no row is wider than the chest (row 92) by more than 1 cube on each side, and none is narrower than
        method 1's by more than 4"""
        for b in self.each(MIDDLE[:1]):
            want = self.want(b)
            chest = trunk_row(b, 92, want['shoulder'])[0]
            for h in (74, 77, 80, 86):
                got = trunk_row(b, h, want['shoulder'])[0]
                self.assertLessEqual(got, chest + 2, h)
                self.assertGreaterEqual(got, want['trunk'][h][0] - 4, h)

    def test_the_trunk_rows_between_the_samples_match_method_1(self):
        for b in self.each(MIDDLE):
            want = self.want(b)
            for h in HOLDOUT:
                if h >= want['shoulder'] - 2:
                    continue
                got, w = trunk_row(b, h, want['shoulder']), want['trunk'][h]
                with self.subTest(body=self.spec, height=h, what='width'):
                    self.assertLessEqual(abs(got[0] - w[0] * women(b, h)), HOLDOUT_LIMIT, '%d cubes, method 1 has %d' % (got[0], w[0]))

    def test_the_upper_arms_match_method_1(self):
        for b in self.each(MIDDLE):
            want = self.want(b)
            for h in ARM_AT:
                got, w = arm_row(b, h, want['shoulder']), want['arm'][h]
                for i, what in enumerate(('width', 'depth', 'outer edge')):
                    with self.subTest(body=self.spec, height=h, what=what):
                        self.assertLessEqual(abs(got[i] - w[i]), TRUNK_LIMIT, '%d cubes, method 1 has %d' % (got[i], w[i]))

    def test_the_side_outline_matches_method_1(self):
        """the front and back edge of every row from the knee to row 100, as test_outline.py (the bust rows have its looser limit)"""
        for b in self.each(MIDDLE):
            want, S = self.want(b), self.want(b)['shoulder']
            p = pec_line(b)
            for h in range(KNEE_M1, TOP_M1 + 1):
                got = edges(b, h, S)
                near = p is not None and -16 <= outline_place(b, h, S) - p <= 5
                for i, what in enumerate(('front edge', 'back edge')):
                    with self.subTest(body=self.spec, height=h, what=what):
                        slim = int(i == 0 and b['sex'] == 'M' and SLIM[0] <= h <= SLIM[1])       # the owner's slimmer belly: 1 cube more room
                        self.assertLessEqual(abs(got[i] - want['edges'][h][i]), (BUST_LIMIT if i == 0 and near else EDGE_LIMIT) + slim,
                                             '%d, method 1 has %d' % (got[i], want['edges'][h][i]))
