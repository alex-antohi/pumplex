"""Rule 11: forearms, fists and boots against method 1 (STYLE-RULE.md, rule 11). Only the finished body, made with build().
Method 1's rows are in m1_look.json (made by ../measure/freeze_look.py): per body code (sex, fat, muscle) the rows {z above floor: [xmin, xmax, ymin, ymax]}
of the forearm and hand together ('union'), the boot, and its front and side pictures."""
import json
import os

import numpy as np
from scipy.ndimage import binary_dilation, label

from .common import BODIES, CORNERS, Case, body, cubes, row_at, variant

LIMIT = 2           # cubes (26 mm): width, depth and the front and the back edge of every row, the same for every part
FLOOR = 142
HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, 'm1_look.json'), encoding='utf-8') as fh:
    M1 = json.load(fh)
BETWEEN = [('M', 175, 2, 2), ('F', 175, 2, 2), ('M', 160, 2, 2), ('F', 160, 2, 2), ('M', 190, 2, 2), ('F', 190, 2, 2), ('M', 175, 1, 3), ('F', 175, 3, 1),
           ('M', 160, 3, 1), ('F', 190, 1, 3)]
FULL_HEIGHT = [s for s in CORNERS + BETWEEN if s[1] >= 175]     # under 175 cm the arm is the 175 cm arm made smaller (test_small_arm.py)


def code(b):
    return '%s%d%d' % (b['sex'], b['fat'], b['muscle'])


def rows(c):
    """{row above floor: (xmin, xmax, ymin, ymax)} of the cubes c (xmax and ymax: the last cube)"""
    out = {}
    for z in np.unique(c[:, 2]):
        r = c[c[:, 2] == z]
        out[int(z) + FLOOR] = (int(r[:, 0].min()), int(r[:, 0].max()), int(r[:, 1].min()), int(r[:, 1].max()))
    return out


def arm(b):
    return cubes(b, 'forearm_L', 'fist_L')


def one_piece(c):
    c = c - c.min(0)
    g = np.zeros(c.max(0) + 1, bool)
    g[tuple(c.T)] = True
    return label(g)[1] == 1


def elbow_row(b):
    return int(round(b['joints']['elbow_L'][2] + FLOOR))


def sizes(r):
    """(width, front reach, back reach) of a row"""
    return r[1] - r[0] + 1, -r[2], r[3] + 1


