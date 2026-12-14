"""Makes the PX1 test cells (one good, four broken) and runs check_px.py on them.

    uv run --with numpy --with pillow python make_cells.py

The figure is placed by hand (boxes and tone columns below), 40 px tall = 480 mm.
Exit code 1 unless the good cell passes and each broken one fails only its own check.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import check_px  # noqa: E402

W, H = 28, 48
SKIN, TOP, BOTTOM, SHOES = 1, 4, 5, 6
HEIGHT_MM = 480
P = check_px.load_params()


def column(group, tone):
    name = {v: k for k, v in P['code']['groups'].items()}[group]
    return P['tone_to_column'][name][tone]


def figure(extra=0):
    """extra: rows added to the legs."""
    group = np.zeros((H, W), int)
    tone = np.full((H, W), '', dtype=object)

    def box(x0, x1, y0, y1, g, t):  # inclusive
        group[y0:y1 + 1, x0:x1 + 1] = g
        tone[y0:y1 + 1, x0:x1 + 1] = t

    # head, neck
    box(10, 12, 2, 9, SKIN, 'light')
    box(13, 14, 2, 9, SKIN, 'mid')
    box(15, 17, 2, 9, SKIN, 'dark')
    box(10, 12, 2, 4, SKIN, 'highlight')
    box(12, 15, 10, 11, SKIN, 'dark')
    # shoulders, torso
    box(3, 24, 12, 13, TOP, 'mid')
    box(8, 11, 12, 23, TOP, 'light')
    box(12, 15, 12, 23, TOP, 'mid')
    box(16, 19, 12, 23, TOP, 'dark')
    box(8, 11, 12, 15, TOP, 'highlight')
    # arms: sleeve, then skin; one tone each (2 px inside the rim)
    box(3, 6, 12, 17, TOP, 'light')
    box(21, 24, 12, 17, TOP, 'dark')
    box(3, 6, 18, 28, SKIN, 'light')
    box(21, 24, 18, 28, SKIN, 'dark')
    # shorts
    box(8, 11, 24, 29, BOTTOM, 'light')
    box(12, 15, 24, 29, BOTTOM, 'mid')
    box(16, 19, 24, 29, BOTTOM, 'dark')
    # legs, shoes
    box(8, 12, 30, 37 + extra, SKIN, 'light')
    box(15, 19, 30, 37 + extra, SKIN, 'dark')
    box(7, 12, 38 + extra, 41 + extra, SHOES, 'light')
    box(15, 20, 38 + extra, 41 + extra, SHOES, 'dark')

    cell = np.zeros((H, W, 4), np.uint8)
    body = group > 0
    for y, x in np.argwhere(body):
        up = y == 0 or not body[y - 1, x]
        down = y == H - 1 or not body[y + 1, x]
        left = x == 0 or not body[y, x - 1]
        right = x == W - 1 or not body[y, x + 1]
        g = group[y, x]
        if not up and (down or right):  # shadow rim: ink
            code = (P['code']['outline']['group'], P['code']['outline']['column'])
        elif up or left:  # lit rim: the group's darkest column
            code = (g, column(g, 'rim'))
        else:
            code = (g, column(g, tone[y, x]))
        cell[y, x] = (*code, 0, 255)
    return cell


def broken_code(cell):
    """The inside of the right forearm gets the trim group (not in the pilot)."""
    cell[18:28, 22:24, 0] = 7
    return cell


def broken_band(cell):
    """A 1 px dark stripe down the middle of the torso."""
    cell[16:23, 14, 1] = column(TOP, 'dark')
    return cell


def broken_outline(cell):
    """Ink down the left (lit) edge of the torso."""
    cell[15:23, 8, :2] = 0
    return cell


CELLS = {
    'good': (figure(), None),
    'bad_code': (broken_code(figure()), 'P1'),
    'band_1px': (broken_band(figure()), 'P3'),
    'lit_outline': (broken_outline(figure()), 'P4'),
    'wrong_height': (figure(extra=3), 'P5'),
}


def main():
    all_ok = True
    for name, (cell, expected) in CELLS.items():
        Image.fromarray(cell, 'RGBA').save(HERE / f'{name}.png')
        check_px.main([str(HERE / f'{name}.png'), '--height-mm', str(HEIGHT_MM)])
        result = check_px.check(cell, P, HEIGHT_MM)
        failed = [k for k, (ok, _) in result.items() if ok is False]
        ok = failed == ([expected] if expected else [])
        all_ok &= ok
        print(f"  expected fail: {expected or 'none'}; got: {', '.join(failed) or 'none'} -> {'OK' if ok else 'WRONG'}\n")
    print('TEST CELLS ' + ('PASS' if all_ok else 'FAIL'))
    return 0 if all_ok else 1


if __name__ == '__main__':
    sys.exit(main())
