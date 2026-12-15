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

    def test_no_cube_is_in_two_parts_except_the_arm_in_the_hip(self):
        """method 1's forearm and fist overlap the hip in the straight pose (rule 11); the arm turns out by rest_abduction_deg and then touches nothing
        (tests/test_arms.py). No other cube is in two parts."""
        for b in self.each():
            arm = {n: {tuple(c) for c in b['parts'][n]['cubes']} for n in b['parts'] if n.startswith(('upper_arm', 'forearm', 'fist'))}
            others = [tuple(c) for n, p in b['parts'].items() if n not in arm for c in p['cubes']]
            self.assertEqual(len(others), len(set(others)))
            twice = [c for n in arm for c in arm[n]] + others
            seen = {}
            for c in twice:
                seen[c] = seen.get(c, 0) + 1
            for n, cs in arm.items():
                self.assertEqual(len(cs), len(b['parts'][n]['cubes']), n)
            fist_fore = [c for c, k in seen.items() if k > 1 and c not in set(others)]
            self.assertEqual(fist_fore, [])             # the forearm and the fist share no cube
