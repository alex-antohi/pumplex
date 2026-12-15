"""Rule 20: the side outline. The front and back edge of the trunk and the thigh, row by row, are method 1's on the 8 corner bodies, and the outline of
every body has no step, bump or wave that method 1 does not have.

m1_outline.json: method 1's edges (y of the first and last cube edge) of every row from the knee to row 100, with the shoulder blades and the traps,
measured once from the cubes (../measure/freeze_outline.py). It is the table of the rule.
m1_side_picture.json: the same edges read from method 1's side pictures (stand_090.png): a second source that the rule does not use
(../measure/freeze_side_picture.py)."""
import numpy as np

from .common import CORNERS, Case
from .outline_common import KNEE_M1, M1, PICTURE, SHOULDER, TOP_M1, edges, outline, place, waves
from .test_detail_lines import front, low

LIMIT = 2           # cubes (26 mm): the front and the back edge of every row, no looser limit between rows
STEP = 2            # cubes: one row to the next, front or back edge (method 1: 2 to 4 on its own noisy rows)
CURVE = 3           # cubes: the second difference of the edge along the height (a bump or a notch)
BELT_M1 = 74         # the waves are counted from the belt up to row 100 (the top of the shirt)
BUST_LIMIT = 3      # cubes: the front edge against method 1's picture on the rows around the pec line (15 December 2026: method 1 has no fold there, the owner wants one)
BUST_ROWS = (-16, 5)  # built rows under and over the pec line where BUST_LIMIT counts (the ribs down to the waist too: 15 December 2026, the ribs do not come out again)
WAIST_M1 = 80        # the chest and the ribs are checked from row 96 down to here
BUTTOCK_M1 = (53, 72)      # the rows of the buttock (the back edge)
ROUND_ROWS = 7              # a round buttock: at least this many rows are within 1 cube of its highest reach (a point has 5 or 6)
BETWEEN = [('M', 175, 2, 2), ('F', 175, 2, 2), ('M', 160, 3, 1), ('F', 160, 1, 3), ('M', 190, 4, 2), ('F', 190, 2, 4), ('M', 175, 1, 4), ('F', 175, 4, 1),
           ('M', 150, 2, 2), ('F', 200, 3, 3)]


def pec_line(b):
    """the built row of the pec line as it is drawn on the finished body (rule 18), None when the body has none (lean men). It is searched from method 1's
    row 90 to row 101 (the abs and the belt lines are lower)"""
    f = front(b, 'trunk')
    S = SHOULDER.get('%s%d%d' % (b['sex'], b['fat'], b['muscle']), 100.0)
    rows = {z: sum(low(f, x, z) for x in range(-40, 40) if x < -2 or x > 1) for z in range(place(b, 90, S), place(b, 101, S) + 1)}
    z = max(rows, key=lambda z: (rows[z], z))
    return z if rows[z] >= 4 else None


def trunk_front(b, z):
    c = b['parts']['trunk']['cubes']
    r = c[c[:, 2] == z - 142]
    return -int(r[:, 1].min())


