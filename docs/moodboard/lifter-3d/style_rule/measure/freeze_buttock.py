"""Rule 19: saves method 1's side profile of the hips (front and back edge of the trunk and the thigh, per row from the thigh to the belt) on the 8 corner
bodies into tests/m1_buttock.json. The module does not read it; only the test does. It reads measure/m1_rows.json:
    uv run --with numpy python -B measure/freeze_buttock.py     (from style_rule/)
Per body (method 1 code = sex, fat, muscle): {height in cubes above the floor: [front edge y, back edge y]}; y is the first and the last cube edge (-Y = front)."""
import json
import os

STYLE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FLOOR = 142
ROWS = range(50, 73)
PARTS = ('torso_belly', 'torso_chest', 'shorts', 'thigh_L')
CORNERS = ('M00', 'M04', 'M40', 'M44', 'F00', 'F04', 'F40', 'F44')


def main():
    with open(os.path.join(STYLE, 'measure', 'm1_rows.json'), encoding='utf-8') as fh:
        rows = json.load(fh)
    out = {}
    for body in CORNERS:
        out[body] = {}
        for h in ROWS:
            found = [rows[body][p][str(h - FLOOR)] for p in PARTS if str(h - FLOOR) in rows[body][p]]
            out[body][str(h)] = [min(r[2] for r in found), max(r[3] for r in found)]
    with open(os.path.join(STYLE, 'tests', 'm1_buttock.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump({'heights': [min(ROWS), max(ROWS)], 'edges': out}, fh, separators=(',', ':'))
    print('tests/m1_buttock.json')


if __name__ == '__main__':
    main()
