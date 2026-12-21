"""Rule 14, the side and the front of the head: the ear and the hair line are at method 1's place (within 1 cube) in the side view, and the hair strands
and the nose in the front view, for both sexes; the visor, the mouth and the cheeks do not change.

m1_head_side.json: the cubes of the ear (code (0, 0)) and of the hair on the side of method 1's head under the visor, [row under the top, y]
(made by ../measure/make_head.py). head_front.json: the colour codes of the front view of the face (not the 2 outer columns of each row), as the
rule built them before the side was painted (15 December 2026), without the hair rows and the nose (they are drawn later)."""
import json
import os

import numpy as np

from .common import Case, body

HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'm1_head_side.json'), encoding='utf-8') as fh:
    M1 = json.load(fh)
FRONT_BODIES = [('M', 175, 4, 0), ('F', 175, 4, 0), ('F', 175, 4, 4), ('M', 175, 4, 4)]
SIDE_BODIES = FRONT_BODIES + [('F', 190, 0, 0), ('M', 175, 0, 4), ('F', 175, 0, 4)]      # method 1's heads are at 175 cm and taller; a body under 175 cm is the 175 cm body made smaller (rules/smaller.py)
NEAR = 1
HEAD_ROWS = {'M': 24, 'F': 22}


def head(b):
    h = b['parts']['head']
    c = h['cubes']
    keep = c[:, 2] > c[:, 2].max() - HEAD_ROWS[b['sex']]
    return c[keep], h['codes'][keep], int(c[:, 2].max())


def side(b):
    """{(rows under the top, y): (group, column)}: the cube with the largest x of each cell of the side view"""
    c, code, top = head(b)
    seen = {}
    for p, k in zip(c, code):
        key = (top - int(p[2]), int(p[1]))
        if key not in seen or p[0] > seen[key][0]:
            seen[key] = (int(p[0]), (int(k[0]), int(k[1])))
    return {k: v[1] for k, v in seen.items()}


def front_codes(b):
    """{(rows under the top, x): (group, column)}: the most forward cube of each cell of the front view"""
    c, code, top = head(b)
    seen = {}
    for p, k in zip(c, code):
        key = (top - int(p[2]), int(p[0]))
        if key not in seen or p[1] < seen[key][0]:
            seen[key] = (int(p[1]), (int(k[0]), int(k[1])))
    return {k: v[1] for k, v in seen.items()}


def front(b):
    """{(x, rows under the top): (group, column)}: the most forward cube of each cell of the front view, without the 2 outer columns of the row"""
    c, code, top = head(b)
    seen, ends = {}, {}
    for p, k in zip(c, code):
        key = (int(p[0]), top - int(p[2]))
        if key not in seen or p[1] < seen[key][0]:
            seen[key] = (int(p[1]), (int(k[0]), int(k[1])))
        lo, hi = ends.get(key[1], (99, -99))
        ends[key[1]] = (min(lo, key[0]), max(hi, key[0]))
    return {'%d,%d' % k: list(v[1]) for k, v in seen.items() if ends[k[1]][0] + 2 <= k[0] <= ends[k[1]][1] - 2}


def undrawn(cells, sex):
    """the cells of a front() without the hair rows and the nose: they are drawn later"""
    v1 = M1[sex]['v1']
    out = {}
    for key, v in cells.items():
        x, d = (int(n) for n in key.split(','))
        if not (d <= v1 - 4 or (v1 < d <= v1 + 5 and -3 <= x <= 3)):
            out[key] = v
    return out


def near(cell, cells):
    return any(abs(cell[0] - d) <= NEAR and abs(cell[1] - y) <= NEAR for d, y in cells)


class HeadSide(Case):
    def test_the_ear_is_at_method_1s_place(self):
        for spec in SIDE_BODIES:
            b = body(*spec)
            m1 = [tuple(c) for c in M1[spec[0]]['ear']]
            got = [k for k, v in side(b).items() if v == (0, 0) and k[0] > M1[spec[0]]['v1']]
            with self.subTest(body=spec):
                self.assertTrue(got, 'no ear')
                for cell in m1:
                    self.assertTrue(near(cell, got), 'method 1 has an ear cube at %s' % (cell,))
                for cell in got:
                    self.assertTrue(near(cell, m1), 'an ear cube at %s, method 1 has none near it' % (cell,))

    def test_the_hair_line_is_at_method_1s_place(self):
        for spec in SIDE_BODIES:
            b = body(*spec)
            m1 = [tuple(c) for c in M1[spec[0]]['hair']]
            got = [k for k, v in side(b).items() if v[0] == 2 and k[0] > M1[spec[0]]['v1']]
            with self.subTest(body=spec):
                for cell in m1:
                    self.assertTrue(near(cell, got), 'method 1 has hair at %s' % (cell,))
                for cell in got:
                    self.assertTrue(near(cell, m1), 'hair at %s, method 1 has none near it' % (cell,))

    def test_the_hair_strands_and_the_nose_are_at_method_1s_place(self):
        for spec in [('M', 175, 4, 0), ('M', 200, 0, 0), ('M', 190, 4, 0), ('F', 175, 0, 0), ('F', 175, 4, 0), ('F', 200, 0, 0)]:
            m, v1 = M1[spec[0]], M1[spec[0]]['v1']
            f = front_codes(body(*spec))
            got_s = [(d, x) for (d, x), c in f.items() if d <= v1 - 4 and c[0] == 2 and c[1] in (0, 1, 3)]
            got_n = [(d, x) for (d, x), c in f.items() if v1 < d <= v1 + 5 and c in ((1, 0), (1, 1)) and abs(x) <= 3]
            with self.subTest(body=spec):
                for name, want, got in (('strand', m['strands'], got_s), ('nose', m['nose'], got_n)):
                    self.assertTrue(got, 'no %s' % name)
                    for cell in want:
                        self.assertTrue(near(cell, got), 'method 1 has a %s cube at %s' % (name, cell))
                    for cell in got:
                        self.assertTrue(near(cell, [tuple(c) for c in want]), 'a %s cube at %s, method 1 has none near it' % (name, cell))

    def test_the_front_view_of_the_face_does_not_change(self):
        with open(os.path.join(HERE, 'head_front.json'), encoding='utf-8') as fh:
            before = json.load(fh)
        for spec in FRONT_BODIES:
            with self.subTest(body=spec):
                self.assertEqual(undrawn(front(body(*spec)), spec[0]), undrawn(before['%s%d%d' % (spec[0], spec[3], spec[2])], spec[0]))