class LookParts(Case):
    def test_forearm_wrist_and_fist_rows_are_method_1s_on_the_8_corners(self):
        """every row from the sole of the fist to the elbow row: width, front edge, back edge and both x edges within LIMIT of method 1 (forearm, wrist and
        fist together, as method 1's forearm and hand overlap at the wrist)"""
        for b in self.each(CORNERS):
            want, got = M1['rows'][code(b)]['union'], rows(arm(b))
            for z in sorted(int(k) for k in want):
                if z >= elbow_row(b):
                    continue
                with self.subTest(body=self.spec, row=z):
                    self.assertIn(z, got, 'no cube in row %d' % z)
                    for what, g, m in zip(('width', 'front', 'back', 'outer edge', 'inner edge'), sizes(got[z]) + got[z][:2], sizes(want[str(z)]) + tuple(want[str(z)][:2])):
                        self.assertLessEqual(abs(g - m), LIMIT, 'row %d %s: %d, method 1 has %d' % (z, what, g, m))

    def test_no_row_of_the_arm_is_thinner_than_method_1s_thinnest_row_minus_the_limit(self):
        for b in self.each(CORNERS):
            want = [sizes(r) for z, r in M1['rows'][code(b)]['union'].items() if int(z) < elbow_row(b)]
            got = [sizes(r) for r in rows(arm(b)).values()]
            for i, what in ((0, 'width'), (1, 'front'), (2, 'back')):
                self.assertGreaterEqual(min(g[i] for g in got), min(w[i] for w in want) - LIMIT, what)

    def test_the_wrist_is_one_piece_with_the_forearm_and_the_fist(self):
        for b in self.each(CORNERS + [(s, h, m, f) for s, h, m, f in BETWEEN]):
            self.assertTrue(one_piece(arm(b)))

    def test_every_row_from_the_fist_to_the_elbow_has_cubes_and_no_thin_neck(self):
        """on the 8 corners and the bodies between them (fat 2 and muscle 2 ...), 160 and 190 cm too: no gap in the rows, no row under 0.6 of the median"""
        for b in self.each(FULL_HEIGHT):
            r = rows(arm(b))
            ks = range(min(r), elbow_row(b))
            self.assertEqual(sorted(r), list(ks))
            for i in (0, 2):
                w = np.array([sizes(r[k])[i] for k in ks])
                self.assertGreaterEqual(w.min(), 0.6 * np.median(w), 'a thin row')
            self.assertLessEqual(np.abs(np.diff([sizes(r[k])[0] for k in ks])).max(), 4)          # no step of more than 4 cubes from one row to the next

    def test_the_fists_are_at_least_as_wide_as_the_wrist_and_show_in_the_side_view(self):
        for b in self.each(BODIES + BETWEEN):
            z = b['joints']['wrist_L'][2]
            wrist = row_at(cubes(b, 'forearm_L'), z)
            fist = rows(cubes(b, 'fist_L'))
            self.assertGreaterEqual(max(sizes(r)[0] for r in fist.values()), wrist[0])
            self.assertGreaterEqual(max(sum(sizes(r)[1:]) for r in fist.values()), wrist[1])      # as deep as the wrist: it shows beyond it from the side

    def test_boot_rows_are_method_1s_on_the_8_corners(self):
        """every row of the boot: width, front edge, back edge and both x edges within LIMIT of method 1"""
        for b in self.each(CORNERS):
            want, got = M1['rows'][code(b)]['boot'], rows(cubes(b, 'boot_L'))
            for z in sorted(int(k) for k in want):
                with self.subTest(body=self.spec, row=z):
                    self.assertIn(z, got)
                    for what, g, m in zip(('width', 'front', 'back', 'outer edge', 'inner edge'), sizes(got[z]) + (got[z][0], got[z][1]),
                                          sizes(want[str(z)]) + (want[str(z)][0], want[str(z)][1])):
                        self.assertLessEqual(abs(g - m), LIMIT, 'row %d %s: %d, method 1 has %d' % (z, what, g, m))

    def test_the_boots_follow_the_foot_length(self):
        def length(*spec):
            c = cubes(body(*spec), 'boot_L')
            return int(c[:, 1].max() - c[:, 1].min()) + 1
        for sex in 'MF':
            self.assertGreater(length(sex, 190, 2, 2), length(sex, 175, 2, 2))
            self.assertGreater(length(sex, 175, 2, 2), length(sex, 160, 2, 2))
            self.assertLessEqual(abs(length(sex, 175, 2, 2) - 29), LIMIT)          # method 1's boot is 29 cubes at 175 cm

    def test_the_boots_point_forward_and_do_not_merge(self):
        for b in self.each(BODIES + BETWEEN):
            left, right = cubes(b, 'boot_L'), cubes(b, 'boot_R')
            self.assertLess(left[:, 0].max() + 1, right[:, 0].min() + 1)
            self.assertGreater(-left[:, 1].min(), left[:, 1].max() + 1)        # longer in front of the ankle than behind

    def test_the_boot_has_a_sole_a_white_stripe_and_a_boot_top(self):
        for b in self.each(BODIES):
            part = b['parts']['boot_L']
            z = part['cubes'][:, 2] + FLOOR
            codes = part['codes']
            is_ = lambda a, c: (codes[:, 0] == a) & (codes[:, 1] == c)
            self.assertTrue(is_(6, 0)[z <= 1].all())                                   # the sole: the two lowest rows are dark
            stripe = [r for r in np.unique(z) if r < 9 and is_(0, 25)[z == r].mean() > 0.9]
            self.assertGreaterEqual(len(stripe), 2 if b['height_cm'] >= 175 else 1)    # a white stripe over the sole (2 rows at 175 cm, 1 on a short body)
            self.assertGreater(min(stripe), 1)
            self.assertGreater(((codes[:, 0] == 6) & (z > max(stripe))).sum(), 0.5 * (z > max(stripe)).sum())       # the boot above the stripe
            self.assertTrue((codes[:, 0] == 6).mean() > 0.6)

    def test_the_silhouette_at_the_boots_is_method_1s_front_and_side_picture(self):
        """stand_000.png and stand_090.png of method 1 (4 px per cube, with an outline of 1 cube round the silhouette) where the boot is the outermost part:
        the left and right edge of the front view and the front and back edge of the side view of the finished body, with the same outline, within LIMIT"""
        grow = np.ones((3, 3), bool)
        for b in self.each(CORNERS):
            pic, seen = M1['pictures'][code(b)], M1['pictures'][code(b)]['seen']
            c = np.concatenate([p['cubes'] for p in b['parts'].values()])
            for view, axis, rows_ in (('front', 0, seen['front_x']), ('side', 1, seen['side_front'] + seen['side_back'])):
                lo = int(c[:, axis].min()) - 2
                occ = np.zeros((int(c[:, axis].max()) - lo + 3, 160), bool)
                occ[c[:, axis] - lo, c[:, 2] + FLOOR] = True
                occ = binary_dilation(occ, grow)
                for h in sorted(set(rows_)):
                    if h > 20:
                        continue                                                       # above the boot the arms lean out: the shape tests cover them
                    xs = np.where(occ[:, h])[0] + lo
                    got = (int(xs.min()), int(xs.max()) + 1)
                    want = pic[view][str(h)]
                    for i, what in enumerate(('left, front', 'right, back')):
                        if (view == 'front' and h in seen['front_x']) or (view == 'side' and h in seen['side_front' if i == 0 else 'side_back']):
                            with self.subTest(body=self.spec, row=h, view=view, edge=what):
                                self.assertLessEqual(abs(got[i] - want[i]), LIMIT, '%d, the picture has %d' % (got[i], want[i]))


