"""Rule 14: the outline of the head and neck against method 1, on every row, front and side, on the 8 corner bodies.
The limit is LIMIT cubes on the width, the front reach and the back reach of each row (STYLE-RULE.md, rule 14).
Method 1's numbers are in m1_neck_outline.json (made by ../measure/make_head.py): {body code (sex, fat, muscle): {rows under the top: [width, front, back]}}."""
import json
import os

import numpy as np

from .common import Case, body

LIMIT = 2
HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'm1_neck_outline.json'), encoding='utf-8') as fh:
    M1 = json.load(fh)


class HeadOutline(Case):
    def test_the_head_and_neck_outline_is_within_the_limit_of_method_1_on_every_row(self):
        for code, rows in M1.items():
            sex, fat, muscle = code[0], int(code[1]), int(code[2])
            with self.subTest(body=code):
                c = body(sex, 175, muscle, fat)['parts']['head']['cubes']
                top = c[:, 2].max()
                for d, (width, front, back) in rows.items():
                    r = c[c[:, 2] == top - int(d)]
                    self.assertTrue(len(r), 'row %s is empty' % d)
                    got = (int(np.ptp(r[:, 0])) + 1, int(-r[:, 1].min()), int(r[:, 1].max()) + 1)
                    for what, g, m in zip(('width', 'front', 'back'), got, (width, front, back)):
                        self.assertLessEqual(abs(g - m), LIMIT, 'row %s %s: %d cubes, method 1 has %d' % (d, what, g, m))

    def test_the_neck_is_narrower_and_shallower_than_the_chin_row_above_it(self):
        for code, rows in M1.items():
            with self.subTest(body=code):
                c = body(code[0], 175, int(code[2]), int(code[1]))['parts']['head']['cubes']
                top = c[:, 2].max()
                n = len(rows)
                chin, neck = c[c[:, 2] == top - (n - 6)], c[c[:, 2] == top - (n - 3)]
                self.assertLess(np.ptp(neck[:, 0]), np.ptp(chin[:, 0]))
                self.assertGreater(neck[:, 1].min(), chin[:, 1].min())                   # the chin stands in front of the neck
