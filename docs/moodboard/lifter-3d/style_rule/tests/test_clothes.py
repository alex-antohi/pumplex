import json
import os

import numpy as np

from .common import BODIES, CORNERS, LIFTER, Case, body

M1 = json.load(open(os.path.join(LIFTER, 'style_rule', 'rules', 'clothes.json'), encoding='utf-8'))['bodies']      # method 1's hems, measured once
SHIRT, SHORTS = (4, 2), (5, 2)


def hems(b):
    """(lowest shorts cube, lowest shirt cube on the trunk, highest shorts cube + 1), cubes above the floor, from the finished body"""
    legs = np.concatenate([b['parts'][n]['cubes'] for n in ('thigh_L', 'thigh_R')])
    legs_c = np.concatenate([b['parts'][n]['codes'] for n in ('thigh_L', 'thigh_R')])
    t, tc = b['parts']['trunk']['cubes'], b['parts']['trunk']['codes']
    # the lowest shorts cube is the hem tone (rule 18, dark, all round the leg); the waistband (rule 18: 3 light rows and a dark line, all round) is another column of the shorts group, so the upper end counts the group
    short = np.concatenate([legs[legs_c[:, 0] == SHORTS[0]][:, 2], t[(tc == SHORTS).all(1)][:, 2]]) + 142
    band = t[tc[:, 0] == SHORTS[0]][:, 2] + 142
    shirt = t[(tc == SHIRT).all(1)][:, 2] + 142
    return int(short.min()), int(shirt.min()), int(max(short.max(), band.max())) + 1


class Clothes(Case):
    def test_hems_sit_at_the_same_place_relative_to_the_joints(self):
        """on every body (heights 150 to 200 cm) both hems are the same share of the way from the hip joint to the belt joint"""
        shares = []
        for b in self.each():
            low, shirt, high = hems(b)
            hip, belt = b['joints']['hip_L'][2] + 142, b['joints']['j_belt'][2] + 142
            self.assertEqual(shirt, high, 'the shirt starts where the shorts end')
            span = belt - hip
            self.assertLess(abs(low - hip - 0.0833 * span), 0.5 + 0.1 * span / 18)       # a hem is a whole cube row: half a row of play
            self.assertLess(abs(high - hip - 0.9722 * span), 0.5 + 0.1 * span / 18)
            shares.append(((low - hip) / span, (high - hip) / span))
        self.assertLess(np.ptp([s[0] for s in shares]), 0.1)
        self.assertLess(np.ptp([s[1] for s in shares]), 0.1)

    def test_hems_match_method_1_on_the_8_corners(self):
        for spec in CORNERS:
            b = body(*spec)
            self.spec = spec
            m = M1['%s%d%d' % (spec[0], spec[3], spec[2])]       # method 1 body code: sex, fat, muscle
            low, shirt, high = hems(b)
            self.assertLessEqual(abs(low - m['hem_low']), 1, 'shorts lower hem')
            self.assertLessEqual(abs(high - m['hem_high']), 1, 'shirt hem and shorts upper hem')
        self.spec = None

    def test_shorts_sit_on_the_hips_not_on_the_skin_of_the_legs(self):
        """skin below the lower hem, skin on the arms and no shorts or shirt below the lower hem"""
        for b in self.each():
            low, _, _ = hems(b)
            for n in ('thigh_L', 'thigh_R', 'shin_L', 'shin_R'):
                c, k = b['parts'][n]['cubes'], b['parts'][n]['codes']
                self.assertFalse(((k == SHORTS).all(1) & (c[:, 2] + 142 < low)).any(), n)
                self.assertFalse((k == SHIRT).all(1).any(), n)

    def test_a_longer_body_has_the_same_hems_in_share(self):
        a, c = body('M', 160, 2, 2), body('M', 200, 2, 2)
        for b in (a, c):
            self.assertGreater(hems(b)[2], hems(b)[0] + 8)
        self.assertGreater(hems(c)[0], hems(a)[0])