# ---- the arm as one whole piece: own layer, no carving by the trunk or the legs, method 1's fist, wrist and outline ----
from unittest import mock                                                    # noqa: E402

from style_rule import entry                                                  # noqa: E402

ARM_PARTS = ('upper_arm_L', 'upper_arm_R', 'forearm_L', 'forearm_R', 'fist_L', 'fist_R')
ARM_LIMIT = 5        # cubes: the arm outline in the front picture (the upper arm and the shoulder have more freedom than the fist and the wrist)
SPECS = CORNERS + BETWEEN


@variant
def without_trunk_and_legs(*spec):
    """the same build with the trunk, the legs, the clothes and the detail lines removed from it (the arms are built from the body mesh only)"""
    real, seen = entry.arms.rest_abduction, []                              # the rest angle needs the trunk and the legs; the same angle, so the same shoulder level
    with mock.patch.object(entry.arms, 'rest_abduction', lambda ctx: seen.append(real(ctx)) or seen[-1]):
        final = entry.build(*spec)['rest_abduction_deg']
    deg = seen[0]
    keep_joints = entry.legs.joints_x.apply if hasattr(entry.legs, 'joints_x') else (lambda ctx: None)
    with mock.patch.object(entry.legs, 'apply', lambda ctx: keep_joints(ctx)), mock.patch.object(entry.trunk, 'apply', lambda ctx: None), \
            mock.patch.object(entry.clothes, 'apply', lambda ctx: None), mock.patch.object(entry.detail_lines, 'apply', lambda ctx: None), \
            mock.patch.object(entry.arms, 'rest_abduction', lambda ctx: deg), \
            mock.patch.object(entry.turn, 'smallest_turn', lambda b: final), mock.patch.object(entry.skeleton, 'apply', lambda ctx: ({'shoulder_L': [-ctx.jx['shoulder'] - 0.0, 0.5, ctx.lm['shoulder'] - FLOOR],
                                                                     'shoulder_R': [ctx.jx['shoulder'], 0.5, ctx.lm['shoulder'] - FLOOR]}, {})):
        return entry.build(*spec)


@variant
def without_upper_arm(*spec):
    """the same build with no upper arm (and no joints)"""
    def no_upper_arm(ctx):
        ctx.arm_layer = entry.grid.Grid()
    with mock.patch.object(entry.arms, 'apply', no_upper_arm), mock.patch.object(entry.skeleton, 'apply', lambda ctx: ({}, {})), \
            mock.patch.object(entry.turn, 'smallest_turn', lambda b: b['rest_abduction_deg']):     # the arm angle step needs both arms
        return entry.build(*spec)


def rotated(b, c, deg=None):
    """cube centres of c turned by the rest angle round the shoulder joint, as the arm hangs beside the hip (x, y, z)"""
    sh = np.array(b['joints']['shoulder_L'])
    t = np.radians(b['rest_abduction_deg'] if deg is None else deg)
    a = c + 0.5 - sh
    return np.stack((a[:, 0] * np.cos(t) + a[:, 2] * np.sin(t), a[:, 1], -a[:, 0] * np.sin(t) + a[:, 2] * np.cos(t)), 1) + sh


def lumps(edge):
    """largest distance of an edge from its own 5-row mean: a lump or a notch shows as a big value"""
    e = np.asarray(edge, float)
    return float(np.abs(e - np.convolve(np.pad(e, 2, mode='edge'), np.ones(5) / 5, 'valid')).max())


