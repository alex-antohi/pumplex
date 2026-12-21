"""Rule 14, head and neck: the head is one big head for each sex; fat widens the face and thickens the neck; muscle thickens only the neck."""
import numpy as np

from .common import Case, body

HEAD_ROWS = {'M': 24, 'F': 22}      # rows of the head above the neck (the spec of method 1's heads)
UPPER_ROWS = {'M': 14, 'F': 12}     # hair and visor rows
HAIR, VISOR, SKIN = (2, 2), (0, 18), (1, 2)


def split(b):
    """(cubes, codes) of the head rows and of the neck rows of the head part, heights counted from the top"""
    head = b['parts']['head']
    c, code = head['cubes'], head['codes']
    top = c[:, 2].max()
    n = HEAD_ROWS[b['sex']]
    return c[c[:, 2] > top - n], code[c[:, 2] > top - n], c[c[:, 2] <= top - n], top


def widths(c):
    """{rows under the top: width in x}"""
    top = c[:, 2].max()
    return {int(top - z): int(np.ptp(c[c[:, 2] == z][:, 0])) + 1 for z in np.unique(c[:, 2])}


def shape(c, top):
    return {tuple(v) for v in c - (0, 0, top)}


class Head(Case):
    def test_muscle_does_not_change_the_head(self):
        for sex in 'MF':
            for fat in (0, 2, 4):
                with self.subTest(sex=sex, fat=fat):
                    a, b = split(body(sex, 175, 0, fat)), split(body(sex, 175, 4, fat))
                    chin = HEAD_ROWS[sex] - 2          # the two chin rows follow the neck (rule 14); the rest of the head does not
                    keep = lambda r: {t for t in shape(r[0], r[3]) if t[2] > -chin}      # noqa: E731
                    self.assertEqual(keep(a), keep(b))
                    self.assertEqual(max(widths(a[0]).values()), max(widths(b[0]).values()))

    def test_the_head_is_the_same_from_175_cm_up(self):
        for sex in 'MF':
            with self.subTest(sex=sex):
                heads = [split(body(sex, h, 2, 2)) for h in (175, 187.5, 200)]
                self.assertTrue(all(shape(h[0], h[3]) == shape(heads[0][0], heads[0][3]) for h in heads[1:]))

    def test_fat_widens_the_face(self):
        for sex in 'MF':
            with self.subTest(sex=sex):
                lean, fat = (widths(split(body(sex, 175, 2, f))[0]) for f in (0, 4))
                lower = range(UPPER_ROWS[sex] + 1, HEAD_ROWS[sex])
                self.assertGreater(max(fat[d] for d in lower), max(lean[d] for d in lower) * 1.1)     # the cheeks
                self.assertGreater(fat[HEAD_ROWS[sex] - 1], lean[HEAD_ROWS[sex] - 1])                 # the chin
                self.assertTrue(all(fat[d] >= lean[d] for d in lower))

    def test_fat_thickens_the_neck(self):
        for sex in 'MF':
            with self.subTest(sex=sex):
                lean, fat = (split(body(sex, 175, 0, f))[2] for f in (0, 4))
                self.assertGreater(np.ptp(fat[:, 0]), np.ptp(lean[:, 0]) * 1.2)
                self.assertGreater(np.ptp(fat[:, 1]), np.ptp(lean[:, 1]) * 1.2)

    def test_muscle_thickens_the_neck(self):
        for sex in 'MF':
            with self.subTest(sex=sex):
                lean, strong = (split(body(sex, 175, m, 0))[2] for m in (0, 4))
                self.assertGreater(np.ptp(strong[:, 0]), np.ptp(lean[:, 0]))

    def test_the_neck_is_narrower_than_the_head(self):
        for b in self.each():
            h, _, neck, _ = split(b)
            self.assertLess(np.ptp(neck[:, 0]), np.ptp(h[:, 0]))

    def test_the_head_keeps_the_method_1_look(self):
        for b in self.each():
            if b['height_cm'] < 175:      # under 175 cm: the 175 cm body made smaller (test_overlay.py)
                continue
            c, code, _, top = split(b)
            self.assertTrue((code[c[:, 2] == top] == HAIR).all())              # hair on top
            visor = (code == VISOR).all(1)
            self.assertGreaterEqual(len(np.unique(c[visor, 2])), 3)            # a visor band of 3 rows
            self.assertLess(c[visor, 1].min(), -8)                             # in front
            self.assertGreater(c[visor, 1].max(), 5)                           # and round the back
            below = c[:, 2] < c[visor, 2].min() - 2
            face = code[below & (c[:, 1] < -3)]
            self.assertTrue((face[:, 0] == 1).sum() > 0.95 * len(face))        # skin on the face under the visor; only the mouth and the blush (rule 18) are not skin
            self.assertGreater((face == SKIN).all(1).mean(), 0.8)
            self.assertGreaterEqual(max(widths(c).values()), 18)               # a big head
