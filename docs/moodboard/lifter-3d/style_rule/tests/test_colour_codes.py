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

    def test_shirt_over_the_belt_shorts_over_the_hips_skin_on_the_arms(self):
        for b in self.each():
            for name in ('upper_arm_L', 'forearm_L', 'fist_L'):
                self.assertTrue((b['parts'][name]['codes'] == (1, 2)).all(), name)
            t = b['parts']['trunk']
            z = t['cubes'][:, 2] + 0.5
            self.assertTrue((t['codes'][z >= b['joints']['j_belt'][2]] == (4, 2)).all())
            self.assertTrue((t['codes'][(z >= b['joints']['hip_L'][2]) & (z < b['joints']['j_belt'][2])] == (5, 2)).all())
