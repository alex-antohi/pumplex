"""No spikes on a turned body (17 December 2026; owner: "the m44 and f44 hasve some spikes when turned at 45 degreee angle"): at 15 to 75 degrees, both ways, no row of
the trunk, head, thighs or shins sticks out 2 cubes or more over the rows above and below (turned_outline.py). The bodies of commit a4d4562d fail it: 31 of 50."""
import unittest

import numpy as np

from .common import Case, body
from .test_hem_cover import without_hem
from .test_leg_relief import without_corners
from .turned_outline import ANGLES, PARTS, bumps

ALL50 = [(s, 175, m, f) for s in 'MF' for f in range(5) for m in range(5)]
LOWER = ('trunk', 'thigh_L', 'thigh_R', 'shin_L', 'shin_R')


class TurnedOutline(Case):
    def test_no_row_sticks_out_when_the_body_is_turned(self):
        for spec in ALL50:
            self.spec = spec
            b = body(*spec)
            for part in PARTS:
                found = [(row, deg, side, high, by) for deg in ANGLES for row, side, high, by in bumps(b['parts'][part]['cubes'], deg)]
                self.assertEqual(found, [], '%s: (row, angle, side, rows high, cubes out)' % part)
        self.spec = None

    def test_no_small_point_on_the_head_or_on_the_joined_lower_body(self):
        """not even a 1-cube corner (0.7 cubes at 45 degrees): the head, and trunk, thighs and shins as one body (the shorts hem at the back is where they meet)"""
        for spec in ALL50:
            self.spec = spec
            b = body(*spec)
            for name, parts in (('head', ('head',)), ('lower body', LOWER)):
                cubes = np.concatenate([b['parts'][p]['cubes'] for p in parts])
                found = [(row, deg, side, high, by) for deg in ANGLES for row, side, high, by in bumps(cubes, deg, 0.5)]
                self.assertEqual(found, [], '%s: (row, angle, side, rows high, cubes out)' % name)
        self.spec = None


CORNERS = [(s, 175, m, f) for s in 'MF' for m in (0, 4) for f in (0, 4)]
TRIMMED = ('trunk', 'head', 'thigh_L', 'thigh_R', 'shin_L', 'shin_R')


def middles(cubes):
    """{(across axis, row, place, side): depth} of the middle third of the four faces of each row"""
    out = {}
    for z in np.unique(cubes[:, 2]):
        r = cubes[cubes[:, 2] == z]
        for axis in (0, 1):
            lo, hi = r[:, 1 - axis].min(), r[:, 1 - axis].max()
            cut = (hi - lo + 1) / 3.0
            for a in range(int(np.ceil(lo + cut)), int(np.floor(hi - cut)) + 1):
                line = r[r[:, 1 - axis] == a, axis]
                if len(line):
                    out[(axis, int(z), a, 0)], out[(axis, int(z), a, 1)] = int(line.min()), int(line.max())
    return out


class TrimTakesOnlyCorners(Case):
    """the leg relief test builds without the trim, so the trim is checked here: it cannot flatten or carve a face"""

    def test_every_trimmed_cube_was_a_corner_of_its_row(self):
        for spec in CORNERS:
            self.spec = spec
            now, raw = body(*spec), without_corners(*spec)
            for part in TRIMMED:
                have = {tuple(c) for c in raw['parts'][part]['cubes'].tolist()}
                gone = have - {tuple(c) for c in now['parts'][part]['cubes'].tolist()}
                while gone:      # peel: take what is open to one side AND to the front or back
                    take = {(x, y, z) for x, y, z in gone if ((x - 1, y, z) not in have or (x + 1, y, z) not in have)
                            and ((x, y - 1, z) not in have or (x, y + 1, z) not in have)}
                    if not take:
                        break
                    have, gone = have - take, gone - take
                self.assertEqual(sorted(gone), [], '%s: cubes taken from a face, not from a corner' % part)
        self.spec = None

    def test_the_faces_of_a_thigh_without_muscle_do_not_move(self):
        for sex in 'MF':
            self.spec = (sex, 175, 0, 0)
            now, raw = without_hem(*self.spec), without_corners(*self.spec)      # both without the hem rule: the butt it shapes is checked in test_hem_cover
            for part in ('thigh_L', 'thigh_R'):
                a, b = middles(raw['parts'][part]['cubes']), middles(now['parts'][part]['cubes'])
                self.assertEqual([k for k in a if k in b and a[k] != b[k]], [], part)
        self.spec = None


if __name__ == '__main__':
    unittest.main()