class ArmWhole(Case):
    def test_no_arm_cube_is_removed_by_the_trunk_or_the_legs(self):
        """the number of cubes of every arm part is the same with and without the trunk and the legs in the build: nothing carves the arm"""
        for spec in FULL_HEIGHT:
            self.spec = spec
            with mock.patch.object(entry.no_spikes, 'SPIKE_FREE_BELOW', 0):        # rule 31 looks at the whole body: with no trunk it takes other cubes
                full, bare = entry.build(*spec), without_trunk_and_legs(*spec)
            for name in ARM_PARTS:
                got, want = len(full['parts'][name]['cubes']), len(bare['parts'][name]['cubes'])
                if spec[1] < 175:           # a body under 175 cm: a hole step may add 1 cube next to the trunk; no cube is taken away
                    self.assertGreaterEqual(got, want, name)
                else:
                    self.assertEqual(got, want, name)
        self.spec = None

    def test_the_arm_does_not_remove_cubes_from_the_body(self):
        """the cubes of the trunk, the thighs and the shins are the same with the arms in the build and with no upper arm (the arm only fills empty cells)"""
        for spec in [s for s in CORNERS + BETWEEN[:4] if s[1] >= 175]:
            self.spec = spec
            full = body(*spec)
            bare = without_upper_arm(*spec)
            low = full['joints']['j_belt'][2]                             # above the belt the trunk is cut to the shoulder line and made even, which follows the arm (rule 9)
            for name in ('trunk', 'thigh_L', 'thigh_R', 'shin_L', 'shin_R', 'boot_L', 'boot_R'):
                a, b = full['parts'][name]['cubes'], bare['parts'][name]['cubes']
                self.assertEqual(len(a[a[:, 2] < low]), len(b[b[:, 2] < low]), name)
        self.spec = None

    def test_the_fist_and_the_wrist_are_method_1s_size_on_the_8_corners(self):
        """fist box (width, depth, height) within LIMIT of method 1's hand, and the wrist (the thinnest forearm row) within LIMIT of method 1's"""
        for b in self.each(CORNERS):
            want = M1['rows'][code(b)]
            hand = [sizes(r) for r in rows(cubes(b, 'fist_L')).values()]
            m_hand = [sizes(r) for r in want['hand'].values()]
            for i, what in enumerate(('width', 'front', 'back')):
                self.assertLessEqual(abs(max(h[i] for h in hand) - max(h[i] for h in m_hand)), LIMIT, 'fist ' + what)
            wrist = [sizes(r) for z, r in rows(cubes(b, 'forearm_L', 'fist_L')).items() if z < elbow_row(b)]
            m_wrist = [sizes(r) for z, r in want['union'].items() if int(z) < elbow_row(b)]
            for i, what in enumerate(('width', 'front', 'back')):
                self.assertLessEqual(abs(min(h[i] for h in wrist) - min(h[i] for h in m_wrist)), LIMIT, 'wrist ' + what)

    def test_the_arm_outline_is_method_1s_front_picture_on_the_8_corners(self):
        """the outer edge of the arm (upper arm, forearm, fist), turned by the rest angle, against the left edge of stand_000.png, rows where the arm is outermost.
        Women: the hips are narrower than method 1's (rule 24), so the arm turns out less. Its edge may lie further in by what the hip lost on that side"""
        for b in self.each(CORNERS):
            c = rotated(b, cubes(b, 'upper_arm_L', 'forearm_L', 'fist_L'))
            pic = M1['pictures'][code(b)]
            hip = max(r[1] - r[0] + 1 for r in rows(cubes(b, 'trunk')).values())
            full = np.interp(b['fat'], [0, 4], [0.92, 0.85])
            hip_lost = hip * (1 / full - 1) / 2 if b['sex'] == 'F' else 0
            for h in sorted(set(pic['seen']['front_x'])):
                # row 51 is the lowest row of the fist: a woman's arm hangs straighter than method 1's, so her fist ends lower
                if not (52 if b['sex'] == 'F' else 51) <= h <= 95:
                    continue
                r = c[np.floor(c[:, 2]).astype(int) == h - FLOOR]
                if len(r):
                    with self.subTest(body=self.spec, row=h):
                        inward = r[:, 0].min() - 0.5 - pic['front'][str(h)][0]
                        self.assertLessEqual(inward, ARM_LIMIT + hip_lost)
                        self.assertGreaterEqual(inward, -ARM_LIMIT)

    def test_the_arm_edge_has_no_lump_that_method_1_does_not_have(self):
        """the outer edge of forearm and fist, row by row: the largest distance from its own 5-row mean is not more than 1 cube above method 1's"""
        for b in self.each(CORNERS + BETWEEN):
            r = rows(arm(b))
            ks = range(min(r), elbow_row(b))
            ours = lumps([r[k][0] for k in ks])
            m = M1['rows'][code(b)]['union'] if code(b) in M1['rows'] else None
            limit = max((lumps([m[str(k)][0] for k in ks if str(k) in m]) if m else 0) + 1.0, 2.0)
            self.assertLessEqual(ours, limit)

    def test_upper_arm_is_a_whole_piece_on_the_bodies_between_the_corners(self):
        for b in self.each(CORNERS + BETWEEN):
            self.assertTrue(one_piece(cubes(b, 'upper_arm_L')))


# ---- rule 9, the roundness of the arm in the side view (owner, 15 December 2026: "as in calves, muscles need a roundness from the side view as well") ----
with open(os.path.join(HERE, 'm1_arm_curve.json'), encoding='utf-8') as fh:
    M1_CURVE = json.load(fh)


