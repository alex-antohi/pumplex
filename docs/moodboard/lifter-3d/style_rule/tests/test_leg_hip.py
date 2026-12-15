"""Rule 13: the legs and hips of the 8 corner bodies have method 1's widths and depths.

m1_legs_hips.json: method 1's sizes [width, depth] in cubes, measured once (../measure/freeze.py). Method 1 body code = sex, fat, muscle."""
import json
import os

import numpy as np

from .common import CORNERS, HIP_PARTS, LEG_PARTS, Case, section

LIMIT = 2       # cubes (26 mm)

with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'm1_legs_hips.json'), encoding='utf-8') as fh:
    M1 = json.load(fh)

SHIN = ('ankle', 'calf', 'under_knee')              # below the knee
HIPS = ('crotch', 'hips', 'belly')


class LegsAndHips(Case):
    def compare(self, names, parts):
        for b in self.each(CORNERS):
            sizes = M1['sizes']['%s%d%d' % (b['sex'], b['fat'], b['muscle'])]
            for name in names:
                want = list(sizes[name])
                if b['sex'] == 'F':         # rule 24: the women's width is method 1's times the factor (written out here, the rule's file is not read)
                    full = 0.92 - 0.07 * b['fat'] / 4
                    want[0] *= 1 - (1 - full) * float(np.interp(M1['heights'][name], [14, 20, 38, 70, 82], [0, .5, 1, 1, 0]))
                want_knee = sizes['knee'][0] * (1 - (1 - (0.92 - 0.07 * b['fat'] / 4)) * float(np.interp(M1['heights']['knee'], [14, 20, 38, 70, 82], [0, .5, 1, 1, 0])) if b['sex'] == 'F' else 1)
                if name in SHIN:            # rule 8 wins over method 1 for the width: nothing below the knee is wider than the knee (the depth is the calf, rule 22)
                    want = [min(want[0], want_knee), want[1]]
                got = section(b, parts, M1['heights'][name])
                for axis, what in enumerate(('width', 'depth')):
                    with self.subTest(body=self.spec, place=name, what=what):
                        self.assertLessEqual(abs(got[axis] - want[axis]), LIMIT + 0.1 * (b['sex'] == 'F' and axis == 0), '%d cubes, method 1 has %d' % (got[axis], want[axis]))

    def test_the_legs_match_method_1(self):
        self.compare(SHIN + ('knee', 'thigh_low', 'thigh_mid', 'thigh'), LEG_PARTS)

    def test_the_hips_match_method_1(self):
        self.compare(HIPS, HIP_PARTS)
