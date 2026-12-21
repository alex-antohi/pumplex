"""Rule 22: the calf. The lower leg has method 1's front and back edge in the side view (a round calf under a narrower knee); the front view stays straight.
tests/m1_calf.json: method 1's side picture edges of the 8 corners, rows 21 to 40 (../measure/freeze_calf.py). tests/shin_widths.json: the width of every shin
row of the build before this rule (15 December 2026)."""
import json
import os

import numpy as np

from .common import BODIES, CORNERS, Case, body, rows

HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'm1_calf.json'), encoding='utf-8') as fh:
    M1 = json.load(fh)
with open(os.path.join(HERE, 'shin_widths.json'), encoding='utf-8') as fh:
    BEFORE = json.load(fh)['widths']

LIMIT = 2                                           # cubes (26 mm)
ALL = BODIES + [c for c in CORNERS if c not in BODIES]
BETWEEN = ALL + [('M', 160, 2, 2), ('F', 160, 3, 1), ('F', 190, 1, 3), ('M', 150, 4, 2), ('M', 200, 1, 1), ('F', 185, 2, 4)]
FIRST, LAST = 21, 36                                # method 1's rows of the shin that the picture shows: the top of the boot to just under the knee


def edges(b, side='L'):
    """{row z: (front reach, back reach)} of the shin cubes"""
    c = b['parts']['shin_' + side]['cubes']
    return {int(z): (-int(c[c[:, 2] == z][:, 1].min()), int(c[c[:, 2] == z][:, 1].max()) + 1) for z in np.unique(c[:, 2])}


def at_method_1(b, h):
    """the shin row of the finished body at method 1's height h, placed between the ankle and the knee joint"""
    J = b['joints']
    return int(np.floor(np.interp(h, [18.5, 37.5], [J['ankle_L'][2] + 142, J['knee_L'][2] + 142]))) - 142


class Calf(Case):
    def test_the_front_and_back_edge_of_the_shin_are_method_1s_on_the_8_corners(self):
        for spec in CORNERS:
            self.spec = spec
            b, e = body(*spec), None
            e = edges(b)
            m = M1['picture']['%s%d%d' % (spec[0], spec[3], spec[2])]      # method 1 body code: sex, fat, muscle
            for h in range(FIRST, LAST + 1):
                row = at_method_1(b, h)
                if row not in e:
                    continue
                i = M1['heights'].index(h)
                for k, name in enumerate(('front', 'back')):
                    with self.subTest(body=spec, height=h, edge=name):
                        self.assertLessEqual(abs(e[row][k] - m[name][i]), LIMIT, 'edge %d, method 1 has %d' % (e[row][k], m[name][i]))
        self.spec = None

    def test_the_strong_and_fat_bodies_have_a_round_calf(self):
        """the back of the shin is at least 2 cubes deeper at the calf than at the ankle, and on the lean strong bodies than under the knee too
        (method 1's fat bodies have a knee as deep as the calf)"""
        for spec in (('M', 175, 4, 0), ('M', 175, 4, 4), ('F', 175, 4, 0), ('F', 175, 4, 4)):
            self.spec = spec
            e = edges(body(*spec))
            back = [e[z][1] for z in sorted(e)]
            self.assertGreaterEqual(max(back), back[0] + 2, 'calf against the ankle')
            if spec[3] == 0:
                self.assertGreaterEqual(max(back), back[-1] + 2, 'calf against the knee')
        self.spec = None

    def test_the_calf_is_smooth_and_joins_the_knee(self):
        for b in self.each(BETWEEN):
            if b['height_cm'] < 175:      # under 175 cm: the 175 cm body made smaller (test_overlay.py)
                continue
            for side in 'LR':
                e = edges(b, side)
                zs = sorted(e)
                for k in (0, 1):
                    series = np.array([e[z][k] for z in zs])
                    self.assertLessEqual(np.abs(np.diff(series)).max(), 2, 'a step')
                    self.assertLessEqual(np.abs(np.diff(series, 2)).max(), 3, 'a tooth')
                    thigh = b['parts']['thigh_' + side]['cubes']
                    low = thigh[thigh[:, 2] == thigh[:, 2].min()][:, 1]
                    knee = (-int(low.min()), int(low.max()) + 1)[k]
                    self.assertLessEqual(abs(series[-1] - knee), 2, 'the knee')

    def test_the_front_view_is_as_before(self):
        """the width of every shin row is that of the build before this rule (the women: narrower by rule 24)"""
        for spec in [s for s in ALL if s[1] >= 175]:        # the build before this rule had no body under 175 cm made smaller (ticket 10)
            self.spec = spec
            b = body(*spec)
            for side in 'LR':
                now = {str(z): w[0] for z, w in rows(b['parts']['shin_' + side]['cubes']).items()}
                before = BEFORE['%s,%d,%d,%d' % spec][side]
                if spec[0] == 'M':          # rule 27 makes the edges even and opens the gap between the legs: up to 2 cubes
                    for z, w in before.items():
                        self.assertLessEqual(abs(now[z] - w), 2)
                else:           # rule 24: the women's lower body is narrower by 8 to 15 percent (less at the ankle); a row is not wider than before
                    for z, w in before.items():
                        self.assertLessEqual(now[z], w + 2)
                        self.assertGreaterEqual(now[z], 0.85 * w - 3)
        self.spec = None
