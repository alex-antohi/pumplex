"""Rule 34 (ticket 10, 18 December 2026): no single-cube spike in the front, side and 45 degree silhouettes of the finished pose, on all 50 bodies at 150 and 162.5 cm.
A spike is a cube that touches only 1 other cube of its silhouette. The rule runs as the last step of build() and of turn.posed() (rules/no_spikes.py), so no rule before
it can make one. The bodies of 175 cm and taller are the approved ones, cube by cube: their spikes are listed in spikes_known_175.json (fist and boot tips at 45 degrees);
the test fails on a new or a missing one there. When SPIKE_FREE_BELOW is raised to 1000 that file must be empty."""
import json
import os
import unittest

from style_rule.render import turn
from style_rule.rules import no_spikes

from .common import Case, body

FIFTY = [(s, m, f) for s in 'MF' for m in range(5) for f in range(5)]
KNOWN_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'spikes_known_175.json')


def spikes_of(sex, height, muscle, fat):
    return [[d, x, z, list(n)] for d, x, z, n in no_spikes.find(turn.posed(body(sex, height, muscle, fat))['parts'])]


class NoSpikes(Case):
    def test_no_spike_under_175(self):
        for h in (150, 162.5):
            for s, m, f in FIFTY:
                self.spec = (s, h, m, f)
                self.assertEqual(spikes_of(s, h, m, f), [], '(view degrees, across, row, parts)')
        self.spec = None

    def test_the_spikes_of_the_approved_bodies_are_the_known_ones(self):
        with open(KNOWN_FILE, encoding='utf-8') as fh:
            known = json.load(fh)
        for s, m, f in FIFTY:
            self.spec = (s, 175, m, f)
            self.assertEqual(spikes_of(s, 175, m, f), known.get('%s%d%d' % (s, f, m), []))
        self.spec = None


if __name__ == '__main__':
    unittest.main()
