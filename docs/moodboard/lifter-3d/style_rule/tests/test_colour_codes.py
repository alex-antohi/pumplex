import os

import numpy as np
from PIL import Image

from .common import LIFTER, Case

PALETTE = os.path.join(LIFTER, '..', '..', '..', 'assets', 'body', 'lifter', 'palette.png')
# palette.png: row 0 fixed, then 5 skins, 3 hair rows each ...; a group's columns are the filled ones of its first row
FIRST_ROW = {0: 0, 1: 1, 2: 6}


def valid_codes():
    a = np.array(Image.open(PALETTE).convert('RGBA'))
    out = {(g, c) for g, row in FIRST_ROW.items() for c in range(a.shape[1]) if a[row, c, 3]}
    clothes = a[-4 * 4:]        # the last 16 rows: top, bottom, shoes, trim x 4 outfits
    out |= {(g, c) for g in (4, 5, 6) for c in range(a.shape[1]) if clothes[(g - 4) * 4, c, 3]}
    return out


class ColourCodes(Case):
    def test_every_cube_has_a_valid_code(self):
        valid = valid_codes()
        for b in self.each():
            for name, part in b['parts'].items():
                self.assertEqual(len(part['codes']), len(part['cubes']))
                used = {tuple(int(v) for v in c) for c in np.unique(part['codes'], axis=0)}
                self.assertFalse(used - valid, name)

    def test_shirt_over_the_belt_shorts_between_the_hems_skin_on_the_arms(self):
        for b in self.each():
            codes = b['parts']['upper_arm_L']['codes']          # plain skin, but for the thin lines of rule 9
            self.assertTrue((codes[:, 0] == 1).all())
            self.assertGreater((codes[:, 1] == 2).mean(), 0.95)
            for name in ('forearm_L', 'fist_L'):              # method 1's skin tones (rule 11): the plain skin is the large part
                codes = b['parts'][name]['codes']
                self.assertTrue(((codes[:, 0] == 1) | (codes == (0, 0)).all(1)).all(), name)
                self.assertGreater((codes[:, 1] == 2).mean(), 0.6, name)
            t = b['parts']['trunk']
            z = t['cubes'][:, 2] + 0.5
            shirt, shorts = t['codes'][z >= b['joints']['j_belt'][2]], t['codes'][(z >= b['joints']['hip_L'][2] + 3) & (z < b['joints']['j_belt'][2] - 1)]
            # detail lines (rule 18) use other columns of the same group; the plain colour stays the large part
            # (the shorts have a waistband of 3 light rows and a dark line, all round, so about a third is not plain)
            for codes, group, plain in ((shirt, 4, 0.9), (shorts, 5, 0.6)):
                self.assertTrue((codes[:, 0] == group).all())
                self.assertGreater((codes[:, 1] == 2).mean(), plain)
