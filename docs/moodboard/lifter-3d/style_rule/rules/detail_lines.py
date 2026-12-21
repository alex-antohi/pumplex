"""Rule: detail lines (STYLE-RULE.md, rule 18). Thin lines of a darker or lighter tone of the cube's own colour, as method 1 draws them: sternum, pec line,
chest highlights, navel, abs and belly line on the trunk; the knee marks on the legs; visor tones, glints, mouth and a dark line under the chin on the head.
It sets colour codes only, on cubes that are there: the shape of the body does not change. It runs after the clothes, so a line takes the group of the cube
under it (shirt, shorts or skin) and only changes its column: 0 dark, 1 mid-dark, 2 mid (the plain colour), 3 light, 4 lightest (D204, D203).
Heights are method 1's cubes above the floor times the body's scale; x counts from the middle (the cubes -1 and 0 are the middle pair). Numbers: detail_lines.json."""
import numpy as np

from .. import grid
from . import clothes, colours, corners, head, numbers

_T = numbers('detail_lines')

LADDER_GROUPS = (1, 2, 4, 5, 6)         # skin, hair, shirt, shorts, boots: groups whose columns 0..4 are tones of one colour
MID = 2
VISOR_LIGHT, VISOR_DARK, VISOR_RIM, GLINT = (0, 22), (0, 11), (0, 1), (0, 27)
SIDES = ((-1, -3), (1, 2))              # (direction, first x) of the left and the right side of the middle line: left x = -3, -4 ...; right x = 2, 3 ...
STERNUM_TOP = {'M': 104, 'F': 103}      # method 1's top row of the sternum line
SEAM_DARK_ROWS = 2                      # the dark rows of the seam at the crotch
SEAM_TOP = 69                           # method 1's last row of the seam (the upper hem of the shorts is at 74)
SIDE_LINE_ROW, SPINE_TOP, BLADES = 97, 104, (-6, 5)      # method 1's rows (the row of the chest line on the side, the top row of the spine line) and the x of the blade marks
WAISTBAND_ROWS = 3                      # the light rows of the waistband (method 1's rows)
ABS_GONE = 2                            # the fat number that covers the abs (method 1: M22 and F22 have none)
BELLY_FROM = 0.6                        # the belly fold is drawn from this weight: not yet at fat 2 (method 1: M22 and F22 have none), yes at fat 3
PRESENT = 0.5                           # a line that has less weight than this is not drawn
# side ab lines: method 1's front pictures show them on M04 only (lean and strong man); F04 and the fat bodies have none
SIDE_ABS = {'M': dict(m0f0=0, m4f0=1, m0f4=0, m4f4=0), 'F': dict(m0f0=0, m4f0=0, m0f4=0, m4f4=0)}
SIDE_ABS_ROWS, SIDE_ABS_AT, SIDE_ABS_DARK = 14, (0.65, 0.45), 4     # method 1's rows from the pec line, the share of the half width at the top and at the bottom, the dark rows at the bottom
# the belly fold (method 1, M40 M44 F40 F44): flat in the middle, then the outer part curves UP along the sides of the belly: it goes on over this share of the half width
# (length of the flat part + this) and its outer end is BELLY_RISE rows (method 1's) higher; the rise is the square of the way out (slow at first, steep at the end)
BELLY_OUTER, BELLY_RISE = 0.45, 8
# the pec line of a woman turns up a little at its outer end (method 1, F40 F44; the men's is straight): rise in rows over the last PEC_BEND cubes
WOMEN_RISE, MEN_RISE, MEN_RUN = 5, 3, 3          # the rise of the pec line at its outer end, in rows (method 1's)
PEC_FULL = 2                            # men: from this muscle number the pec line has its full length, almost to the side (method 1, M22)
MEN_RISE_FROM = 0.65                    # a shorter line of a man stays straight: with a rise in the middle of the chest it looks like a breast (owner, 16 December 2026, M22)
LEG_PARTS = {'L': (colours.THIGH_L, colours.SHIN_L), 'R': (colours.THIGH_R, colours.SHIN_R)}


