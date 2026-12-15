"""Rule 20: reads method 1's side pictures (blender/pilot/frames/<BODY>/stand_090.png) and saves the silhouette edges per row to tests/m1_side_picture.json.
This is a second source for the outline test: it does not use measure/m1_rows.json, so a part that the rows leave out (shoulder blades, traps) shows here.
Picture: 640 x 640, 4 px per cube, the sole's lower edge at pixel row 600, the body line at pixel column 320, the BACK on the left, the front on the right,
and a 4 px outline round the silhouette. So for the cube row h (cubes above the floor): back edge y = (316 - first pixel column) / 4,
front edge y = -(last pixel column + 1 - 324) / 4.
    uv run --with numpy --with pillow python -B measure/freeze_side_picture.py     (from style_rule/)"""
import json
import os

import numpy as np
from PIL import Image

STYLE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PILOT = os.path.join(os.path.dirname(STYLE), 'blender', 'pilot', 'frames')
BODIES = {'M00': 'M00_FLAT', 'M04': 'M04', 'M40': 'M40_FLAT', 'M44': 'M44_FLAT', 'F00': 'F00_FLAT', 'F04': 'F04_FLAT', 'F40': 'F40_FLAT', 'F44': 'F44_FLAT'}
ROWS = range(38, 101)


def edges(path):
    alpha = np.array(Image.open(path).convert('RGBA'))[:, :, 3] > 0
    out = {}
    for h in ROWS:
        cols = np.where(alpha[600 - 4 * (h + 1):600 - 4 * h].any(0))[0]
        out[str(h)] = [-int(round((cols.max() + 1 - 324) / 4)), int(round((316 - cols.min()) / 4))]       # [front y, back y]
    return out


def main():
    data = {body: edges(os.path.join(PILOT, folder, 'stand_090.png')) for body, folder in BODIES.items()}
    with open(os.path.join(STYLE, 'tests', 'm1_side_picture.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump({'heights': [min(ROWS), max(ROWS)], 'edges': data}, fh, separators=(',', ':'))
    print('tests/m1_side_picture.json')


if __name__ == '__main__':
    main()
