"""Rule 9 (arm roundness): method 1's upper arm in the side view. Reads measure/m1_rows.json (upper_L cubes of the 8 corners) and saves
  rules/arm_curve.json     what the module reads: by sex and corner (m<muscle>f<fat>) the front and back reach of each row of the upper arm, smoothed
  tests/m1_arm_curve.json  what the tests compare with: the raw rows
    uv run --with numpy --with scipy python -B measure/freeze_arm_curve.py     (from style_rule/)
The smoothing is a gaussian along the height (sigma 1.5 rows): method 1's own teeth at the elbow and the shoulder go, the muscle curve stays.
Method 1 body code = sex, fat, muscle; the module's corner key is m<muscle>f<fat>."""
import json
import os

import numpy as np
from scipy.ndimage import gaussian_filter1d

STYLE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BODIES = ['M00', 'M04', 'M40', 'M44', 'F00', 'F04', 'F40', 'F44']
ROWS = list(range(74, 105))              # cubes above the floor: the elbow to the top of method 1's upper arm
FLOOR = 142
SIGMA = 1.5


def main():
    with open(os.path.join(STYLE, 'measure', 'm1_rows.json'), encoding='utf-8') as fh:
        parts = json.load(fh)
    table, raw = {'heights': ROWS, 'M': {}, 'F': {}}, {}
    for body in BODIES:
        up = parts[body]['upper_L']
        have = sorted(int(z) + FLOOR for z in up)
        at = lambda h: up[str(min(max(h, have[0]), have[-1]) - FLOOR)]           # a row method 1 does not have: the nearest one
        e = np.array([[-at(h)[2], at(h)[3] + 1] for h in ROWS], float)
        raw[body] = {'front': e[:, 0].tolist(), 'back': e[:, 1].tolist()}
        table[body[0]]['m%sf%s' % (body[2], body[1])] = {k: [round(v, 2) for v in gaussian_filter1d(e[:, i], SIGMA, mode='nearest')]
                                                         for i, k in enumerate(('front', 'back'))}
    with open(os.path.join(STYLE, 'rules', 'arm_curve.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(table, fh, indent=1)
    with open(os.path.join(STYLE, 'tests', 'm1_arm_curve.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump({'heights': ROWS, 'rows': raw}, fh, separators=(',', ':'))
    print('rules/arm_curve.json, tests/m1_arm_curve.json')


if __name__ == '__main__':
    main()
