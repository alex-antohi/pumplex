"""The cloth lies over the leg (rules/hem_cover.py, 17 December 2026): seen turned from behind, at 15 to 75 degrees on both sides, no row of a thigh is further out
than the last row of the shorts on the trunk. A cube that the front or a side picture needs stays; the leftover is under 0.75 cube. The bodies of commit 97f44cf1
fail it (F44: 27.6 against 26.2 at 60 degrees)."""
import unittest

import numpy as np
from scipy.ndimage import label

from style_rule import build
from style_rule.rules import hem_cover

from .body_cache import variant
from .common import Case

ALL = [(s, h, m, f) for h in (150, 162.5, 175, 187.5, 200) for s in 'MF' for f in range(5) for m in range(5)]
ANGLES = [a for a in range(15, 180, 15) if a != 90]


def reach(cubes, deg):
    return float(((cubes[:, 0] + 0.5) * np.cos(np.radians(deg)) + (cubes[:, 1] + 0.5) * np.sin(np.radians(deg))).max())


@variant
def both_hem(sex, height_cm, muscle, fat):
    """one normal build that also keeps the thighs as they are just before the hem rule (it replaces the parts, it does not change their arrays)"""
    real, before = hem_cover.apply, {}

    def keep(parts):
        before.update({n: parts[n] for n in ('thigh_L', 'thigh_R')})
        real(parts)

    hem_cover.apply = keep
    try:
        return dict(build(sex, height_cm, muscle, fat), before_hem=before)
    finally:
        hem_cover.apply = real


def without_hem(*spec):
    """the body without the hem rule: the same build, with the thighs from before the rule"""
    b = both_hem(*spec)
    return dict(b, parts=dict(b['parts'], **b['before_hem']))


def cells(b, part):
    return {tuple(c) for c in b['parts'][part]['cubes'].tolist()}


class HemCover(Case):
    def test_no_thigh_row_is_further_out_than_the_shorts(self):
        for spec in ALL:
            self.spec = spec
            b = both_hem(*spec)
            t = b['parts']['trunk']['cubes']
            hem = t[t[:, 2] == t[:, 2].min()]
            thighs = np.concatenate([b['parts']['thigh_L']['cubes'], b['parts']['thigh_R']['cubes']])
            over = [(deg, round(reach(thighs, deg) - reach(hem, deg), 2)) for deg in ANGLES if reach(thighs, deg) - reach(hem, deg) >= 0.75]
            self.assertEqual(over, [], '(angle, cubes further out than the shorts)')
        self.spec = None

    def test_it_takes_only_back_cubes_under_the_shorts_and_each_thigh_stays_one_piece(self):
        for spec in ALL:
            self.spec = spec
            now, was = both_hem(*spec), without_hem(*spec)
            low = now['parts']['trunk']['cubes'][:, 2].min()
            for part in ('thigh_L', 'thigh_R'):
                have = cells(now, part)
                self.assertEqual(have - cells(was, part), set(), 'a cube added')
                self.assertEqual([c for c in cells(was, part) - have if c[1] < 0 or c[2] >= low], [], 'a cube taken from the front half or over the hem')
                c = now['parts'][part]['cubes']
                grid = np.zeros(c.max(0) - c.min(0) + 1, bool)
                grid[tuple((c - c.min(0)).T)] = True
                self.assertEqual(label(grid)[1], 1, '%s in pieces' % part)
        self.spec = None

    def test_the_back_face_of_a_thigh_without_muscle_moves_1_cube_at_most(self):
        """the middle third of the back face of each row; at the corners a line of sight can lose 2"""
        from .test_turned_outline import middles
        for sex in 'MF':
            self.spec = (sex, 175, 0, 0)
            now, was = both_hem(*self.spec), without_hem(*self.spec)
            for part in ('thigh_L', 'thigh_R'):
                a, b = middles(was['parts'][part]['cubes']), middles(now['parts'][part]['cubes'])
                self.assertEqual([(k, a[k], b[k]) for k in a if k in b and k[0] == 1 and k[3] == 1 and a[k] - b[k] > 1], [], part)
        self.spec = None


if __name__ == '__main__':
    unittest.main()
