"""Ticket 10, owner 21 December 2026: the arm under 175 cm is the 175 cm arm made smaller: the same hang angle, the fist at the same share of the way out."""
import numpy as np

from style_rule.render import turn

from .common import Case, body


def fist_out(b):
    """cubes between the shoulder joint and the middle of the fist, in the turned pose"""
    t = turn.posed(b)
    return abs(float(t['parts']['fist_L']['cubes'][:, 0].mean()) + 0.5 - t['joints']['shoulder_L'][0])


class SmallArm(Case):
    def test_the_small_arm_hangs_as_the_175_arm(self):
        for sex, muscle, fat in (('M', 0, 0), ('M', 4, 0), ('M', 4, 4), ('F', 0, 0), ('F', 2, 2)):
            for h in (150, 162.5):
                with self.subTest(body=(sex, h, muscle, fat)):
                    small, big = body(sex, h, muscle, fat), body(sex, 175, muscle, fat)
                    self.assertEqual(small['rest_abduction_deg'], big['rest_abduction_deg'])
                    self.assertLessEqual(abs(fist_out(small) - fist_out(big) * h / 175.0), 1.5)
                    z = small['parts']['fist_L']['cubes'][:, 2]
                    self.assertLessEqual(abs(np.ptp(z) - np.ptp(big['parts']['fist_L']['cubes'][:, 2]) * h / 175.0), 1.5)
