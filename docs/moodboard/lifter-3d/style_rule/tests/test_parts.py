import numpy as np
from scipy.ndimage import label

from .common import Case

NAMES = {'trunk', 'head'} | {n + s for n in ('upper_arm', 'forearm', 'thigh', 'shin', 'fist', 'boot') for s in ('_L', '_R')}


class Parts(Case):
    def test_the_body_has_all_its_parts(self):
        for b in self.each():
            self.assertEqual(set(b['parts']), NAMES)

    def test_every_part_is_one_connected_piece(self):
        for b in self.each():
            for name, part in b['parts'].items():
                c = part['cubes'] - part['cubes'].min(0)
                grid = np.zeros(c.max(0) + 1, bool)
                grid[tuple(c.T)] = True
                self.assertEqual(label(grid)[1], 1, name)

    def test_no_cube_is_in_two_parts(self):
        for b in self.each():
            all_ = np.concatenate([p['cubes'] for p in b['parts'].values()])
            self.assertEqual(len(all_), len(np.unique(all_, axis=0)))
