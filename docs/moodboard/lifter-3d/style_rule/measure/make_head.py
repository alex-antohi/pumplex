"""Makes rules/head.json and tests/m1_neck_outline.json (STYLE-RULE.md, rule 14). From docs/moodboard/lifter-3d/:
    uv run --with numpy python -B style_rule/measure/make_head.py
It reads measure/m1_head.json (method 1's head of the bodies M00 and F00, cubes with colours: dump_head.py) and measure/m1_neck.json (the outline of
the head object on the 8 corner bodies: dump_neck.py). The module itself reads neither of them when it builds a body.

head.json, by sex:
  rows[down]   the head of fat 0: per row under the top, [[y, x0, x1 (exclusive)], ...]
  box0, box4   per row the outline box [x0, x1, y0, y1] of the fat 0 head and of the fat 4 head (muscle 0: method 1's head does not follow muscle)
  visor        the rows of the visor
  front, side  method 1's painted lines on the front (hair strands, fringe, nose) and on the side (ear, hair line, visor tones) of the head
  neck         the neck box [x0, x1, y0, y1] at the 4 corners (m0f0, m4f0, m0f4, m4f4): the median over the neck rows
tests/m1_head_side.json: per sex, the cubes of the ear (code (0, 0)) and of the hair on the side of method 1's head under the visor: [row under the top, y]; the hair strands and the nose on the front: [row, x].
tests/m1_neck_outline.json: per corner body, per row (down from the top), [width, front reach, back reach] of method 1's head and neck."""
import json
import os

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
RULE = os.path.dirname(HERE)
HEAD_ROWS = {'M': 24, 'F': 22}              # rows of the head above the neck (method 1); the neck is under them
NECK_ROWS = 5                               # method 1's neck rows (the sixth row is the trunk's)
# method 1 body code = sex, fat, muscle; the rule's corner keys are m<muscle>f<fat>
CORNER = {'M00': 'm0f0', 'M04': 'm4f0', 'M40': 'm0f4', 'M44': 'm4f4', 'F00': 'm0f0', 'F04': 'm4f0', 'F40': 'm0f4', 'F44': 'm4f4'}


def cls(c):
    r, g, b = c
    if (b > r * 1.2 and b > 0.2) or (r > 0.9 and g > 0.9) or (r > 0.9 and g < 0.4):
        return 'V'
    return 'S' if r > 0.2 and r > g * 1.35 and r > b * 1.8 else 'H'


def head_rows(body):
    """{down: [x0, x1, y0, y1]} of the head object of one body"""
    h = body['M04_head']
    top = max(int(z) for z in h)
    return {top - int(z): v for z, v in h.items()}


def base_head(sex, m1):
    cells = np.array(m1[sex]['cells'])
    pal = m1[sex]['palette']
    top = int(cells[:, 2].max())
    rows, klass = [], {}
    for down in range(HEAD_ROWS[sex]):
        r = cells[cells[:, 2] == top - down]
        ys = []
        for y in range(int(r[:, 1].min()), int(r[:, 1].max()) + 1):
            ry = r[r[:, 1] == y]
            if len(ry):
                ys.append([y, int(ry[:, 0].min()), int(ry[:, 0].max()) + 1])
        rows.append(ys)
        klass[down] = {x: cls(pal[int(r[r[:, 0] == x][r[r[:, 0] == x][:, 1].argmin()][3])]) for x in range(int(r[:, 0].min()), int(r[:, 0].max()) + 1)}
    visor = [d for d in range(HEAD_ROWS[sex]) if sum(v == 'V' for v in klass[d].values()) > 0.8 * len(klass[d])]
    v0, v1 = visor[0], visor[-1] + 1
    return dict(rows=rows, visor=[v0, v1])


