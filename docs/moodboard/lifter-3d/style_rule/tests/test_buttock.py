"""Rule 19: the buttock. In the side view the back edge of the trunk and the thigh, from the thigh up to the belt, is method 1's on the 8 corner bodies.

m1_buttock.json: method 1's front and back edge (y) of each row, measured once (../measure/freeze_buttock.py). Method 1 body code = sex, fat, muscle."""
import json
import os

import numpy as np

from .common import CORNERS, HIP_PARTS, JOINTS_M1, Case, cubes

LIMIT = 2           # cubes (26 mm): the back edge of every row
FOLD_LIMIT = 2      # cubes: how far the back edge sticks out of the thigh, against method 1

with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'm1_buttock.json'), encoding='utf-8') as fh:
    M1 = json.load(fh)


def edges(b, h):
    """(front edge, back edge) of the trunk and the thighs of the finished body at method 1's height h, placed between the joints"""
    at = np.interp(h, [0] + [v for _, v in JOINTS_M1], [0] + [b['joints'][n][2] + 142 for n, _ in JOINTS_M1])
    c = cubes(b, *HIP_PARTS)
    c = c[c[:, 2] == int(np.floor(at)) - 142]
    return int(c[:, 1].min()), int(c[:, 1].max()) + 1


class Buttock(Case):
    def test_the_back_edge_matches_method_1(self):
        lo, hi = M1['heights']
        for b in self.each(CORNERS):
            want = M1['edges']['%s%d%d' % (b['sex'], b['fat'], b['muscle'])]
            for h in range(lo, hi + 1):
                with self.subTest(body=self.spec, height=h):
                    got = edges(b, h)[1]
                    self.assertLessEqual(abs(got - want[str(h)][1]), LIMIT, 'back edge %d, method 1 has %d' % (got, want[str(h)][1]))

    def test_the_buttock_sticks_out_of_the_thigh_like_method_1(self):
        """the fold: the back edge at the hips (row 61) is further back than at the upper thigh (row 52) by method 1's amount"""
        for b in self.each(CORNERS):
            want = M1['edges']['%s%d%d' % (b['sex'], b['fat'], b['muscle'])]
            got = edges(b, 61)[1] - edges(b, 52)[1]
            ref = want['61'][1] - want['52'][1]
            self.assertLessEqual(abs(got - ref), FOLD_LIMIT, 'the buttock is %d behind the thigh, method 1 has %d' % (got, ref))