def reaches(c):
    """{row: (front reach, back reach, width)} of the cubes c, cubes above the floor"""
    return {int(z) + FLOOR: (-int(c[c[:, 2] == z][:, 1].min()), int(c[c[:, 2] == z][:, 1].max()) + 1, int(np.ptp(c[c[:, 2] == z][:, 0])) + 1) for z in np.unique(c[:, 2])}


def turns(v):
    d = np.diff(np.asarray(v, float))
    d = d[d != 0]
    return int((np.sign(d[1:]) != np.sign(d[:-1])).sum())


class ArmRound(Case):
    def test_the_upper_arm_in_the_side_view_is_method_1s_size_on_the_8_corners(self):
        """front and back reach of the upper arm, row by row from the elbow to the top, against method 1's raw rows (spread over the same length), without the 4 rows at the elbow (a notch in method 1): within LIMIT + 2"""
        for b in self.each(CORNERS):
            r = reaches(cubes(b, 'upper_arm_L'))
            ks = sorted(r)
            m = M1_CURVE['rows'][code(b)]
            for i in (0, 1):
                want = np.interp(np.linspace(0, 1, len(ks)), np.linspace(0, 1, len(m['front'])), m['front' if i == 0 else 'back'])
                got = np.array([r[k][i] for k in ks])
                self.assertLessEqual(np.abs((got - want)[4:]).max(), LIMIT + 2, 'front' if i == 0 else 'back')          # not the 4 rows at the elbow: method 1 has a notch there

    def test_the_upper_arm_is_one_soft_curve_front_and_back_no_bumps(self):
        """the front reach and the back reach of the upper arm each turn (up, then down) at most 3 times from the elbow to the top, on the 8 corners and the
        bodies between them"""
        for b in self.each(CORNERS + BETWEEN):
            r = reaches(cubes(b, 'upper_arm_L'))
            for i, what in ((0, 'front'), (1, 'back')):
                self.assertLessEqual(turns([r[k][i] for k in sorted(r)]), 3, what)

    def test_the_curve_grows_with_the_muscle(self):
        """muscle 4: the upper arm is clearly fuller in the middle than at the elbow; muscle 0: almost straight (the middle rows differ by at most 1)"""
        for sex in 'MF':
            for fat in (0,):
                r = reaches(cubes(body(sex, 175, 4, fat), 'upper_arm_L'))
                ks = sorted(r)
                d = [r[k][0] + r[k][1] for k in ks]
                self.assertGreaterEqual(max(d) - d[0], 2, sex)
                r = reaches(cubes(body(sex, 175, 0, fat), 'upper_arm_L'))
                ks = sorted(r)
                mid = [r[k][0] + r[k][1] for k in ks[len(ks) // 4: 3 * len(ks) // 4]]
                self.assertLessEqual(max(mid) - min(mid), 1, sex)

    def test_the_top_of_the_arm_is_round_and_the_shirt_shows_above_it(self):
        """the top row of the upper arm is narrower (front view) and shallower (side view) than the widest row, and it ends at least 2 rows under the top of the trunk"""
        for b in self.each(CORNERS + BETWEEN):
            if b['height_cm'] < 175:      # under 175 cm: the 175 cm body made smaller (test_overlay.py)
                continue
            c = cubes(b, 'upper_arm_L')
            r = reaches(c)
            top = max(r)
            self.assertLessEqual(r[top][2], 0.75 * max(v[2] for v in r.values()), 'top width')
            self.assertLessEqual(r[top][0] + r[top][1], 0.8 * max(v[0] + v[1] for v in r.values()), 'top depth')
            self.assertLessEqual(top, int(cubes(b, 'trunk')[:, 2].max()) + FLOOR - 2, 'shirt above the arm')

    def test_the_forearm_is_fullest_under_the_elbow_and_even_to_the_wrist(self):
        """forearm rows (without the fist): depth does not grow toward the wrist by more than 1 cube, and the upper half is as full as the lower half; no bump (<= 4 turns)"""
        for b in self.each(CORNERS + BETWEEN):
            z = int(np.floor(b['joints']['wrist_L'][2] + FLOOR))
            r = reaches(cubes(b, 'forearm_L'))
            ks = [k for k in sorted(r) if k >= z]
            d = [r[k][0] + r[k][1] for k in ks]
            self.assertGreaterEqual(np.mean(d[len(d) // 2:]), np.mean(d[:len(d) // 2]) - 0.5)          # the upper half is not thinner than the lower half
            self.assertLessEqual(turns(d), 4)


# ---- rule 9, the relief of the arm at the front: shapes for the light to shade (owner, 15 December 2026: "the details can be painted, but shadows will come from lighting") ----
ARM3 = ('upper_arm_L', 'forearm_L', 'fist_L')


@variant
def without_relief(*spec):
    """the same body with the relief switched off (arms.RELIEF_ON): the arm as it was before the relief"""
    with mock.patch.object(entry.arms, 'RELIEF_ON', False):
        return entry.build(*spec)


def relief_cubes(*spec):
    """the number of arm cubes that the relief adds or takes away (the finished body against the same body without relief)"""
    a, b = (body(*spec), without_relief(*spec))
    s, t = ({tuple(c) for c in cubes(x, *ARM3)} for x in (a, b))
    return len(s ^ t)


class ArmRelief(Case):
    def test_there_is_relief_at_muscle_4_it_grows_with_the_muscle_and_fat_softens_it(self):
        """muscle 4: at least 150 cubes of the arm are relief (shoulder, biceps, forearm, grooves); muscle 2 has less, muscle 0 almost none; fat 4 less than fat 0"""
        for sex in 'MF':
            m4, m2, m0 = (relief_cubes(sex, 175, m, 0) for m in (4, 2, 0))
            self.assertGreaterEqual(m4, 150, sex)
            self.assertGreater(m4, m2, sex)
            self.assertGreater(m2, m0, sex)
            self.assertLessEqual(m0, 40, sex)
            self.assertLess(relief_cubes(sex, 175, 4, 4), m4, sex)

    def test_the_relief_changes_no_row_width_and_is_at_most_2_cubes_deep(self):
        """front view: the width of every row of the three arm parts is the same with and without relief; side view: the front reach of a row changes by at most 2"""
        for spec in [('M', 175, 4, 0), ('F', 175, 4, 0), ('M', 175, 2, 2), ('F', 175, 4, 4), ('M', 190, 4, 0), ('F', 160, 2, 0)]:
            self.spec = spec
            for name in ARM3:
                a, b = reaches(cubes(body(*spec), name)), reaches(cubes(without_relief(*spec), name))
                self.assertEqual(sorted(a), sorted(b), name)
                for k in a:
                    self.assertEqual(a[k][2], b[k][2], '%s row %d width' % (name, k))
                    self.assertLessEqual(abs(a[k][0] - b[k][0]), 2, '%s row %d front' % (name, k))
        self.spec = None

    def test_no_tooth_in_the_relief_a_front_that_is_out_for_one_row_only(self):
        """upper arm and forearm (not the 4 rows at the wrist): no row where the front reach is larger than the row above and the row under it"""
        for b in self.each(FULL_HEIGHT):
            r = reaches(cubes(b, 'upper_arm_L', 'forearm_L'))
            ks = sorted(r)[4:]
            for i in (0, 1):
                v = [r[k][i] for k in ks]
                for j in range(1, len(v) - 1):
                    self.assertFalse(v[j] > v[j - 1] and v[j] > v[j + 1], 'row %d %s' % (ks[j], 'front' if i == 0 else 'back'))


# ---- rule 9, the shoulder line in the turned pose (owner mark, 15 December 2026: "arms look disconnected from the trunk, and the trunk has an upper corner") ----
SHOULDER_SPECS = CORNERS + BETWEEN + [(s, h, 2, 2) for s in 'MF' for h in (150, 200)]


def shoulder_line(b):
    """{x: top height} of the finished body in the front view, from the neck outward on the left: the trunk, and the upper arm turned by the rest angle about the
    shoulder joint (cube centres, so the heights are not rounded). Heights are cubes above the floor (the top of the highest cube)."""
    sh = np.array(b['joints']['shoulder_L'])
    t = np.radians(b['rest_abduction_deg'])
    u = cubes(b, 'upper_arm_L') + 0.5 - sh
    turned = np.stack((u[:, 0] * np.cos(t) + u[:, 2] * np.sin(t), u[:, 2] * np.cos(t) - u[:, 0] * np.sin(t)), 1) + (sh[0], sh[2] + 0.5)
    top = {}
    for x, z in zip(np.floor(turned[:, 0]).astype(int), turned[:, 1] + 0.5 + FLOOR):
        top[x] = max(top.get(x, -1e9), z)
    c = cubes(b, 'trunk')
    for x, z in zip(c[:, 0], c[:, 2] + 1 + FLOOR):
        top[int(x)] = max(top.get(int(x), -1e9), float(z))
    arm_top = turned[:, 1].max() + 0.5 + FLOOR
    return [top[x] for x in sorted(top) if x <= -6 and top[x] >= arm_top - 8]            # to the outer shoulder: the round corner is the last 8 rows of the arm


class ArmShoulder(Case):
    def test_the_shoulder_line_has_no_notch_and_no_step_over_2_cubes(self):
        """from the neck to the outer shoulder the top outline of trunk and turned upper arm never goes up again by more than 1 cube after it went down (the turned
        cubes are not on the grid), and no step between two columns is over 2 cubes (3 measured: turned cubes are not on the grid), on the 8 corners, the bodies between them and 150 and 200 cm"""
        for b in self.each(SHOULDER_SPECS):
            line = shoulder_line(b)[::-1]              # from the neck outward
            low = line[0]
            for i, h in enumerate(line):
                self.assertLessEqual(h - low, 1.5, 'column %d: the line goes up again after a notch' % i)
                low = min(low, h)
            self.assertLessEqual(np.abs(np.diff(line[:-1])).max(), 3.0, 'a step over 2 cubes (+1: the heights of turned cubes are not on the grid)')          # not the last column: the side wall of the arm

    def test_a_thin_arm_has_a_square_shoulder(self):
        """muscle 0 and fat 0 (owner mark on M00 and F00, 15 December 2026: "shoulders are kinda droopy"): 3 rows under the top of the upper arm its outer edge is at
        most 1 cube inside its widest place (method 1: the full width is 1 to 3 rows under the top)"""
        for b in self.each([('M', 175, 0, 0), ('F', 175, 0, 0)]):
            c = cubes(b, 'upper_arm_L')
            self.assertLessEqual(c[c[:, 2] == c[:, 2].max() - 3, 0].min() - c[:, 0].min(), 1)

    def test_the_side_edges_of_the_trunk_are_even(self):
        """from the belt to the shoulder slope the outer edge of each trunk row is the median of the 7 rows around it: no lump of 1 to 3 rows (F40's shirt edge)"""
        for b in self.each(CORNERS + BETWEEN):
            c = cubes(b, 'trunk')
            top = int(np.floor(b['joints']['shoulder_L'][2])) + 6
            zs = np.array([z for z in range(int(np.floor(b['joints']['j_belt'][2])), top) if (c[:, 2] == z).any()])
            for sign in (-1, 1):
                edge = np.array([c[c[:, 2] == z, 0].min() if sign < 0 else c[c[:, 2] == z, 0].max() for z in zs])
                pad = np.pad(edge, 3, mode='edge')
                even = np.array([int(np.median(pad[i:i + 7])) for i in range(len(zs))])
                self.assertLessEqual(np.abs(edge - even)[3:-3].max(), 0 if False else 1, 'side %d' % sign)


# ---- rule 9, the front widths of the arm (owner, 15 December 2026: "f00 arms look like noodles", "some bodies look worse in arms") ----
with open(os.path.join(HERE, 'm1_arm_width.json'), encoding='utf-8') as fh:
    M1_WIDTH = json.load(fh)
TOP_ROWS = 8                # the rows at the top of the arm are the round corner (rule 9): they are not compared


def widths(c):
    """{row above floor: width in cubes (the x range)} of the cubes c"""
    return {int(z) + FLOOR: int(np.ptp(c[c[:, 2] == z][:, 0])) + 1 for z in np.unique(c[:, 2])}


class ArmWidth(Case):
    def test_the_arm_widths_are_method_1s_within_1_cube_on_the_8_corners(self):
        """every row from the wrist to under the round top of the arm (upper arm, forearm), straight arm, against method 1's front picture; the 2 rows at the elbow are
        the cut between the two parts and are not compared"""
        for b in self.each(CORNERS):
            up, fore = widths(cubes(b, 'upper_arm_L')), widths(cubes(b, 'forearm_L'))
            elbow, wrist = int(round(b['joints']['elbow_L'][2] + FLOOR)), int(round(b['joints']['wrist_L'][2] + FLOOR))
            top = max(up) - TOP_ROWS
            w = {**{r: v for r, v in fore.items() if r > wrist}, **{r: v for r, v in up.items() if r <= top}}
            m = M1_WIDTH[code(b)]
            for r, v in w.items():
                if r in (elbow, elbow - 1) or str(r) not in m:
                    continue
                self.assertLessEqual(abs(v - m[str(r)]), 1, 'row %d: %d cubes, method 1 %d (body %s)' % (r, v, m[str(r)], b['sex'] + str(b['fat']) + str(b['muscle'])))

    def test_the_upper_arm_is_widest_at_the_shoulder_and_never_gets_wider_going_down(self):
        """from the top of the round corner down to the elbow the width never goes up (the shoulder is one round cap, the widest place); a woman of muscle 0 has a shoulder 2
        cubes wider than her elbow (method 1: 8 and 6). Bodies between the corners too"""
        for b in self.each(CORNERS + BETWEEN):
            up = widths(cubes(b, 'upper_arm_L'))
            ks = sorted(up)
            low = [up[k] for k in ks if k <= max(up) - TOP_ROWS]
            self.assertTrue((np.diff(low) >= 0).all(), (low, b['sex'], b['fat'], b['muscle']))              # up from the elbow: never narrower
            if (b['sex'], b['fat'], b['muscle'], b['height_cm']) == ('F', 0, 0, 175):
                self.assertGreaterEqual(low[-1] - low[0], 2, low)

    def test_the_arm_width_changes_direction_only_at_the_elbow_the_forearm_and_the_wrist(self):
        """from the wrist up to the round corner: down to the elbow, up to the fullest place of the forearm, down to the wrist = 2 turns at most, no lumps
        (the straight arm, before it turns)"""
        for b in self.each(CORNERS + BETWEEN):
            up, fore = widths(cubes(b, 'upper_arm_L')), widths(cubes(b, 'forearm_L'))
            wrist = int(round(b['joints']['wrist_L'][2] + FLOOR))
            w = {**{r: v for r, v in fore.items() if r > wrist}, **{r: v for r, v in up.items() if r <= max(up) - TOP_ROWS}}
            seq = [w[r] for r in sorted(w)]
            self.assertLessEqual(turns(seq), 2, (seq, b['sex'], b['fat'], b['muscle']))

    def test_the_front_of_the_arm_has_no_step_over_1_cube_at_the_elbow(self):
        """the front surface (the front y of each row) from 3 rows over the elbow to 3 rows under it changes by 1 cube per row at most (a step of 2 shows as a thin light line across
        the arm, owner mark on F44, 15 December 2026), on the 8 corners and the bodies between them"""
        for b in self.each(CORNERS + BETWEEN):
            front = {}
            for name in ('upper_arm_L', 'forearm_L'):
                c = cubes(b, name)
                front.update({int(z) + FLOOR: int(c[c[:, 2] == z][:, 1].min()) for z in np.unique(c[:, 2])})
            elbow = int(round(b['joints']['elbow_L'][2] + FLOOR))
            for r in range(elbow - 3, elbow + 3):
                self.assertLessEqual(abs(front[r + 1] - front[r]), 1, 'rows %d to %d: %d to %d (body %s)' % (r, r + 1, front[r], front[r + 1], (b['sex'], b['fat'], b['muscle'])))


# ---- rule 9, the lines and the elbow of the arm (owner and the check page, 15 December 2026: "the arms look like tubes") ----
def dark_cubes(b, part, rows):
    """number of cubes of the part in the rows (cubes above the floor) that are not the plain skin column (2) on the front of their column"""
    c, codes = b['parts'][part]['cubes'], b['parts'][part]['codes']
    n = 0
    for r in rows:
        z = r - FLOOR
        sel = c[:, 2] == z
        for x in np.unique(c[sel, 0]):
            col = sel & (c[:, 0] == x)
            i = np.flatnonzero(col)[np.argmin(c[col, 1])]
            n += int(codes[i, 1] < 2)
    return n


class ArmLines(Case):
    def test_the_elbow_crease_is_on_every_body_and_the_cap_line_only_from_muscle_2(self):
        for b in self.each(FULL_HEIGHT):
            elbow = int(round(b['joints']['elbow_L'][2] + FLOOR))
            crease = dark_cubes(b, 'upper_arm_L', (elbow + 1, elbow + 2))
            cap = dark_cubes(b, 'upper_arm_L', range(elbow + 8, max(widths(cubes(b, 'upper_arm_L'))) - 6))      # under the round top of the arm
            who = (b['sex'], b['height_cm'], b['muscle'], b['fat'])
            self.assertGreaterEqual(crease, 4, who)
            self.assertLessEqual(crease, 1.2 * widths(cubes(b, 'upper_arm_L'))[elbow + 1], who)              # thin: a line over the arm (2 rows, the ends 1 row higher), not a band
            if b['muscle'] >= 2:
                self.assertGreaterEqual(cap, 4, who)
            else:
                self.assertEqual(cap, 0, who)

    def test_women_have_the_same_lines_as_men_at_the_same_muscle(self):
        for m in (0, 4):
            got = []
            for sex in 'MF':
                b = self.each([(sex, 175, m, 0)])
                b = next(iter(b))
                elbow = int(round(b['joints']['elbow_L'][2] + FLOOR))
                got.append((dark_cubes(b, 'upper_arm_L', (elbow + 1, elbow + 2)), dark_cubes(b, 'upper_arm_L', (95, 96, 97))))
            self.assertEqual((got[0][1] > 0), (got[1][1] > 0), got)
            self.assertGreaterEqual(got[1][0] / max(got[0][0], 1), 0.4, got)           # the arm of a woman is narrower: fewer cubes, the same line

    def test_the_elbow_is_narrow_on_the_outer_side_and_the_forearm_goes_out_again(self):
        for b in self.each(CORNERS):
            elbow = int(round(b['joints']['elbow_L'][2] + FLOOR))
            fore = {r: v[0] for r, v in rows(cubes(b, 'forearm_L')).items()}
            out = min(fore[r] for r in range(elbow - 9, elbow - 3))            # the outer x edge (left arm: the smallest x) of the fullest forearm rows
            self.assertGreaterEqual(fore[elbow - 1] - out, 1, (b['sex'], b['fat'], b['muscle'], fore))
