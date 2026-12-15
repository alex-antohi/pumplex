"""Rule 9 (arm widths, 15 December 2026): method 1's front width of the arm, in cubes, row by row, from the elbow to the top of the arm. Reads
measure/m1_front_limbs.json (parts shoulder_L, upper_L, fore_L, hand_L of the 8 corners) and saves
  rules/arm_width.json     what the module reads: by sex and corner (m<muscle>f<fat>) the width of each row, made soft (see below)
  tests/m1_arm_width.json  what the tests compare with: the raw widths, and the 8 corners' rows
    uv run --with numpy --with scipy python -B measure/freeze_arm_width.py     (from style_rule/)
The forearm (table 'fore', its own heights): the widths of fore_L, a gaussian (sigma 2 rows), then one hump: from the wrist up the width only grows to its fullest row
(just under the elbow), then only gets narrower to the elbow (the widths change direction only at the elbow, the forearm and the wrist).
Soft: from the elbow up a row is never narrower than the one under it (the shoulder is the widest place, nothing is lumpy in the upper arm), then a gaussian
along the height (sigma 1.2 rows) turns the steps (13 -> 15 at the shoulder cap) into short slopes. The module rounds the result to whole cubes.
Method 1 body code = sex, fat, muscle; the module's corner key is m<muscle>f<fat>."""
import json
import os

import numpy as np
from scipy.ndimage import gaussian_filter1d

STYLE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BODIES = ['M00', 'M04', 'M40', 'M44', 'F00', 'F04', 'F40', 'F44']
ROWS = list(range(74, 108))              # cubes above the floor
FORE_ROWS = list(range(62, 79))         # the forearm: from just over the wrist (method 1 wrist row is 60 to 61) to just under the elbow (rows 79 and up are the elbow)
ELBOW = 80                               # method 1's elbow row (the upper arm starts here)
FLOOR = 142
SIGMA = 1.2
PARTS = ('shoulder_L', 'upper_L', 'fore_L', 'hand_L')


def widths(limbs):
    """{row: width in cubes} of the union of the arm parts (the front picture)"""
    xs = {}
    for p in PARTS:
        for key in limbs[p]:
            x, z = map(int, key.split(','))
            xs.setdefault(z + FLOOR, set()).add(x)
    return {r: len(v) for r, v in xs.items()}


def fore_widths(limbs):
    xs = {}
    for key in limbs['fore_L']:
        x, z = map(int, key.split(','))
        xs.setdefault(z + FLOOR, set()).add(x)
    return {r: len(v) for r, v in xs.items()}


def hump(a):
    """a, wrist first: grows to its largest value, then falls"""
    a = a.copy()
    p = int(np.argmax(a))
    a[:p + 1] = np.maximum.accumulate(a[:p + 1])
    a[p:] = np.minimum.accumulate(a[p:])
    return a


def main():
    with open(os.path.join(STYLE, 'measure', 'm1_front_limbs.json'), encoding='utf-8') as fh:
        data = json.load(fh)
    table, raw = {'heights': ROWS, 'fore_heights': FORE_ROWS, 'M': {}, 'F': {}}, {}
    for body in BODIES:
        w = widths(data[body])
        have = sorted(w)
        row = np.array([w[min(max(h, have[0]), have[-1])] for h in ROWS], float)         # a row method 1 does not have: the nearest one
        raw[body] = {str(h): w[h] for h in have}
        soft = row.copy()
        up = ROWS.index(ELBOW)
        soft[up:] = np.maximum.accumulate(soft[up:])
        soft = gaussian_filter1d(soft, SIGMA, mode='nearest')
        soft[:up] = row[:up]
        fw = fore_widths(data[body])
        have = sorted(fw)
        f = np.array([fw[min(max(h, have[0]), have[-1])] for h in FORE_ROWS], float)
        f = hump(gaussian_filter1d(f, 2.0, mode='nearest'))
        table[body[0]]['m%sf%s' % (body[2], body[1])] = [round(float(v), 2) for v in soft]
        table[body[0]]['fore_m%sf%s' % (body[2], body[1])] = [round(float(v), 2) for v in f]
    with open(os.path.join(STYLE, 'rules', 'arm_width.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(table, fh, indent=1)
    with open(os.path.join(STYLE, 'tests', 'm1_arm_width.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(raw, fh, separators=(',', ':'))
    print('rules/arm_width.json, tests/m1_arm_width.json')


if __name__ == '__main__':
    main()
