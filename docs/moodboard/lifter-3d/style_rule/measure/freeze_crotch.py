"""Measures method 1's crotch and the lines of its shorts on the 8 corner bodies and writes tests/m1_crotch.json. From style_rule/:
    uv run python -B measure/freeze_crotch.py
The crotch row is the lowest row (cubes above the floor) in which a cube is on the middle line (x -1 or 0): under it the two legs are apart.
The lines: the lower hem (dark row of the shorts, the shadow row of skin under it), the dark pair at the crotch, the middle seam (rank 1 over it).
It reads measure/m1_front.json (made by dump_m1_front.py, Blender). The module reads neither file. Method 1 body code = sex, fat, muscle."""
import json
import os

STYLE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FLOOR = 142
SHORTS = {'361f5c': 0, '593597': 1, '7b4fd0': 2, 'ad8ed6': 3}          # the ladder of the shorts: dark ... light
SKIN = {'5e3548': 0, '8c605c': 1, 'd39a6a': 2, 'e4bc97': 3, 'f6dcc0': 4}
PARTS = ('shorts', 'torso_belly', 'torso_chest', 'thigh_L')

with open(os.path.join(STYLE, 'measure', 'm1_front.json'), encoding='utf-8') as fh:
    data = json.load(fh)
out = {}
for body, parts in data.items():
    cells = {}
    for p in PARTS:
        for k, v in parts[p].items():
            x, z = map(int, k.split(','))
            if (x, z + FLOOR) not in cells or v[0] < cells[(x, z + FLOOR)][0]:
                cells[(x, z + FLOOR)] = v
    crotch = min(z for (x, z) in cells if x in (-1, 0))
    hem = crotch - 1
    sh = lambda x, z: SHORTS.get(cells.get((x, z), (0, ''))[1])
    sk = lambda x, z: SKIN.get(cells.get((x, z), (0, ''))[1])
    outer = [x for (x, z) in cells if z == hem and x <= -2]
    shorts_rows = sorted({z for (x, z) in cells if SHORTS.get(cells[(x, z)][1]) is not None and z >= hem})
    top = max(z for z in shorts_rows if sh(-5, z) is not None and z < 72) if shorts_rows else hem
    out[body] = dict(
        crotch=crotch, hem_row=hem,
        hem_dark=round(sum(sh(x, hem) == 0 for x in outer) / len(outer), 3),                     # share of the hem row that is the darkest tone
        shadow_dark=round(sum(sk(x, hem - 1) == 0 for x in outer) / len(outer), 3),               # and of the skin row under it
        crotch_pair=[[sh(x, crotch + i) for x in (-1, 0)] for i in (0, 1)],                        # the ranks of the cubes at the crotch
        seam=[sh(-1, z) for z in range(crotch + 2, crotch + 11)])                                  # the ranks on the line x = -1 over them
with open(os.path.join(STYLE, 'tests', 'm1_crotch.json'), 'w', encoding='utf-8', newline='\n') as fh:
    json.dump({'note': 'method 1 crotch row and shorts lines (cubes above the floor) per body code (sex, fat, muscle); measure/freeze_crotch.py', 'bodies': out}, fh, indent=1)
for b, v in out.items():
    print(b, v)