def code_table(art):
    """[(group, column), linear colour] of the colours of method 1's art (pilot/M04/art.json), for turning a head colour into a colour code"""
    lin = lambda v: ((v / 255 + 0.055) / 1.055) ** 2.4 if v / 255 > 0.04045 else v / 255 / 12.92
    return [((int(g), i), np.array([lin(x) for x in c])) for g in '012' for i, c in enumerate(art['rgb'][g]) if c]


def plain(code):
    """a painted detail keeps its code; a tone of skin or hair (a shadow: the light makes those) is the plain skin or hair code"""
    g, c = code
    if g == 1 and c != 0:
        return (1, 2)
    if g == 2 and c != 0:
        return (2, 2)
    return code


def side_table(sex, m1, art):
    """the codes of the side of the head, [row][y - y0] as group * 32 + column, -1 for no cube: the cube at the end of the x range of each (row, y).
    The two sides are the same once the shadows are taken out (checked)."""
    cells = np.array(m1[sex]['cells'])
    pal = m1[sex]['palette']
    table = code_table(art)
    top = int(cells[:, 2].max())
    y0, y1 = int(cells[:, 1].min()), int(cells[:, 1].max())
    out = {}
    for sign in (1, -1):
        rows = []
        for d in range(HEAD_ROWS[sex]):
            r = cells[cells[:, 2] == top - d]
            row = []
            for y in range(y0, y1 + 1):
                ry = r[r[:, 1] == y]
                if not len(ry):
                    row.append(-1)
                    continue
                c = ry[ry[:, 0].argmax()] if sign > 0 else ry[ry[:, 0].argmin()]
                col = np.array(pal[int(c[3])])
                g, i = plain(min(table, key=lambda t: (np.abs(t[1] - col).sum(), t[0][0] == 0))[0])
                row.append(g * 32 + i)
            rows.append(row)
        out[sign] = rows
    # the two sides differ in 6 or 7 cubes (glints on the visor, a sideburn pixel): the rule uses one side for both
    diff = [(d, y0 + i, a, b) for d, (ra, rb) in enumerate(zip(out[1], out[-1])) for i, (a, b) in enumerate(zip(ra, rb)) if a != b]
    print(sex, 'cubes that differ between the two sides:', len(diff))
    return dict(y0=y0, rows=out[1])


def front_table(sex, m1, art, v0, v1):
    """method 1's painted lines on the front of the head, as {'x0': [first x of each row], 'rows': [[code or -1 per x]]} (code = group * 32 + column):
    rows above the visor rim: skin and hair as they are (a tone of skin is plain skin), the hair strands ((2, 1), (2, 3) and the dark (2, 0): not the outer
    3 columns of a row, where the light shapes the hair, and no cube without a neighbour of the strands); the 5 rows under the visor band: the nose, the
    dark skin lines (1, 0) and (1, 1) in the middle (x from -2 to 2). The rest is -1: nothing painted."""
    cells = np.array(m1[sex]['cells'])
    pal = m1[sex]['palette']
    table = code_table(art)
    top = int(cells[:, 2].max())
    rows, x0s = [], []
    for d in range(HEAD_ROWS[sex]):
        r = cells[cells[:, 2] == top - d]
        lo, hi = int(r[:, 0].min()), int(r[:, 0].max())
        line = {}
        for x in range(lo, hi + 1):
            rx = r[r[:, 0] == x]
            f = rx[rx[:, 1].argmin()]
            col = np.array(pal[int(f[3])])
            line[x] = min(table, key=lambda t: (np.abs(t[1] - col).sum(), t[0][0] == 0))[0]
        out = {x: -1 for x in line}
        if d <= v0 - 2:
            ends = (lo, lo + 1, hi - 1, hi)            # the outer 2 columns show the side of the head: the side table paints them
            strand = {x for x, c in line.items() if c in ((2, 1), (2, 3), (2, 0)) and lo + 3 <= x <= hi - 3}
            for x, c in line.items():
                g = c[0]
                if x in ends:
                    continue
                out[x] = (32 if c == (1, 0) else 32 + 2) if g == 1 else 2 * 32 + (c[1] if x in strand else 2) if g == 2 else -1
        elif v1 < d <= v1 + 5:
            for x, c in line.items():
                if c in ((1, 0), (1, 1)) and -2 <= x <= 2:
                    out[x] = c[0] * 32 + c[1]
        rows.append([out[x] for x in range(lo, hi + 1)])
        x0s.append(lo)
    # a strand cube must touch another strand cube (8 neighbours): no loose single cubes
    def at(d, x):
        i = x - x0s[d] if 0 <= d < len(rows) else -1
        return rows[d][i] if 0 <= i < len(rows[d]) else -1
    for d in range(v0 - 1):
        for i, v in enumerate(rows[d]):
            same = (2 * 32, 2 * 32 + 1, 2 * 32 + 3) if v // 32 == 2 else (v,)
            if v in (32, 2 * 32, 2 * 32 + 1, 2 * 32 + 3) and not any(at(d + a, x0s[d] + i + b) in same for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b):
                rows[d][i] = 2 * 32 + 2 if v // 32 == 2 else 32 + 2
    return dict(x0=x0s, rows=rows)