def _k(ctx, z):
    """a row of method 1 (cubes above the floor) -> the row of this body"""
    return int(np.floor(z * ctx.scale + 0.5 + 1e-6))


def _free(ctx, zs):
    """the rows that the stretch leaves empty inside one mark: its method 1 rows `zs` touch each other (they do at 175 cm), so it has no hole at any height"""
    used = {_k(ctx, z) for z in zs}
    return [k for k in range(_k(ctx, min(zs)), _k(ctx, max(zs)) + 1) if k not in used]


class Canvas:
    """reads the front of the parts in a row and sets tones on them"""

    def __init__(self, ctx, parts):
        self.g, self.parts = ctx.grid, parts

    def _mask(self, k):
        return np.isin(self.g.lab[:, :, k], self.parts)

    def front(self, k, x):
        """the grid index (i, j) of the most forward cube of the parts at column x in row k, or None"""
        if not 0 <= k < grid.NZ or not 0 <= x - grid.X0 < grid.NX:
            return None
        js = np.flatnonzero(self._mask(k)[x - grid.X0])
        return (x - grid.X0, int(js[0])) if len(js) else None

    def extent(self, k):
        """(smallest x, largest x) of the parts in row k"""
        xs = np.flatnonzero(self._mask(k).any(1)) if 0 <= k < grid.NZ else []
        return (int(xs[0]) + grid.X0, int(xs[-1]) + grid.X0) if len(xs) else None

    def tone(self, k, x, rank):
        """the front cube of column x gets the column `rank` of its own group"""
        at = self.front(k, x)
        if at and self.g.code[at[0], at[1], k, 0] in LADDER_GROUPS and self.g.code[at[0], at[1], k, 1] <= 4:
            self.g.code[at[0], at[1], k, 1] = rank

    def set(self, k, x, code):
        at = self.front(k, x)
        if at:
            self.g.code[at[0], at[1], k] = code

    def back(self, k, x):
        """the grid index (i, j) of the most backward cube of the parts at column x in row k, or None"""
        if not 0 <= k < grid.NZ or not 0 <= x - grid.X0 < grid.NX:
            return None
        js = np.flatnonzero(self._mask(k)[x - grid.X0])
        return (x - grid.X0, int(js[-1])) if len(js) else None

    def ring(self, k, code, only_groups):
        """every cube of the row (all round, not only the front) whose group is in only_groups gets the code"""
        sel = self._mask(k) & np.isin(self.g.code[:, :, k, 0], only_groups)
        self.g.code[:, :, k][sel] = code

    def side_run(self, k, y_from, y_to, rank):
        """the outermost cubes of the row on the left and on the right side, for the depths y_from .. y_to (cubes, y = 0 is the middle plane), get the column `rank`"""
        mask = self._mask(k)
        cols = np.flatnonzero(mask.any(1))
        lo, hi = (cols[0], cols[-1]) if len(cols) else (0, 0)
        for y in range(y_from, y_to + 1):
            j = y - grid.Y0
            xs = np.flatnonzero(mask[:, j]) if 0 <= j < grid.NY else []
            # at the side (y >= -3) the 2 outermost cubes: a later step (the arm overlap, rule 11) cuts the outermost cube of a few rows at the armpit
            for i in (((xs[0], xs[1], xs[-2], xs[-1]) if y >= -3 and len(xs) > 3 else (xs[0], xs[-1])) if len(xs) else ()):
                if i - lo > 2 and hi - i > 2:                    # only at the side of the trunk: on the rounded front the outermost cube of a depth is far from the edge
                    continue
                if self.g.code[i, j, k, 0] in LADDER_GROUPS and self.g.code[i, j, k, 1] <= 4:
                    self.g.code[i, j, k, 1] = rank

    def front_half(self, k, code, only_groups=None):
        """every cube of the row in front of the middle plane (y < 0) gets the code; only the cubes whose group is in only_groups when given"""
        sel = self._mask(k)
        sel[:, grid.Y0 * -1:] = False
        if only_groups is not None:
            sel &= np.isin(self.g.code[:, :, k, 0], only_groups)
        self.g.code[:, :, k][sel] = code


