"""What the tests share: the bodies (built once, through the entry only) and ways to read a finished body."""
import functools
import os
import sys
import unittest

import numpy as np

LIFTER = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, LIFTER)
from style_rule import build as _build      # noqa: E402

# (sex, height cm, muscle, fat)
M40 = ('M', 175, 4, 0)          # the eye test's codes: sex, muscle, fat
M00 = ('M', 175, 0, 0)
F00 = ('F', 175, 0, 0)
F44 = ('F', 175, 4, 4)
FOUR = [M40, M00, F00, F44]
BODIES = FOUR + [('M', 160, 4, 0), ('M', 190, 4, 0), ('F', 160, 0, 0), ('F', 190, 0, 0), ('M', 175, 4, 4), ('F', 175, 4, 0),
                 ('M', 175, 0, 4), ('F', 150, 2, 2), ('M', 200, 4, 4)]

body = functools.lru_cache(None)(_build)


def cubes(b, *names):
    return np.concatenate([b['parts'][n]['cubes'] for n in names])


def rows(c):
    """{z: (width in x, depth in y, number of cubes)} of the cubes c"""
    out = {}
    for z in np.unique(c[:, 2]):
        r = c[c[:, 2] == z]
        out[int(z)] = (int(np.ptp(r[:, 0])) + 1, int(np.ptp(r[:, 1])) + 1, len(r))
    return out


def row_at(c, z):
    """the row of cubes c that holds the height z"""
    r = rows(c)
    return r[min(r, key=lambda k: abs(k + 0.5 - z))]


class Case(unittest.TestCase):
    spec = None

    def each(self, bodies=BODIES):
        """the bodies one by one; a failure names the body"""
        for self.spec in bodies:
            yield body(*self.spec)
        self.spec = None

    def _formatMessage(self, msg, standard):
        return super()._formatMessage(msg, standard) + (' (body %s)' % (self.spec,) if self.spec else '')