def main():
    with open(os.path.join(HERE, 'm1_head.json'), encoding='utf-8') as fh:
        m1 = json.load(fh)
    with open(os.path.join(HERE, 'm1_neck.json'), encoding='utf-8') as fh:
        neck = json.load(fh)
    out = {'note': 'Made by measure/make_head.py. rows[down] = [[y, x0, x1 (exclusive)], ...] of method 1\'s fat 0 head; box0 and box4 = its outline box '
                   'per row at fat 0 and fat 4; neck = the neck box at the 4 corners.'}
    outline = {}
    with open(os.path.join(HERE, '..', '..', 'blender', 'pilot', 'M04', 'art.json'), encoding='utf-8') as fh:
        art = json.load(fh)
    for sex in 'MF':
        n = HEAD_ROWS[sex]
        h0, h4 = head_rows(neck[sex + '00']), head_rows(neck[sex + '40'])
        out[sex] = dict(base_head(sex, m1), box0=[h0[d] for d in range(n)], box4=[h4[d] for d in range(n)], neck={}, side=side_table(sex, m1, art))
        out[sex]['front'] = front_table(sex, m1, art, *out[sex]['visor'])
        for code, key in CORNER.items():
            if code[0] != sex:
                continue
            h = head_rows(neck[code])
            rows = [h[d] for d in range(n, n + NECK_ROWS)]
            out[sex]['neck'][key] = [int(np.median([r[i] for r in rows])) for i in range(4)]
            outline[code] = {str(d): [v[1] - v[0], -v[2], v[3]] for d, v in h.items() if d < n + NECK_ROWS}
        print(sex, 'visor', out[sex]['visor'], 'neck', out[sex]['neck'])
    with open(os.path.join(RULE, 'rules', 'head.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(out, fh, separators=(',', ':'))
    side = {}
    for sex in 'MF':
        t = out[sex]
        v1 = t['visor'][1]
        cells = lambda test: [[d, t['side']['y0'] + i] for d, row in enumerate(t['side']['rows']) if d > v1 for i, v in enumerate(row) if v >= 0 and test(v)]
        fr = t['front']
        pick = lambda codes: [[d, fr['x0'][d] + i] for d, row in enumerate(fr['rows']) for i, v in enumerate(row) if v in codes]
        side[sex] = dict(v1=v1, ear=cells(lambda v: v == 0), hair=cells(lambda v: v // 32 == 2),
                         strands=pick((2 * 32, 2 * 32 + 1, 2 * 32 + 3)), nose=pick((32, 33)))
    with open(os.path.join(RULE, 'tests', 'm1_head_side.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(side, fh, separators=(',', ':'))
    with open(os.path.join(RULE, 'tests', 'm1_neck_outline.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(outline, fh, separators=(',', ':'))
    print('written')


if __name__ == '__main__':
    main()
