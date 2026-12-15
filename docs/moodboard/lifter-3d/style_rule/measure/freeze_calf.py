"""Rule 22: method 1's lower leg in the side view. Reads the side pictures (blender/pilot/frames/<BODY>/stand_090.png, 4 px per cube, see freeze_side_picture.py)
and saves, for the rows 21 to 40 (cubes above the floor: the top of the boot to the knee and just over it):
  rules/calf.json          what the module reads: by sex and corner (m<muscle>f<fat>) the front and back reach of each row, a tooth of up to 2 rows taken out
  tests/m1_calf.json       what the tests compare with: the raw picture edges of the 8 corners, and the shin_L cubes of measure/m1_rows.json (a check of the picture)
    uv run --with numpy --with scipy --with pillow python -B measure/freeze_calf.py     (from style_rule/)
Method 1 body code = sex, fat, muscle; the module's corner key is m<muscle>f<fat>."""
import json
import os

import numpy as np
from PIL import Image
from scipy.ndimage import median_filter

STYLE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PILOT = os.path.join(os.path.dirname(STYLE), 'blender', 'pilot', 'frames')
BODIES = {'M00': 'M00_FLAT', 'M04': 'M04', 'M40': 'M40_FLAT', 'M44': 'M44_FLAT', 'F00': 'F00_FLAT', 'F04': 'F04_FLAT', 'F40': 'F40_FLAT', 'F44': 'F44_FLAT'}
ROWS = list(range(21, 41))
FLOOR = 142


def edges(path):
    alpha = np.array(Image.open(path).convert('RGBA'))[:, :, 3] > 0
    out = []
    for h in ROWS:
        cols = np.where(alpha[600 - 4 * (h + 1):600 - 4 * h].any(0))[0]
        out.append((int(round((cols.max() + 1 - 324) / 4)), int(round((316 - cols.min()) / 4))))       # (front reach, back reach): both positive
    return np.array(out)


def main():
    with open(os.path.join(STYLE, 'measure', 'm1_rows.json'), encoding='utf-8') as fh:
        parts = json.load(fh)
    raw, table, check = {}, {'heights': ROWS, 'M': {}, 'F': {}}, {}
    for body, folder in BODIES.items():
        e = edges(os.path.join(PILOT, folder, 'stand_090.png'))
        raw[body] = {'front': e[:, 0].tolist(), 'back': e[:, 1].tolist()}
        smooth = [median_filter(e[:, i].astype(float), size=5, mode='nearest').tolist() for i in (0, 1)]
        table[body[0]]['m%sf%s' % (body[2], body[1])] = {'front': smooth[0], 'back': smooth[1]}
        shin = parts[body]['shin_L']
        check[body] = {'front': [-shin[str(h - FLOOR)][2] for h in ROWS], 'back': [shin[str(h - FLOOR)][3] for h in ROWS]}
    with open(os.path.join(STYLE, 'rules', 'calf.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(table, fh, indent=1)
    with open(os.path.join(STYLE, 'tests', 'm1_calf.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump({'heights': ROWS, 'picture': raw, 'parts': check}, fh, separators=(',', ':'))
    low = [i for i, h in enumerate(ROWS) if h <= 36]                  # the shin part ends at the knee: higher rows are the thigh
    worst = max(abs(np.array(raw[b][k])[low] - np.array(check[b][k])[low]).max() for b in BODIES for k in ('front', 'back'))
    print('rules/calf.json, tests/m1_calf.json; picture against the shin cubes: at most', worst, 'cubes (rows 21 to 36)')


if __name__ == '__main__':
    main()
