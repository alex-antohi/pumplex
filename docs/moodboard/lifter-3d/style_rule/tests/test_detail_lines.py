"""Rule 18: detail lines. The 8 corner bodies have method 1's lines (sternum, pec line, chest highlights, navel, abs, belly line; knee marks; visor, glints,
mouth and the line under the chin), stronger with muscle, weaker with fat. The lines change colour codes only, never the shape.

m1_detail.json: method 1's numbers, measured once (../measure/freeze_detail.py). Method 1 body code = sex, fat, muscle."""
import json
import os
from unittest import mock

import numpy as np

from style_rule import build
from .common import CORNERS, Case, body, variant

with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'm1_detail.json'), encoding='utf-8') as fh:
    M1 = json.load(fh)

TOL = 2         # rows: the lines of a body that is 0.5 % smaller than method 1 move less than this


def key(b):
    return '%s%d%d' % (b['sex'], b['fat'], b['muscle'])


def front(b, *parts):
    """{(x, z above the floor): (group, column)} of the most forward cube of each cell of the front view"""
    seen = {}
    for p in parts:
        for c, code in zip(b['parts'][p]['cubes'], b['parts'][p]['codes']):
            k = (int(c[0]), int(c[2]) + 142)
            if k not in seen or c[1] < seen[k][0]:
                seen[k] = (int(c[1]), (int(code[0]), int(code[1])))
    return {k: v[1] for k, v in seen.items()}


def low(f, x, z):
    c = f.get((x, z))
    return c is not None and c[0] in (4, 5) and c[1] <= 1


def pec_row(f):
    """the row from 90 to 100 with most dark cubes outside the middle, and how many"""
    rows = {z: sum(low(f, x, z) for x in range(-40, 40) if x < -2 or x > 1) for z in range(90, 101)}
    z = max(rows, key=lambda z: (rows[z], z))
    return z, rows[z]


def abs_rows(f, pec):
    return [z for z in range(pec - 2, pec - 17, -1) if sum(low(f, x, z) for x in range(-9, -2)) >= 5 and f.get((-3, z)) == (4, 0)]


def sternum_len(f, top):
    n, gap, z = 0, 0, top
    while z > 78 and gap <= 5:
        if low(f, -1, z) or low(f, 0, z):
            n, gap = top - z + 1, 0
        else:
            gap += 1
        z -= 1
    return n if n >= 2 else 0


def bust_shape(rows, hw):
    """{rows: {k: [|x| of the dark cubes of the side]}, hw} -> the lowest row of the chest line, the rows its first cube (|x| 3) is over it, the rise of its outer end
    (the highest row of the cubes beyond the flat part, in the next 9 rows) and how far out it reaches"""
    ks = range(93, 101)
    k0 = max(ks, key=lambda k: (sum(1 for x in rows.get(k, []) if 5 <= x <= hw - 3), -k))
    flat, end = set(rows.get(k0, [])), 5
    while end + 1 in flat and end + 1 <= hw - 3:      # (other rules draw cubes at the very edge of this row: the armhole line)
        end += 1
    inner = [k for k in range(k0, k0 + 3) if any(x == 3 for x in rows.get(k, []))]
    outer = [(k, x) for k in range(k0, k0 + 10) for x in rows.get(k, []) if x > end and x <= hw + 2]
    return dict(k0=k0, lift=(min(inner) - k0) if inner else 0, rise=max(k for k, _ in outer) - k0 if outer else 0, reach=max([x for _, x in outer] + [end]))


@variant
def without_lines(*spec):
    """the same build without the detail lines"""
    from style_rule.rules import detail_lines
    with mock.patch.object(detail_lines, 'apply', lambda ctx: None):
        return build(*spec)


@variant
def high_shorts(*spec):
    """the same build with the shorts up to the chest"""
    from style_rule.rules import clothes
    with mock.patch.object(clothes, 'hems', lambda ctx: (ctx.lm['belt'], ctx.lm['belt'] + 20)):
        return build(*spec)


