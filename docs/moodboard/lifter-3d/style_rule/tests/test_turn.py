"""The picture step that turns the arms (render/turn.py): clean edges, the same arm."""
import unittest

import numpy as np

from .common import body
from style_rule.render import turn


def edge(c, side):
    return np.array([getattr(c[c[:, 2] == z][:, 0], side)() for z in np.unique(c[:, 2])])


class Turn(unittest.TestCase):
    def test_a_straight_bar_stays_straight(self):
        bar = np.array([(x, y, z) for x in range(8) for y in range(4) for z in range(-50, 0)])
        c, k = turn.even(*turn.turn(bar, np.zeros((len(bar), 3), int), (4, 0, 0), 12))
        for side in ('min', 'max'):
            steps = np.diff(edge(c, side))[8:-8]
            self.assertTrue((steps >= 0).all() and steps.sum() > 4, 'the edge of a turned bar goes one way only')
        self.assertLess(abs(len(c) / len(bar) - 1), .03)

    def test_the_arm_keeps_its_size_and_colours(self):
        for s, m, f in (('M', 4, 4), ('F', 0, 0)):
            b = body(s, 175, m, f)
            t = turn.posed(b)
            self.assertEqual(t['rest_abduction_deg'], 0)
            for n in ('upper_arm_L', 'forearm_R', 'fist_L'):
                old, new = b['parts'][n], t['parts'][n]
                self.assertEqual(len(new['cubes']), len(np.unique(new['cubes'], axis=0)), n)
                limit = .08 if n.startswith('upper') else .15                  # the forearm gives way to the straight inner line (rule 29)
                self.assertLess(abs(len(new['cubes']) / len(old['cubes']) - 1), limit, (s, m, f, n))
                self.assertLessEqual({tuple(q) for q in new['codes'].tolist()}, {tuple(q) for q in old['codes'].tolist()})

    def test_the_shoulder_line_never_goes_up_again(self):
        """owner marks of 15 December 2026 ("a little lumpy the shoulders" on M00 and F00, "a small spike in the shoulder" on M40): in the picture the top line of trunk
        and arm goes level or down from the neck outward, and the step takes away 2 rows at most"""
        for s, m, f in [(s, m, f) for s in 'MF' for m in (0, 4) for f in (0, 4)] + [('M', 2, 2), ('F', 2, 2)]:
            b = body(s, 175, m, f)
            t = turn.posed(b)
            trunk = t['parts']['trunk']['cubes']
            for side, sign in (('L', -1), ('R', 1)):
                arm = t['parts']['upper_arm_' + side]['cubes']
                c = np.vstack([trunk, arm])
                x = np.where(c[:, 0] < 0, -c[:, 0] - 1, c[:, 0]) * np.where((c[:, 0] >= 0) == (sign > 0), 1, -1)
                line = [c[x == i, 2].max() for i in range(8, x.max() + 1)]
                self.assertLessEqual(np.diff(line).max(), 0, (s, m, f, side, line))
                self.assertGreaterEqual(arm[:, 2].max(), b['parts']['upper_arm_' + side]['cubes'][:, 2].max() - 2, (s, m, f, side))


if __name__ == '__main__':
    unittest.main()