def _table(sex, key, ctx):
    return float(corners(_T['trunk'][sex][key], ctx.muscle, ctx.fat))


def _side_run(c, k, first_x, direction, length, ranks):
    """tones along one side from first_x outward: ranks(i, length) gives the column of cube i"""
    for i in range(length):
        c.tone(k, first_x + direction * i, ranks(i, length))


def _rise(i, start, run, top, scale):
    """rows up of the cube i of a line that is flat to `start` and then rises by `top` rows (method 1's) over `run` cubes, with the square of the way"""
    if i < start or top <= 0:
        return 0
    return int(np.floor(top * scale * (min(i - start + 1, run) / float(run)) ** 2 + 0.5 + 1e-6))


def _curve_by(c, k, first_x, direction, ups, ranks):
    """a line from first_x outward: the cube i is `ups[i]` rows over row k; where it climbs more than a row between two columns, the column is filled upward
    so that the line has no gaps"""
    prev = ups[0] if ups else 0
    for i, up in enumerate(ups):
        for r in range(min(prev, up), max(prev, up) + 1) if i else (up,):
            c.tone(k + r, first_x + direction * i, ranks(i, len(ups)))
        prev = up


def _curve(c, k, first_x, direction, length, start, run, top, scale, ranks):
    """a line flat at row k to the cube `start`, then rising `top` rows (method 1's) over `run` cubes (see _rise)"""
    _curve_by(c, k, first_x, direction, [_rise(i, start, run, top, scale) for i in range(length)], ranks)


def _line(inner_dark=True, outer_dark=False):
    def ranks(i, n):
        if i == 0 and inner_dark:
            return 0
        if i == n - 1 and outer_dark and n >= 6:
            return 0
        return 1
    return ranks


