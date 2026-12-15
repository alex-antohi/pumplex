"""Rule 21: the crotch. The gap between the legs starts under the lower hem of the shorts, as in method 1, so each leg comes out of the shorts and no row of
bare skin joins the legs. Rule 18 draws the hem and the middle seam of the shorts.
tests/m1_crotch.json: method 1's crotch row and shorts lines per body (sex, fat, muscle), measured once (../measure/freeze_crotch.py)."""
import json
import os

import numpy as np

from .common import CORNERS, Case, body, cubes

with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'm1_crotch.json'), encoding='utf-8') as fh:
    M1 = json.load(fh)['bodies']

SKIN, SHORTS = 1, 5                  # palette groups
BETWEEN = [('M', 175, 2, 2), ('F', 175, 2, 2), ('M', 175, 3, 1), ('F', 175, 1, 3), ('M', 160, 4, 4), ('F', 160, 0, 0), ('F', 160, 4, 2),
           ('M', 190, 0, 4), ('M', 190, 2, 0), ('F', 190, 4, 4), ('F', 150, 2, 2), ('M', 200, 4, 0)]
ALL = CORNERS + BETWEEN
LEG_PARTS = ('trunk', 'thigh_L', 'thigh_R')


def method_1(spec):
    return M1['%s%d%d' % (spec[0], spec[3], spec[2])]      # method 1 body code: sex, fat, muscle


def parts(b):
    return np.concatenate([b['parts'][n]['cubes'] for n in LEG_PARTS]), np.concatenate([b['parts'][n]['codes'] for n in LEG_PARTS])


def crotch_row(b):
    """the lowest row (cubes above the floor) of the legs and the trunk in which a cube is on the middle line: under it the two legs are apart"""
    c, _ = parts(b)
    return int(c[np.isin(c[:, 0], (-1, 0)), 2].min()) + 142


def hem_row(b):
    """the lowest row with shorts"""
    c, k = parts(b)
    return int(c[k[:, 0] == SHORTS][:, 2].min()) + 142


def joined_skin(b):
    """the rows under the belt in which bare skin is on the middle line (it joins the legs)"""
    c, k = parts(b)
    mid = np.isin(c[:, 0], (-1, 0)) & (c[:, 2] + 142 < b['joints']['j_belt'][2] + 142)
    return sorted(set((c[mid & (k[:, 0] == SKIN)][:, 2] + 142).tolist()))


def rank(b, x, row):
    """the column (tone) of the front cube of the legs and trunk at column x in the row, and its group"""
    c, k = parts(b)
    on = (c[:, 0] == x) & (c[:, 2] + 142 == row)
    if not on.any():
        return None, None
    i = np.flatnonzero(on)[np.argmin(c[on][:, 1])]
    return int(k[i, 1]), int(k[i, 0])


def front_row(b, row, group):
    """the tones of the front cubes of the legs (x <= -2) in the row, when they are of the group"""
    c, k = parts(b)
    on = (c[:, 2] + 142 == row) & (c[:, 0] <= -2)
    out = []
    for x in np.unique(c[on][:, 0]):
        sel = on & (c[:, 0] == x)
        i = np.flatnonzero(sel)[np.argmin(c[sel][:, 1])]
        if k[i, 0] == group:
            out.append(int(k[i, 1]))
    return out


class Crotch(Case):
    def test_the_crotch_row_is_method_1s_on_the_8_corners(self):
        for spec in CORNERS:
            self.spec = spec
            b, want = body(*spec), method_1(spec)['crotch']
            self.assertLessEqual(abs(crotch_row(b) - want), 1, 'crotch row %d, method 1 has %d' % (crotch_row(b), want))
        self.spec = None

    def test_the_crotch_is_one_row_over_the_lower_hem_of_the_shorts_on_every_body(self):
        for b in self.each(ALL):
            self.assertEqual(crotch_row(b), hem_row(b) + 1)

    def test_no_bare_skin_joins_the_legs(self):
        for b in self.each(ALL):
            self.assertEqual(joined_skin(b), [], 'rows of skin between the legs')

    def test_the_shorts_cover_the_middle_line_at_the_crotch(self):
        for b in self.each(ALL):
            row = crotch_row(b)
            c, k = parts(b)
            on = np.isin(c[:, 0], (-1, 0)) & (c[:, 2] + 142 == row)
            self.assertTrue(on.any())
            self.assertTrue((k[on][:, 0] == SHORTS).all(), 'the crotch row is shorts')

    def test_the_lower_hem_and_the_seam_are_method_1s_on_the_8_corners(self):
        for spec in CORNERS:
            self.spec = spec
            b, m = body(*spec), method_1(spec)
            hem = front_row(b, hem_row(b), SHORTS)
            self.assertGreaterEqual(np.mean(np.array(hem) == 0), 0.9, 'the lower hem is the darkest tone of the shorts')
            shadow = front_row(b, hem_row(b) - 1, SKIN)
            self.assertGreaterEqual(np.mean(np.array(shadow) == 0), 0.9, 'the skin under the hem is dark')
            row = crotch_row(b)
            for i in (0, 1):
                self.assertEqual([rank(b, x, row + i)[0] for x in (-1, 0)], m['crotch_pair'][i], 'the dark rows at the crotch')
            self.assertEqual([rank(b, -1, row + 2 + i)[0] for i in range(len(m['seam']))], m['seam'], 'the seam')
        self.spec = None

    def test_every_body_has_the_seam_and_the_hem(self):
        for b in self.each(ALL):
            row = crotch_row(b)
            self.assertEqual([rank(b, x, row)[0] for x in (-1, 0)], [0, 0])
            seam = [rank(b, x, row + 2)[0] for x in (-1, 0)]
            self.assertEqual(seam, [1, 1])
            self.assertGreaterEqual(np.mean(np.array(front_row(b, hem_row(b), SHORTS)) == 0), 0.9)
