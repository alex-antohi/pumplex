"""Rule 20: saves method 1's side outline (the front and back edge of the trunk with its shoulder blades and traps, and the left thigh, every row from the knee to row 100) of the 8 corner
bodies. Reads measure/m1_rows.json. Writes:
    tests/m1_outline.json    the raw edges {body: {height: [front y, back y]}} (y of the first and last cube edge, -Y = front), for the tests
    rules/outline.json       the same, smoothed along the height, as front and back reach per sex and corner (the module reads this one)
Run:  uv run --with numpy --with scipy python -B measure/freeze_outline.py     (from style_rule/)
Method 1 body code = sex, fat, muscle; the corner names are the module's (m<muscle>f<fat>)."""
import json
import os

import numpy as np
from scipy.ndimage import gaussian_filter1d, grey_dilation

STYLE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FLOOR = 142
HEIGHTS = list(range(37, 101))                 # method 1 rows (cubes above the floor): the knee row up to the top of the shoulder block
PARTS = ('torso_belly', 'torso_chest', 'shorts', 'thigh_L', 'blade_L', 'trap_L')      # blade_L, trap_L: the shoulder blades and the traps show in the side view
CORNERS = {'m0f0': '00', 'm4f0': '04', 'm0f4': '40', 'm4f4': '44'}      # method 1 code = sex, fat, muscle
SMOOTH = 1.5                                   # rows (gaussian): takes the teeth (1 row spikes and steps) out of method 1's own rows
BUTTOCK = (53, 66)                             # method 1 rows where the back edge is the buttock: it is widened (dilation of 5 rows) before the gaussian, so the top is round, not a point
BUTTOCK_RAMP = 6                               # rows over which the buttock treatment fades in and out


def smooth(a, back):
    base = gaussian_filter1d(a, SMOOTH, mode='nearest')
    if not back:
        return base
    round_top = gaussian_filter1d(grey_dilation(a, size=5, mode='nearest'), SMOOTH, mode='nearest')
    w = np.array([np.clip(min(h - (BUTTOCK[0] - BUTTOCK_RAMP), (BUTTOCK[1] + BUTTOCK_RAMP) - h) / BUTTOCK_RAMP, 0, 1) for h in HEIGHTS])
    return w * round_top + (1 - w) * base


def main():
    with open(os.path.join(STYLE, 'measure', 'm1_rows.json'), encoding='utf-8') as fh:
        rows = json.load(fh)
    raw, table = {}, {'heights': HEIGHTS}
    for sex in 'MF':
        table[sex] = {}
        for corner, code in CORNERS.items():
            body = sex + code
            edges = []
            for h in HEIGHTS:
                found = [rows[body][p][str(h - FLOOR)] for p in PARTS if str(h - FLOOR) in rows[body][p]]
                edges.append([min(r[2] for r in found), max(r[3] for r in found)])
            raw[body] = {str(h): e for h, e in zip(HEIGHTS, edges)}
            a = np.array(edges, float)
            table[sex][corner] = {'front': [round(float(v), 3) for v in smooth(-a[:, 0], False)],
                                  'back': [round(float(v), 3) for v in smooth(a[:, 1], True)]}
    with open(os.path.join(STYLE, 'tests', 'm1_outline.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump({'heights': HEIGHTS, 'edges': raw}, fh, separators=(',', ':'))
    with open(os.path.join(STYLE, 'rules', 'outline.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(table, fh, separators=(',', ':'))
    print('tests/m1_outline.json, rules/outline.json')


if __name__ == '__main__':
    main()