def trunk(ctx):
    c = Canvas(ctx, [colours.TRUNK])
    sex = ctx.sex
    t = lambda key: _table(sex, key, ctx)
    pec = _k(ctx, t('pec_z'))
    chest = {_k(ctx, SIDE_LINE_ROW)}            # the rows of the chest line: the line round the side, and the pec line in front
    bars = set()                                # the rows of the ab bars
    # sternum: the middle pair, from under the neck, down, with a gap where the pec line crosses; the last row is dark
    n = int(round(t('sternum_len') * ctx.scale))
    top = _k(ctx, STERNUM_TOP[sex])
    for i in range(n):
        k = top - i
        if k in (pec, pec - 1) and i < n - 1:
            continue
        for x in (-1, 0):
            c.tone(k, x, 0 if i == n - 1 else 1)
    # navel: two dark cubes in the middle, a mid-dark pair over them
    if float(corners(_T['trunk'][sex]['navel'], ctx.muscle, ctx.fat)) >= PRESENT:
        k = _k(ctx, t('navel_z'))
        for x in (-1, 0):
            c.tone(k, x, 0)
            c.tone(k + 1, x, 1)
    # pec line (a woman's: the curve under each breast), both sides, from the middle outward. Method 1 (front codes, 6 bodies): the middle pair has a gap of 2 cubes on
    # each side; a woman's line starts at |x| 3 and 4 one row up, is lowest over the breast (|x| 5 to the end of the flat part) and rises at the outer end up
    # to the side of the trunk, WOMEN_RISE rows over about a fifth of the half width; a man's line is straight from |x| 3 and rises MEN_RISE rows over its last 3 cubes.
    # The lowest row is pec_z (rule 20). The painted light bars over the line are not drawn (owner, 15 December 2026: shadows and light come from the lighting).
    cover = float(corners(_T['trunk'][sex]['pec_cover'], min(4.0, ctx.muscle * 4.0 / PEC_FULL) if sex == 'M' else ctx.muscle, ctx.fat))
    ext = c.extent(pec)
    if ext and cover > 0:
        hw = (ext[1] - ext[0] + 1) / 2.0
        if sex == 'F':
            length = int(round(hw - 1)) - 2                 # to |x| = half width - 1
            run, top, lift = max(3, int(round(0.2 * hw))), WOMEN_RISE, 2
        else:
            length = min(int(round(cover * (hw - 2))), int(hw) - 3)
            run, top, lift = MEN_RUN, MEN_RISE if cover >= MEN_RISE_FROM else 0, 0
        ups = [_rise(i, length - run, run, top, ctx.scale) + (1 if i < lift else 0) for i in range(length)]
        chest |= {pec + up for up in ups}
        for d, x0 in SIDES:
            _curve_by(c, pec, x0, d, ups, _line(outer_dark=True))
    # abs: rows under the pec line, each a short dark-ended bar on both sides of the middle line
    rows = int(round(float(corners(_T['trunk'][sex]['abs_n'], ctx.muscle, min(4.0, ctx.fat * 4.0 / ABS_GONE)))))
    if rows:
        first = pec - int(round(t('abs_first_below_pec') * ctx.scale))
        length = int(round(t('abs_len')))
        for i in range(rows):
            bars.add(first - int(round(4 * ctx.scale)) * i)
            for d, x0 in SIDES:
                _side_run(c, first - int(round(4 * ctx.scale)) * i, x0, d, length, _line())
        # the middle line continues from under the pec line to the navel while there are abs
        low = _k(ctx, t('navel_z')) + 2
        for k in range(pec - 2, low - 1, -1):
            for x in (-1, 0):
                c.tone(k, x, 1)
    # the rows that hold a short bar only (z of the finished parts): the shoulder steps do not make these lines longer (arms.widen); a chest line wins
    ctx.short_rows = {k + grid.FLOOR_Z for k in bars - chest}
    # side ab lines: a dark line on each side, about 0.65 of the half width from the middle, from the pec line down; it leans toward the middle (rule 18)
    if rows and float(corners(SIDE_ABS[sex], ctx.muscle, ctx.fat)) >= PRESENT:          # only with abs (M24 has none)
        n = int(round(SIDE_ABS_ROWS * ctx.scale))
        for i in range(n):
            k = pec - i
            ext = c.extent(k)
            if not ext:
                continue
            hw = (ext[1] - ext[0] + 1) / 2.0
            off = int(round(hw * (SIDE_ABS_AT[0] + (SIDE_ABS_AT[1] - SIDE_ABS_AT[0]) * i / max(n - 1, 1))))
            for d, x0 in SIDES:
                c.tone(k, x0 + d * off, 0 if i >= n - SIDE_ABS_DARK else 1)
    # the chest line goes round the side, from the front to the middle plane, on row 97 (method 1's row, on all 8 corners), and ends in a short tick up (the back of
    # the ribs: 2 cubes wide, 3 rows); on the back: the spine (the middle pair, mid-dark 2 rows, dark 3 rows under them) and a short mark of each shoulder blade
    c.side_run(_k(ctx, SIDE_LINE_ROW), -64, 0, 1)                     # on every body: method 1 has it on M00 too
    for k in range(_k(ctx, SIDE_LINE_ROW + 1), _k(ctx, SIDE_LINE_ROW + 3) + 1):
        c.side_run(k, 0, 1, 1)
    for k in _free(ctx, (SIDE_LINE_ROW, SIDE_LINE_ROW + 1)):
        c.side_run(k, 0, 1, 1)
    for i, k in enumerate(range(_k(ctx, SPINE_TOP), _k(ctx, SPINE_TOP) - 5, -1)):
        for x in (-1, 0):
            at = c.back(k, x)
            if at and c.g.code[at[0], at[1], k, 0] in LADDER_GROUPS:
                c.g.code[at[0], at[1], k, 1] = 1 if i < 2 else 0
    for x in BLADES:
        for k in [_k(ctx, SPINE_TOP - 2), _k(ctx, SPINE_TOP - 3)] + _free(ctx, (SPINE_TOP - 3, SPINE_TOP - 2)):
            at = c.back(k, x)
            if at and c.g.code[at[0], at[1], k, 0] in LADDER_GROUPS:
                c.g.code[at[0], at[1], k, 1] = 1
    # belly line: a long bar over the belt on fat bodies: flat half way out, then curving up along the sides of the belly (rule 18)
    cover = t('belly_cover')
    if cover >= BELLY_FROM:
        k = _k(ctx, t('belly_z'))
        ext = c.extent(k)
        if ext:
            hw = (ext[1] - ext[0] + 1) / 2.0
            inner = int(round(cover * 0.5 * hw))
            length = inner + int(round(BELLY_OUTER * hw))
            run = length - inner
            for d, x0 in SIDES:
                _curve(c, k, x0, d, length, inner, run, BELLY_RISE, ctx.scale, lambda i, n: 0 if i in (0, inner - 1) else 1)