class DetailLines(Case):
    def test_the_trunk_has_method_1s_lines(self):
        for b in self.each(CORNERS):
            m = M1['trunk'][key(b)]
            f = front(b, 'trunk')
            pec, n = pec_row(f)
            with self.subTest(body=self.spec):
                if m['pec_cover'] == 0:
                    xs = [x for (x, z) in f if z == pec]
                    inner = sum(low(f, x, pec) for x in range(min(xs) + 6, max(xs) - 5) if x < -2 or x > 1)      # the side line (all bodies) is on the outer cubes
                    self.assertLess(inner, 8, 'method 1 has no pec line')
                else:
                    self.assertLessEqual(abs(pec - m['pec_z']), TOL)
                    self.assertGreaterEqual(n, 0.5 * m['pec_cover'] * 2 * 20 - 3)      # the outer cubes of a woman's line are 1 to 2 rows up
                self.assertEqual(len(abs_rows(f, pec)), m['abs_n'])
                top = 104 if b['sex'] == 'M' else 103
                self.assertLessEqual(abs(sternum_len(f, top) - m['sternum_len']), 4)
                navel = [z for z in range(86, 78, -1) if f.get((-1, z)) == (4, 0) and f.get((0, z)) == (4, 0)]
                self.assertEqual(bool(navel), bool(m['navel_z']))
                if navel:
                    self.assertLessEqual(abs(min(navel) - m['navel_z']), TOL)
                # no painted light bars over the chest line (owner, 15 December 2026: light comes from the lighting)
                self.assertFalse(any(c[1] >= 3 for (x, z), c in f.items() if c[0] == 4 and pec < z <= pec + 4))
                belly = [z for z in range(pec - 17, pec - 22, -1) if sum(low(f, x, z) for x in range(-12, -2)) >= 4]      # the inner part of the fold is straight, the outer part curves down
                self.assertEqual(bool(belly), bool(m['belly_z']))

    def test_muscle_makes_the_lines_stronger(self):
        for sex in 'MF':
            lean, strong = (body(sex, 175, m, 0) for m in (0, 4))
            count = lambda b: sum(1 for c in front(b, 'trunk').values() if c[0] == 4 and c[1] != 2)
            with self.subTest(sex=sex):
                self.assertGreater(count(strong), 2 * count(lean))
                self.assertEqual(len(abs_rows(front(lean, 'trunk'), 97)), 0)
                self.assertGreaterEqual(len(abs_rows(front(strong, 'trunk'), 97)), 2)

    def test_the_lines_grow_step_by_step_with_muscle(self):
        counts = []
        for m in range(5):
            f = front(body('M', 175, m, 0), 'trunk')
            counts.append(sum(1 for c in f.values() if c[0] == 4 and c[1] != 2))
        self.assertLess(counts[0], 30)                    # a body with no muscle: only the lines every body has (side line, waistband line)
        self.assertTrue(counts[1] < counts[3] < counts[4] and counts[2] > counts[1], counts)      # more lines with more muscle (the steps are not all equal)

    def test_fat_hides_the_abs(self):
        for sex in 'MF':
            rows = [len(abs_rows(front(body(sex, 175, 4, fat), 'trunk'), 97)) for fat in range(5)]
            with self.subTest(sex=sex):
                self.assertEqual(rows, sorted(rows, reverse=True))
                self.assertEqual(rows[4], 0)

    def test_the_knees_have_dark_marks_on_every_body(self):
        for b in self.each(CORNERS):
            for side in ('L', 'R'):
                f = front(b, 'thigh_' + side, 'shin_' + side)
                knee = 38           # method 1's knee row
                dark = [(x, z) for (x, z), c in f.items() if c[0] == 1 and c[1] == 0 and knee - 1 <= z <= knee + 3]
                with self.subTest(body=self.spec, side=side):
                    self.assertGreaterEqual(len(dark), 6)
                    xs = [x for x, _ in dark]
                    leg = [x for (x, z) in f if z == knee + 1]
                    outer = min(leg) if side == 'L' else max(leg)
                    self.assertTrue(any(abs(x - outer) <= 1 for x in xs), 'a dark mark on the outer edge')

    def test_the_knee_patch_is_wider_on_lean_legs(self):
        count = lambda fat: sum(1 for c in front(body('M', 175, 0, fat), 'thigh_L', 'shin_L').values() if c == (1, 3))
        self.assertGreater(count(0), count(4))

    def test_on_the_arms_and_legs_only_the_detail_marks_have_another_tone(self):
        # shadows and light patches come from the render light, not from the codes (owner, 15 December 2026): the upper arm is plain skin but for its two lines; on the legs
        # only the knee marks and the dark skin row under the shorts hem are not plain
        for b in self.each(CORNERS):
            with self.subTest(body=self.spec):
                for side in 'LR':
                    c, codes = b['parts']['upper_arm_' + side]['cubes'], b['parts']['upper_arm_' + side]['codes']
                    z, elbow = c[:, 2] + 142, int(round(b['joints']['elbow_' + side][2] + 142))
                    line = (z >= elbow + 1) & (z <= elbow + 2)                      # the elbow crease (rule 9)
                    if b['muscle'] >= 2:
                        line |= (z >= 94) & (z <= 98)                               # the line under the shoulder cap
                    self.assertTrue((codes[:, 0] == 1).all() and (codes[~line, 1] == 2).all(), 'upper arm')
                    for part in ('thigh_', 'shin_'):
                        c, codes = b['parts'][part + side]['cubes'], b['parts'][part + side]['codes']
                        z = c[:, 2] + 142
                        odd = (codes[:, 0] == 1) & (codes[:, 1] != 2)
                        knee = (z >= 35) & (z <= 42)
                        hem = z >= 54 if part == 'thigh_' else np.zeros(len(z), bool)
                        self.assertEqual(int((odd & ~knee & ~hem).sum()), 0, part)

    def test_the_belly_fold_turns_up_at_its_outer_ends_as_in_method_1(self):
        # method 1's pictures (M40 M44 F40 F44): the line is lowest in the middle; its outer part curves up along the sides of the belly, 7 to 9 rows over the
        # middle, and it never goes down toward the side. The same on both sides.
        for b in self.each(CORNERS):
            m = M1['trunk'][key(b)]
            if not m['belly_z'] or m['belly_cover'] < 0.5:
                continue
            f = front(b, 'trunk')
            mid = m['belly_z']
            with self.subTest(body=self.spec):
                for side in (-1, 1):
                    xs = range(-2, -34, -1) if side < 0 else range(1, 33)
                    top = {x: max((z for z in range(mid - 2, mid + 12) if low(f, x, z)), default=None) for x in xs}
                    top = {x: z for x, z in top.items() if z is not None}
                    far = max(top, key=abs)
                    self.assertGreaterEqual(top[far] - mid, 6, 'the outer end is at least 6 rows over the middle')
                    self.assertLessEqual(top[far] - mid, 10)
                    ordered = [top[x] for x in sorted(top, key=abs)]
                    self.assertEqual(ordered, sorted(ordered), 'the line only goes up toward the side')

    def test_the_chest_line_is_method_1s_curve_under_each_breast(self):
        # method 1 (tests/m1_bust.json, its front codes): a woman's line has a gap in the middle, its first 2 cubes one row up, the lowest part over the breast and an
        # outer end that goes up steeply to the side of the trunk; a man's line is straight with a small rise at its end. Both sides are equal.
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'm1_bust.json'), encoding='utf-8') as fh:
            BUST = json.load(fh)
        for b in self.each([s for s in CORNERS if s[0] == 'F' or (s[3] == 0 and s[2] == 4) or (s[3] == 4 and s[2] == 4)]):
            ref = BUST[key(b)]
            f = front(b, 'trunk')
            xs = [x for (x, z) in f if z == 95]
            hw = (max(xs) - min(xs) + 1) / 2.0
            want = bust_shape({int(k): v for k, v in ref['rows'].items()}, ref['hw'])
            with self.subTest(body=self.spec):
                for side in (-1, 1):
                    rows = {k: sorted((-x if side < 0 else x + 1) for x in range(-40, 40) if low(f, x, k) and (x < -1 if side < 0 else x > 0)) for k in range(93, 107)}
                    got = bust_shape(rows, hw)
                    self.assertLessEqual(abs(got['k0'] - want['k0']), 2, 'the lowest row')
                    self.assertEqual(got['lift'], want['lift'], 'the inner end')
                    self.assertLessEqual(abs(got['rise'] - want['rise']), 3, 'the outer end goes up')
                    if b['sex'] == 'F':
                        self.assertGreaterEqual(got["rise"], 3)
                    self.assertGreaterEqual(got['reach'], hw - 3, 'the line goes over the whole chest width')

    def test_the_visor_has_glints_and_tones_and_the_face_has_a_mouth(self):
        for b in self.each(CORNERS):
            f = front(b, 'head')
            head = M1['head'][b['sex']]
            codes = set(f.values())
            with self.subTest(body=self.spec):
                for code in ((0, 22), (0, 11), (0, 27), (0, 18), (0, 1)):
                    self.assertIn(code, codes)
                mouth = (0, 4) if b['sex'] == 'M' else (0, 28)
                got = sorted(x for (x, z), c in f.items() if c == mouth)
                want = sorted(int(x) for x, c in head['mouth'].items() if tuple(c) == mouth)
                self.assertEqual(got, want)
                glints = sorted(x for (x, z), c in f.items() if c == (0, 27))
                self.assertEqual(set(glints) & set(head['glints']), set(head['glints']))     # method 1's glints are all there
                self.assertEqual(sorted({z for (x, z), c in f.items() if c == (0, 27)}).__len__(), 1)      # on one row

    def test_the_line_under_the_chin_is_dark_on_two_rows(self):
        for b in self.each(CORNERS):
            f = front(b, 'head')
            rows = {}
            for (x, z), c in f.items():
                rows.setdefault(z, []).append(c)
            dark = {z for z, r in rows.items() if len(r) >= 8 and r == [(1, 0)] * len(r)}      # whole rows only: the nose has a few dark cubes of its own (rule 5)
            with self.subTest(body=self.spec):
                self.assertEqual(len(dark), 2)
                self.assertEqual(max(dark) - min(dark), 1)
                for z in dark:
                    row = [c for (x, zz), c in f.items() if zz == z]
                    self.assertEqual(row, [(1, 0)] * len(row))      # the whole neck row is dark: 10 cubes (F00) to 18 (M40)

    def test_the_female_face_has_a_blush_the_male_face_has_none(self):
        self.assertIn((0, 29), front(body('F', 175, 0, 0), 'head').values())
        self.assertNotIn((0, 29), front(body('M', 175, 0, 0), 'head').values())

    def test_the_lines_change_colour_codes_only(self):
        for spec in (('M', 175, 4, 0), ('F', 175, 4, 4), ('M', 190, 2, 2), ('F', 160, 0, 0)):
            plain = without_lines(*spec)
            b = body(*spec)
            for name, part in b['parts'].items():
                with self.subTest(body=spec, part=name):
                    self.assertTrue((part['cubes'] == plain['parts'][name]['cubes']).all())
                    if name != 'head':
                        self.assertTrue((part['codes'][:, 0] == plain['parts'][name]['codes'][:, 0]).all(), 'a line keeps the group of the cube')
                    changed = (part['codes'] != plain['parts'][name]['codes']).any(1).mean()
                    self.assertLess(changed, 0.16)
            self.assertEqual(sum(len(p['cubes']) for p in b['parts'].values()), sum(len(p['cubes']) for p in plain['parts'].values()))
            self.assertEqual(np.round(b['rest_abduction_deg'], 6).tolist(), np.round(plain['rest_abduction_deg'], 6).tolist())

    def test_the_lines_follow_the_clothes(self):
        """a line takes the group of the cube under it: with the shorts up to the chest the abs are tones of the shorts, not of the shirt"""
        b = high_shorts('M', 175, 4, 0)
        f = front(b, 'trunk')
        self.assertEqual(f.get((-8, 93))[0], 5)
        self.assertTrue(any(c[0] == 5 and c[1] == 1 for (x, z), c in f.items() if 86 <= z <= 93), 'abs lines on the shorts')
        self.assertFalse(any(c[0] == 4 and c[1] != 2 for (x, z), c in f.items() if z <= 93), 'no shirt line under the shirt hem')
        self.assertTrue(any(c[0] == 4 and c[1] != 2 for (x, z), c in f.items() if z >= 97), 'the pec line is still on the shirt')