class Outline(Case):
    def key(self, b):
        return '%s%d%d' % (b['sex'], b['fat'], b['muscle'])

    def near_pec_line(self, b, h, S):
        p = pec_line(b)
        return p is not None and BUST_ROWS[0] <= place(b, h, S) - p <= BUST_ROWS[1]

    def test_every_row_matches_method_1(self):
        for b in self.each(CORNERS):
            want, S = M1['edges'][self.key(b)], SHOULDER[self.key(b)]
            for h in range(KNEE_M1, TOP_M1 + 1):
                got = edges(b, h, S)
                for i, what in enumerate(('front edge', 'back edge')):
                    limit = BUST_LIMIT if i == 0 and self.near_pec_line(b, h, S) else LIMIT
                    with self.subTest(body=self.spec, height=h, what=what):
                        self.assertLessEqual(abs(got[i] - want[str(h)][i]), limit, '%d, method 1 has %d' % (got[i], want[str(h)][i]))

    def test_every_row_matches_method_1s_side_picture(self):
        """the back edge and the front edge against the silhouette of method 1's side picture, on every row from the knee to row 100 (the shoulder blades
        and the traps are in the picture)"""
        for b in self.each(CORNERS):
            want, S = PICTURE['edges'][self.key(b)], SHOULDER[self.key(b)]
            for h in range(KNEE_M1, TOP_M1 + 1):
                got = edges(b, h, S)
                for i, what in enumerate(('front edge', 'back edge')):
                    limit = BUST_LIMIT if i == 0 and self.near_pec_line(b, h, S) else LIMIT
                    with self.subTest(body=self.spec, height=h, what=what):
                        self.assertLessEqual(abs(got[i] - want[str(h)][i]), limit, '%d, the picture has %d' % (got[i], want[str(h)][i]))

    def test_no_more_waves_than_method_1s_picture(self):
        """from the belt to row 100 the back edge and the front edge do not change direction more often, and do not fall back deeper, than the most
        wavy of method 1's 8 pictures (corners and bodies between them)"""
        most = {}
        for body, e in PICTURE['edges'].items():
            for i, name in enumerate(('front', 'back')):
                t, d = waves([abs(e[str(h)][i]) for h in range(BELT_M1, TOP_M1 + 1)])
                old = most.get(name, (0, 0))
                most[name] = (max(old[0], t), max(old[1], d))
        for b in self.each(CORNERS + BETWEEN):
            S = SHOULDER.get(self.key(b), 100.0)
            lo = BELT_M1 - KNEE_M1
            for name, edge in zip(('front', 'back'), outline(b, S)):
                t, d = waves(np.abs(edge[lo:]))
                with self.subTest(body=self.spec, edge=name):
                    self.assertLessEqual(t, most[name][0], 'changes direction %d times, method 1 at most %d' % (t, most[name][0]))
                    self.assertLessEqual(d, most[name][1], 'falls back by %d cubes, method 1 at most %d' % (d, most[name][1]))

    def smooth(self, bodies):
        for b in self.each(bodies):
            S = SHOULDER.get(self.key(b), 100.0)
            for name, edge in zip(('front', 'back'), outline(b, S)):
                with self.subTest(body=self.spec, edge=name):
                    self.assertLessEqual(int(np.abs(np.diff(edge)).max()), STEP, 'a step of %s' % np.diff(edge).tolist())
                    self.assertLessEqual(int(np.abs(np.diff(edge, 2)).max()), CURVE, 'a bump or notch %s' % np.diff(edge, 2).tolist())

    def test_the_outline_of_the_corners_is_smooth(self):
        self.smooth(CORNERS)

    def test_the_outline_between_the_corners_is_smooth(self):
        self.smooth(BETWEEN)

    def test_no_tooth_in_the_side_line(self):
        """a tooth is one row that is further out, or further in, than both of its neighbours. None on the front edge from row 52 to row 100, none on the back
        edge from the belt to row 100 (the buttock has its own test). Method 1 has such teeth (D216: copy the look, not the faults)"""
        for b in self.each(CORNERS + BETWEEN):
            S = SHOULDER.get(self.key(b), 100.0)
            for name, edge, first in zip(('front', 'back'), outline(b, S), (52, BELT_M1)):
                e = np.abs(edge)
                for h in range(max(first, KNEE_M1 + 1), TOP_M1):
                    i = h - KNEE_M1
                    with self.subTest(body=self.spec, edge=name, height=h):
                        self.assertFalse((e[i] > e[i - 1] and e[i] > e[i + 1]) or (e[i] < e[i - 1] and e[i] < e[i + 1]),
                                         'row %d is %d, its neighbours %d and %d' % (h, e[i], e[i - 1], e[i + 1]))

    def test_the_buttock_is_round(self):
        """the back edge between rows 53 and 72 stays near its highest reach for at least ROUND_ROWS rows (not a point)"""
        for b in self.each(CORNERS + BETWEEN):
            S = SHOULDER.get(self.key(b), 100.0)
            e = np.abs(outline(b, S)[1])[BUTTOCK_M1[0] - KNEE_M1:BUTTOCK_M1[1] - KNEE_M1 + 1]
            with self.subTest(body=self.spec):
                self.assertGreaterEqual(int((e >= e.max() - 1).sum()), ROUND_ROWS, 'the top of the buttock %s is a point' % e.tolist())

    def test_the_front_goes_back_in_at_the_pec_line(self):
        """the bust (women) and the chest muscle (men with muscle 3 or 4 and fat 0 to 3) are fullest over the pec line of rule 18 and go back in at the line: the
        first row, going down from the fullest part, that is 1 cube less than it is the row of the line or 1 row from it. The line is not moved
        (15 December 2026: the line under the bust and the shape of the bust agreed nowhere in the side view)"""
        bodies = [b for b in CORNERS + BETWEEN + [('M', 150, 4, 1), ('M', 200, 4, 2), ('F', 150, 1, 1), ('F', 200, 4, 0), ('F', 160, 0, 3), ('M', 190, 3, 0)]
                  if b[0] == 'F' or (b[2] >= 3 and b[3] <= 3)]
        for b in self.each(bodies):
            p = pec_line(b)
            with self.subTest(body=self.spec):
                self.assertIsNotNone(p, 'no pec line')
                over = {z: trunk_front(b, z) for z in range(p + 1, p + 7)}
                peak = max(over.values())
                z = min(k for k, v in over.items() if v == peak)         # the lowest row of the fullest part
                while z > p - 8 and trunk_front(b, z) > peak - 1:
                    z -= 1
                self.assertLessEqual(abs(z - p), 1, 'the front goes back in at row %d, the line is at row %d (reach: %s)' % (z, p, [trunk_front(b, k) for k in range(p - 3, p + 7)]))

    def test_no_dent_between_the_chest_and_the_waist(self):
        """15 December 2026 (owner: the pectorals and the ribs are lumpy in the side view). From method 1's row 96 down to row 80 the front reach of the trunk
        never comes out again: the ribs are not further out than the chest. Bodies with fat 2 or more have a belly: the front may come out once (one wide curve)."""
        bodies = CORNERS + BETWEEN + [('M', 150, 4, 0), ('M', 200, 4, 0), ('F', 150, 4, 4), ('F', 200, 0, 0), ('M', 160, 0, 0), ('M', 190, 0, 4), ('F', 190, 4, 0)]
        for b in self.each(bodies):
            S = SHOULDER.get(self.key(b), 100.0)
            top, bottom = place(b, 96, S), place(b, WAIST_M1, S)
            e = [trunk_front(b, z) for z in range(top, bottom - 1, -1)]          # from the top down
            signs = [int(np.sign(y - x)) for x, y in zip(e, e[1:]) if y != x]      # going down: -1 in, +1 out
            valleys = sum(1 for x, y in zip(signs, signs[1:]) if x < 0 < y)       # in, then out again
            with self.subTest(body=self.spec):
                if b['fat'] < 2:
                    self.assertNotIn(1, signs, 'the front comes out again: %s' % e)
                self.assertLessEqual(valleys, 1, 'the front comes out again, more than once: %s' % e)

    def test_the_back_line_changes_direction_only_three_times(self):
        """15 December 2026 (owner: the upper back is wobbly in the side view). From the top of the trunk down to the top of the buttock the back reach goes out
        (neck, shoulders), in (to the small of the back) and out (the seat): at most 2 changes of direction. No 1-cube step out and in again at the upper back."""
        bodies = CORNERS + BETWEEN + [('M', 150, 0, 4), ('M', 200, 0, 4), ('F', 150, 0, 4), ('F', 200, 2, 2), ('M', 160, 4, 0), ('F', 190, 4, 4)]
        for b in self.each(bodies):
            S = SHOULDER.get(self.key(b), 100.0)
            c = b['parts']['trunk']['cubes']
            lo, hi = place(b, BUTTOCK_M1[0], S), place(b, BUTTOCK_M1[1], S)
            top = int(c[:, 2].max()) + 142
            back = {z: int(c[c[:, 2] == z - 142][:, 1].max()) + 1 for z in range(lo, top + 1) if (c[:, 2] == z - 142).any()}
            seat = max((z for z in range(lo, hi + 1) if z in back), key=lambda z: (back[z], z))             # the highest of the top rows of the buttock
            e = [back[z] for z in range(top, seat - 1, -1) if z in back]          # from the top down
            signs = [int(np.sign(y - x)) for x, y in zip(e, e[1:]) if y != x]
            changes = sum(1 for x, y in zip(signs, signs[1:]) if x != y)
            with self.subTest(body=self.spec):
                self.assertLessEqual(changes, 2, 'the back changes direction %d times: %s' % (changes, e))
