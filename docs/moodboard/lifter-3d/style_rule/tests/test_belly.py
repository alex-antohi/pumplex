"""Rule 28: between the corners the trunk gets wider and deeper step by step with fat, with no jump, on every muscle and fat number."""
import numpy as np

from .common import Case

ROWS = (74, 80, 86)         # method 1's rows of the belly and the ribs
NOISE = 2                   # cubes: both edges are whole cubes
JUMP = {'width': 12, 'front': 5}       # cubes per step of fat (a lean man at row 80: 30, then 38)


def sizes(b):
    c = b['parts']['trunk']['cubes']
    out = []
    for h in ROWS:
        row = c[c[:, 2] == h - 142]
        out.append((int(np.ptp(row[:, 0])) + 1, int(-row[:, 1].min())))
    return np.array(out)


class Belly(Case):
    def test_more_fat_gives_a_bigger_belly_in_even_steps(self):
        for sex in 'MF':
            for muscle in range(5):
                got = [sizes(b) for b in self.each([(sex, 175, muscle, fat) for fat in range(5)])]
                for fat, (a, b) in enumerate(zip(got, got[1:])):
                    with self.subTest(sex=sex, muscle=muscle, fat=fat + 1):
                        step = b - a
                        self.assertGreaterEqual(step.min(), -NOISE if fat else 0)
                        self.assertLessEqual(step[:, 0].max(), JUMP['width'])
                        self.assertLessEqual(step[:, 1].max(), JUMP['front'])
                self.assertTrue((got[4] > got[0]).all(), (sex, muscle))

    def test_fat_2_has_more_than_half_of_the_belly(self):
        """at the waist (row 80) of every muscle number, as method 1's F22 (67 percent); women only: men have a straight line (owner, 16 December 2026)"""
        for sex in 'F':
            for muscle in range(5):
                lean, middle, fat = [sizes(b)[1, 0] for b in self.each([(sex, 175, muscle, f) for f in (0, 2, 4)])]
                self.assertGreater((middle - lean) / (fat - lean), 0.5, (sex, muscle))
