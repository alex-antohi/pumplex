"""heights/CHECKLIST.md: every part of a body under 175 cm is the part of the 175 cm body made smaller, on all 50 bodies at 150 and 162.5 cm."""
from .common import Case, body
from .heights_checks import FIFTY
from .overlay_check import failures

# accepted on 21 December 2026 (1.1 to 1.6 cubes: the small cube takes the part with the largest share, so the cut between two parts moves): anything new or gone fails
KNOWN = {'M23 150 fist_L depth', 'M23 150 fist_R depth', 'F32 150 forearm_L width', 'F32 150 forearm_R width', 'F21 162.5 upper_arm_L depth', 'F21 162.5 upper_arm_R depth'}


class Overlay(Case):
    def test_every_part_is_the_175_part_made_smaller(self):
        bad = set()
        for sex, muscle, fat in FIFTY:
            for h in (150, 162.5):
                for row in failures(body(sex, h, muscle, fat), body(sex, 175, muscle, fat)):
                    print('%s%d%d %s %s %s is %s, wanted %s' % ((sex, fat, muscle, h) + row), flush=True)
                    bad.add('%s%d%d %s %s %s' % ((sex, fat, muscle, h) + row[:2]))
        self.assertEqual((sorted(bad - KNOWN), sorted(KNOWN - bad)), ([], []), 'new rows, known rows that are gone')
