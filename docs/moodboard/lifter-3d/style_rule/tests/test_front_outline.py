"""Only the hard outline faults on all 50 bodies after the arms turn (rule 29, ticket 19); not the owner's taste. See front_outline.py."""
import unittest

from .common import body
from .front_outline import faults


class FrontOutline(unittest.TestCase):
    def test_all_50_bodies(self):
        for s in 'MF':
            for muscle in range(5):
                for fat in range(5):
                    with self.subTest(body='%s%d%d' % (s, fat, muscle)):
                        self.assertEqual([n for n, there in faults(body(s, 175, muscle, fat)).items() if there], [])


if __name__ == '__main__':
    unittest.main()
