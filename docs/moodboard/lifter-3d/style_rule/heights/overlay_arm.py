"""The arm check for head_size4.html (ticket 10): the turned pose of the body at HEIGHT cm, the arms filled, the rest of the body dark, and the outline of the arms
of the 175 cm body made smaller by height / 175 about the shoulder laid over them (red). Front (0 degrees) and 45 degrees. From docs/moodboard/lifter-3d/:

    uv run --with numpy --with scipy --with pillow python -B -u style_rule/heights/overlay_arm.py HEIGHT CODES

Writes heights/overlay/arm_<CODE>_<HEIGHT>.png and prints the share of the arm cells that differ."""
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(os.path.dirname(HERE)))
from style_rule import entry                            # noqa: E402
from style_rule.render import turn                      # noqa: E402

CELL = 8
ARMS = ('upper_arm_', 'forearm_', 'fist_')


def mask(parts, names, shoulder, deg, scale, size, origin):
    """the silhouette of the parts `names` seen from deg degrees, made `scale` times smaller about the shoulder, the shoulder put at `origin` (pixels)"""
    img = Image.new('1', size, 0)
    d = ImageDraw.Draw(img)
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    for n in names:
        for x, y, z in parts[n]['cubes'].tolist():
            a = (x + 0.5 - shoulder[0]) * c + (y + 0.5 - shoulder[1]) * s
            wide = (abs(c) + abs(s)) / 2
            x0 = origin[0] + (a - wide) * scale * CELL
            x1 = origin[0] + (a + wide) * scale * CELL
            z0 = origin[1] - (z + 1 - shoulder[2]) * scale * CELL
            z1 = origin[1] - (z - shoulder[2]) * scale * CELL
            d.rectangle([round(x0), round(z0), max(round(x0), round(x1) - 1), max(round(z0), round(z1) - 1)], fill=1)
    return img


def main(height, codes):
    os.makedirs(os.path.join(HERE, 'overlay'), exist_ok=True)
    h = float(height) if '.' in height else int(height)
    u = h / 175.0
    for code in codes:
        sx, f, m = code[0], int(code[1]), int(code[2])
        small, big = turn.posed(entry.build(sx, h, m, f)), turn.posed(entry.build(sx, 175, m, f))
        views, numbers = [], []
        for deg in (0, 45):
            size, origin = (100 * CELL, 90 * CELL), (50 * CELL, 8 * CELL)
            sh, sh_big = small['joints']['shoulder_L'], big['joints']['shoulder_L']
            arms = [n + 'L' for n in ARMS]
            a = mask(small['parts'], arms, sh, deg, 1.0, size, origin)
            b = mask(big['parts'], arms, sh_big, deg, u, size, origin)
            rest = mask(small['parts'], [n for n in small['parts'] if not n.startswith(('upper_arm', 'forearm', 'fist'))], sh, deg, 1.0, size, origin)
            img = Image.new('RGB', size, (74, 74, 85))
            img.paste((50, 50, 58), (0, 0), rest)
            img.paste((214, 160, 106), (0, 0), a)
            grey = b.convert('L')
            img.paste((255, 40, 40), (0, 0), ImageChops.subtract(grey, grey.filter(ImageFilter.MinFilter(3))))
            views.append(img)
            numbers.append(np.logical_xor(np.array(a), np.array(b)).sum() / np.array(b).sum())
        boxes = [ImageChops.difference(v, Image.new('RGB', v.size, (74, 74, 85))).getbbox() for v in views]
        low = max(b[3] for b in boxes)
        views = [v.crop((b[0], 0, b[2], low)) for v, b in zip(views, boxes)]
        out = Image.new('RGB', (sum(v.width for v in views) + 30, low), (74, 74, 85))
        out.paste(views[0], (0, 0))
        out.paste(views[1], (views[0].width + 30, 0))
        out.save(os.path.join(HERE, 'overlay', 'arm_%s_%s.png' % (code, height)))
        print('arm', code, height, 'differs', ' '.join('%.0f%%' % (100 * n) for n in numbers), flush=True)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2].split(','))