def legs(ctx):
    K = _T['knee']
    patch = int(round(K['patch_width'][0] + (K['patch_width'][1] - K['patch_width'][0]) * ctx.fat / 4.0))
    for side, sign in (('L', -1), ('R', 1)):           # the left leg is at x < 0
        c = Canvas(ctx, LEG_PARTS[side])
        rows = {z: c.extent(_k(ctx, z)) for z in set(K['tick_rows'] + K['outer_rows'] + K['patch_rows'] + K['cap_rows'])}
        if any(e is None for e in rows.values()):
            continue
        toward = -sign                                  # from the outer edge toward the middle of the leg
        # the marks start one column in from the outer edge, so that the edge cube (its side face shows in the side view) stays plain; the next cube still shows a little: a cube has one colour on all its faces
        outer = lambda z: (rows[z][0] if sign < 0 else rows[z][1]) + toward
        inner = lambda z: rows[z][1] if sign < 0 else rows[z][0]
        for z in K['tick_rows']:
            for i in (0, 1):
                c.tone(_k(ctx, z), outer(z) + toward * i, 0)
        for z in K['outer_rows']:
            c.tone(_k(ctx, z), outer(z), 0)
        c.tone(_k(ctx, K['outer_rows'][1]), outer(K['outer_rows'][1]) + toward, 1)
        for z in K['patch_rows']:
            for i in range(patch):
                c.tone(_k(ctx, z), outer(z) + toward * (2 + i), 3)
        for z in K['tick_rows']:
            c.tone(_k(ctx, z), inner(z) - toward * K['inner_offset'], 0)
        for z in K['cap_rows']:
            c.tone(_k(ctx, z), (outer(z) + inner(z)) // 2, 1)
        # the rows between, where the stretch leaves one empty (none at 175 cm): each column of a mark goes on in its own tone
        def at(k):
            e = c.extent(k)
            return e and ((e[0] if sign < 0 else e[1]) + toward, e[1] if sign < 0 else e[0])      # (outer column, inner edge) in row k
        for zs, place, rank in ((K['outer_rows'] + K['tick_rows'], lambda o, i: [o], 0),
                                ((K['outer_rows'][1], K['tick_rows'][0]), lambda o, i: [o + toward], 0),
                                (K['tick_rows'], lambda o, i: [i - toward * K['inner_offset']], 0),
                                (K['patch_rows'], lambda o, i: [o + toward * (2 + n) for n in range(patch)], 3),
                                (K['cap_rows'], lambda o, i: [(o + i) // 2], 1)):
            for k in _free(ctx, zs):
                if at(k):
                    for x in place(*at(k)):
                        c.tone(k, x, rank)


def face(ctx):
    sex = ctx.sex
    H = _T['head'][sex]
    top = ctx.top
    c = Canvas(ctx, [colours.HEAD])
    row = lambda d: top - 1 - d
    v0 = H['visor_d0']
    c.front_half(row(v0 - 1), VISOR_RIM, only_groups=(1, 2))        # dark rim over the visor (hair or the skin of the fringe)
    c.front_half(row(v0), VISOR_LIGHT, only_groups=(0,))            # light top of the visor
    lo, hi = H['blue_inner']
    k = row(v0 + 2)                                                 # blue at the sides, the visor colour in the middle
    sel = np.isin(c.g.lab[:, :, k], [colours.HEAD]) & (c.g.code[:, :, k, 0] == 0)
    sel[:, grid.Y0 * -1:] = False
    xs = np.arange(grid.NX) + grid.X0
    sel &= ((xs < lo) | (xs > hi))[:, None]
    c.g.code[:, :, k][sel] = VISOR_DARK
    for x in H['glints']:
        at = c.front(row(v0 + 1), x)
        if at and c.g.code[at[0], at[1], row(v0 + 1), 0] == 0:
            c.g.code[at[0], at[1], row(v0 + 1)] = GLINT
    c.front_half(row(v0 + 3), VISOR_RIM, only_groups=(0, 1, 2))     # dark rim under the visor
    for x, code in H['mouth'].items():
        c.set(row(H['mouth_d']), int(x), code)
    for d in H['blush_d']:
        for x in H['blush']:
            c.set(row(d), x, (0, 29))
    first_neck = top - head.HEAD_ROWS[sex] - 1                      # the neck is under the head: its first two rows are the line under the chin
    for k in (first_neck, first_neck - 1):
        c.front_half(k, (1, 0), only_groups=(1,))


def shorts(ctx):
    """the hem and the middle seam of the shorts (rule 18), as method 1 draws them: the row of the lower hem is the darkest tone of the shorts, the skin row under it
    is dark, the first 2 rows of the crotch are dark on the middle pair, and a mid-dark seam on the middle pair goes up from there to 5 rows under the upper hem"""
    low, high = clothes.hems(ctx)
    hem = int(np.ceil(low - 0.5))                                     # the first row of the shorts
    crotch = int(np.ceil(ctx.lm['crotch'] - 0.5))                     # the first row with a cube on the middle line
    legs = Canvas(ctx, [colours.THIGH_L, colours.THIGH_R])
    legs.ring(hem, (colours.BOTTOM[0], 0), (colours.BOTTOM[0],))              # all round the leg, as method 1 (front, back and both sides)
    legs.ring(hem - 1, (colours.SKIN[0], 0), (colours.SKIN[0],))
    c = Canvas(ctx, [colours.TRUNK])
    # the waistband: the top 3 rows of the shorts are the light tone, the row under them the mid-dark tone, all round the body (method 1, all 8 corners: rows 71 to 73
    # light, row 70 mid-dark; the top row of the shorts is 73)
    top = int(np.ceil(high - 0.5)) - 1
    n = max(1, int(round(WAISTBAND_ROWS * ctx.scale)))
    for k in range(top, top - n, -1):
        c.ring(k, (colours.BOTTOM[0], 3), (colours.BOTTOM[0],))
    c.ring(top - n, (colours.BOTTOM[0], 1), (colours.BOTTOM[0],))
    for k in range(crotch, crotch + SEAM_DARK_ROWS):
        for x in (-1, 0):
            c.tone(k, x, 0)
    for k in range(crotch + SEAM_DARK_ROWS, _k(ctx, SEAM_TOP) + 1):
        for x in (-1, 0):
            c.tone(k, x, 1)


def apply(ctx):
    trunk(ctx)
    legs(ctx)
    shorts(ctx)
    face(ctx)