# ---- the style lines of method 1 (waistband, hem round the leg, chest line round the side, back) ----
HEIGHTS = (150, 175, 200)


def rows_of(b, part, group):
    """{row above the floor: [(x, y, column), ...]} of the cubes of one palette group in a part"""
    out = {}
    for c, code in zip(b['parts'][part]['cubes'], b['parts'][part]['codes']):
        if int(code[0]) == group:
            out.setdefault(int(c[2]) + 142, []).append((int(c[0]), int(c[1]), int(code[1])))
    return out


def scale_of(b):
    """about how much taller than method 1's 175 cm body this one is (from the shoulder joint, in cubes above the floor)"""
    return (b['joints']['shoulder_L'][2] + 142) / 97.5


class StyleLines(Case):
    def test_the_waistband_goes_round_the_whole_body_and_sits_at_method_1s_place(self):
        """method 1 (all 8 corners): the top 3 rows of the shorts are the light tone and the row under them is mid-dark, on every cube of the row (front, sides, back)"""
        for spec in [(s, h, m, f) for s in 'MF' for h in HEIGHTS for m, f in ((0, 0), (4, 4))]:
            with self.subTest(body=spec):
                b = body(*spec)
                r = rows_of(b, 'trunk', 5)
                top = max(r)
                if spec[1] == 175:
                    self.assertLessEqual(abs(top - 73), 1)
                n = 0
                while {c for _, _, c in r[top - n]} == {3}:
                    n += 1
                self.assertIn(n, (2, 3, 4), 'light rows of the band, all round')
                self.assertEqual({c for _, _, c in r[top - n]}, {1}, 'the thin dark line under it, all round')
                self.assertGreaterEqual(len({y for _, y, _ in r[top]}), 10, 'the row is a ring, not only the front')

    def test_the_hem_line_goes_round_the_whole_leg(self):
        """the lowest shorts row is the darkest shorts tone and the skin row under it is dark, on every cube of the leg (front, back and both sides), as in method 1"""
        for spec in [(s, h, m, f) for s in 'MF' for h in HEIGHTS for m, f in ((0, 0), (4, 4))]:
            with self.subTest(body=spec):
                b = body(*spec)
                for name in ('thigh_L', 'thigh_R'):
                    r = rows_of(b, name, 5)
                    low = min(r)
                    self.assertEqual({c for _, _, c in r[low]}, {0})
                    s = rows_of(b, name, 1)
                    self.assertEqual({c for _, _, c in s[low - 1]}, {0})

    def test_the_chest_line_goes_round_the_side_to_the_middle_plane(self):
        """method 1: on row 97 the outermost cube of each side is mid-dark at every depth from the front to the middle plane (-3 .. 0)"""
        for spec in [(s, h, m, f) for s in 'MF' for h in HEIGHTS for m, f in ((0, 0), (4, 4), (4, 0))]:
            with self.subTest(body=spec):
                b = body(*spec)
                r = rows_of(b, 'trunk', 4)
                k = 97 if spec[1] == 175 else None          # the place is checked at method 1's height; at other heights the line is anywhere on the chest
                ok = []
                for kk in ((k - 1, k, k + 1) if k else range(70, 130)):
                    if kk not in r:
                        continue
                    ok.append(all(min(x for x, y, c in r[kk] if y == ys) is not None and
                                  [c for x, y, c in r[kk] if y == ys and x == min(xx for xx, yy, cc in r[kk] if yy == ys)][0] <= 1 and
                                  [c for x, y, c in r[kk] if y == ys and x == max(xx for xx, yy, cc in r[kk] if yy == ys)][0] <= 1
                                  for ys in (-3, -2, -1, 0) if any(y == ys for x, y, c in r[kk])))
                self.assertTrue(any(ok), 'the line goes round the side on row %s (+-1)' % k)

    def test_the_back_has_a_spine_line(self):
        """method 1: the spine is 5 rows on the middle pair of the back: 2 mid-dark rows over 3 dark rows, from row 104 down (+-1)"""
        for spec in [(s, h, m, f) for s in 'MF' for h in HEIGHTS for m, f in ((0, 0), (4, 4))]:
            if spec[1] < 175:      # under 175 cm: the 175 cm body made smaller (test_overlay.py)
                continue
            with self.subTest(body=spec):
                b = body(*spec)
                r = rows_of(b, 'trunk', 4)
                t = 104 if spec[1] == 175 else None
                found = False
                for top in ((t - 1, t, t + 1) if t else range(70, 135)):
                    cols = []
                    for k in range(top, top - 5, -1):
                        back = {x: max(((y, c) for xx, y, c in r.get(k, []) if xx == x), default=(0, -1))[1] for x in (-1, 0)}
                        cols.append(tuple(sorted(set(back.values()))))
                    found = found or cols == [(1,), (1,), (0,), (0,), (0,)]
                self.assertTrue(found, 'spine near row %s' % t)
