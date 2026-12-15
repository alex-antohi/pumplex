"""Measures method 1's detail lines (rule 17) once and saves the numbers: rules/detail_lines.json (what the module reads) and
tests/m1_detail.json (what the tests compare with). Input: measure/m1_front.json (made by dump_m1_front.py, Blender). The module reads none of these method 1 files.
Run from docs/moodboard/lifter-3d/:   uv run --with numpy python -B style_rule/measure/freeze_detail.py
Method 1 body code = sex, fat, muscle (M04 = fat 0, muscle 4). The tables use the module's keys m<muscle>f<fat>.
Heights are method 1's cubes above the floor (z + 142); x is in cubes from the middle (the cubes -1 and 0 are the middle pair)."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
RULES = os.path.join(os.path.dirname(HERE), 'rules')
TESTS = os.path.join(os.path.dirname(HERE), 'tests')
FLOOR = 142

SHIRT = {'4f4164': 0, '8672a5': 1, 'c9b8e8': 2, 'decfe5': 3, 'eae0ee': 4}       # method 1's shirt tones = ranks 0..4 of the shirt ladder
SKIN = {'5e3548': 0, '8c605c': 1, 'd39a6a': 2, 'e4bc97': 3, 'f6dcc0': 4}
CORNER = {'M00': 'm0f0', 'M04': 'm4f0', 'M40': 'm0f4', 'M44': 'm4f4', 'F00': 'm0f0', 'F04': 'm4f0', 'F40': 'm0f4', 'F44': 'm4f4'}
# hexes of method 1's colours -> the palette code (group, column) of the app's lifter art (assets/body/lifter/palette.png, art.json)
FIXED = {'1a1033': (0, 1), '2a0e1f': (0, 2), '43182e': (0, 4), '3681b2': (0, 11), '3fd2ff': (0, 18), '88dff3': (0, 22), 'ffffff': (0, 27),
         'a83c66': (0, 28), 'd98a8a': (0, 29)}


def front(data, body, parts):
    """{(x, z above floor): hex} of the most forward face of each cell"""
    cells = {}
    for p in parts:
        for k, v in data[body][p].items():
            x, z = map(int, k.split(','))
            key = (x, z + FLOOR)
            if key not in cells or v[0] < cells[key][0]:
                cells[key] = v
    return {k: v[1] for k, v in cells.items()}


def trunk(data, body):
    g = {k: SHIRT.get(v) for k, v in front(data, body, ('torso_chest', 'torso_belly')).items()}
    ext = {}
    for (x, z) in g:
        a = ext.setdefault(z, [x, x])
        a[0], a[1] = min(a[0], x), max(a[1], x)
    rank = lambda x, z: g.get((x, z))
    hw = lambda z: (ext[z][1] - ext[z][0] + 1) / 2.0
    dark = lambda z: sorted(x for x in range(ext[z][0], ext[z][1] + 1) if rank(x, z) is not None and rank(x, z) <= 1)

    # pec line: the row (93..100) with most dark cells outside the middle
    pec_z = max(range(100, 92, -1), key=lambda z: (len([x for x in dark(z) if x < -2 or x > 1]), z))
    n = len([x for x in dark(pec_z) if x < -2 or x > 1])
    pec_cover = round(n / (2.0 * (hw(pec_z) - 2)), 2) if n >= 8 else 0.0
    # chest highlights: rows above the pec line with light cells
    light = {z: len([x for x in range(ext[z][0], ext[z][1] + 1) if (rank(x, z) or 0) >= 3 and abs(x + 0.5) > 3]) for z in range(pec_z + 1, pec_z + 5)}
    hl_rows = [z for z, c in light.items() if c >= 6]
    hl_cover = round(sum(light[z] for z in hl_rows) / len(hl_rows) / (2.0 * (hw(hl_rows[0]) - 2)), 2) if hl_rows else 0.0
    # sternum: from the top, the middle pair dark, gaps up to 5 rows
    s_top = 104 if body[0] == 'M' else 103
    s_len, z, gap = 0, s_top, 0
    while z > 78 and gap <= 5:
        if any(rank(x, z) is not None and rank(x, z) <= 1 for x in (-1, 0)):
            s_len, gap = s_top - z + 1, 0
        else:
            gap += 1
        z -= 1
    if s_len < 2:
        s_len = 0
    # navel: the lowest dark middle pair between 78 and 86
    navel = [z for z in range(86, 78, -1) if all(rank(x, z) == 0 for x in (-1, 0))]
    navel_z = min(navel) if navel else 0
    # abs: rows 2 to 16 under the pec line with a dark run (inner end) and 3+ mid-dark cells beside the middle line
    abs_rows = []
    for z in range(pec_z - 2, pec_z - 17, -1):
        left = [x for x in range(-9, -2) if rank(x, z) is not None and rank(x, z) <= 1]
        if len(left) >= 5 and -3 in left:
            abs_rows.append(z)
    abs_len = max([len([x for x in range(-9, -2) if rank(x, z) is not None and rank(x, z) <= 1]) for z in abs_rows] or [0])
    # belly line: a long dark run 17 to 21 rows under the pec line
    belly = [z for z in range(pec_z - 17, pec_z - 22, -1) if len([x for x in range(-20, -2) if rank(x, z) is not None and rank(x, z) <= 1]) >= 8]
    return dict(pec_z=pec_z, pec_cover=pec_cover, hl_top=max(hl_rows) if hl_rows else 0, hl_cover=hl_cover, sternum_len=s_len, navel_z=navel_z,
                abs_n=len(abs_rows), abs_first_below_pec=pec_z - abs_rows[0] if abs_rows else 0, abs_len=abs_len,
                belly_z=belly[0] if belly else 0, belly_cover=1.0 if belly else 0.0)


def head(data, body):
    """what the front of a head shows (x from the middle, d = rows under the top of the head): the visor rows, the glints, the mouth, the blush"""
    cells = front(data, body, ('M04_head',))
    top = max(z for _, z in cells)
    v0 = top - max(z for (x, z), c in cells.items() if c == '88dff3')          # d of the light row of the visor
    row = lambda d: {x: c for (x, z), c in cells.items() if z == top - d}
    cyan, blue = row(v0 + 1), row(v0 + 2)
    mouth = row(v0 + 9)
    return dict(visor_d0=v0,
                glints=sorted(x for x, c in cyan.items() if c == 'ffffff'),
                blue_inner=[min(x for x, c in blue.items() if c == '3fd2ff'), max(x for x, c in blue.items() if c == '3fd2ff')],
                mouth_d=v0 + 9, mouth={str(x): FIXED[c] for x, c in sorted(mouth.items()) if c in FIXED and c != '3fd2ff'},
                blush_d=[v0 + 6, v0 + 7], blush=sorted({x for d in (v0 + 6, v0 + 7) for x, c in row(d).items() if c == 'd98a8a'}))


TRUNK_KEYS = ('pec_z', 'pec_cover', 'hl_top', 'hl_cover', 'sternum_len', 'navel_z', 'abs_n', 'abs_first_below_pec', 'abs_len', 'belly_z', 'belly_cover')
HEIGHTS = ('pec_z', 'hl_top', 'navel_z', 'abs_first_below_pec', 'abs_len', 'belly_z')
# the knee, read off method 1's left leg on the 8 bodies (rows are cubes above the floor; x counts from the outer edge of the leg): a dark 2 x 2 mark on the
# outer edge, a light patch beside it (3 to 4 cubes on lean legs, 0 to 2 on fat legs), a dark cube near the inner edge, a mid-dark cube in the middle of the knee cap
KNEE = dict(tick_rows=[39, 40], outer_rows=[37, 38], patch_rows=[38, 39, 40], patch_width=[4, 0], inner_offset=2, cap_rows=[37, 38])


def main():
    with open(os.path.join(HERE, 'm1_front.json'), encoding='utf-8') as fh:
        data = json.load(fh)
    measured = {b: trunk(data, b) for b in data}
    heads = {'M': head(data, 'M00'), 'F': head(data, 'F00')}
    for sex in 'MF':        # the same head details at every muscle and fat (fat widens the face; the visor and the mouth stay; the glints of fat heads move a little at the sides: the fat 0 head is the table)
        for b in (sex + '04', sex + '40', sex + '44'):
            other = head(data, b)
            assert other['mouth'] == heads[sex]['mouth'] and other['blue_inner'] == heads[sex]['blue_inner'], b
    with open(os.path.join(TESTS, 'm1_detail.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(dict(trunk=measured, head=heads), fh, indent=1)
    table = dict(head=heads, knee=KNEE, trunk={})
    for sex in 'MF':
        t = {}
        for key in TRUNK_KEYS:
            vals = {CORNER[sex + c]: measured[sex + c][key] for c in ('00', '04', '40', '44')}
            if key in HEIGHTS:      # a height is 0 where the body has no such line: use the mean of the bodies that have it
                have = [v for v in vals.values() if v]
                vals = {k: v or round(2 * sum(have) / len(have)) / 2 for k, v in vals.items()}
            t[key] = vals
        t['navel'] = {CORNER[sex + c]: 1 if measured[sex + c]['navel_z'] else 0 for c in ('00', '04', '40', '44')}
        table['trunk'][sex] = t
    with open(os.path.join(RULES, 'detail_lines.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(table, fh, indent=1)
    print('detail_lines.json and tests/m1_detail.json written')


if __name__ == '__main__':
    main()
