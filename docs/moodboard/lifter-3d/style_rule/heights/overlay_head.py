"""The head proportion check for head_size4.html (ticket 10): the head of the body at HEIGHT cm (cubes, double size) with the outline of the 175 cm head made smaller by
height / 175 laid over it (red line, no cubes), front and side. From docs/moodboard/lifter-3d/:

    uv run --with numpy --with scipy --with pillow python -B -u style_rule/heights/overlay_head.py HEIGHT CODES

Writes heights/overlay/<CODE>_<HEIGHT>.png. The two heads are put on the same neck joint row and the same middle line."""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(os.path.dirname(HERE)))
from style_rule import entry                            # noqa: E402

CELL = 14
FILL = {0: (74, 168, 214), 1: (214, 160, 106), 2: (110, 72, 44)}      # code group: visor, skin, hair


def view(head, across):
    """cells {(a, z): group} of the head seen from the front (across 0, x) or the side (across 1, y): the cube with the lowest y (front) / highest x (side) shows"""
    c, code = head['cubes'], head['codes']
    out = {}
    order = np.argsort(c[:, 1 - across] if across == 0 else -c[:, 0], kind='stable')
    for i in order[::-1]:
        out[(int(c[i, across]), int(c[i, 2]))] = int(code[i, 0])
    return out


def outline(cells, scale, anchor):
    """the boundary edges of the cell set, (x, z) * scale about the anchor (a, z), as line segments"""
    s, edges = set(cells), []
    for a, z in s:
        for da, dz, seg in ((1, 0, ((1, 0), (1, 1))), (-1, 0, ((0, 0), (0, 1))), (0, 1, ((0, 1), (1, 1))), (0, -1, ((0, 0), (1, 0)))):
            if (a + da, z + dz) not in s:
                edges.append(tuple((anchor[0] + (a + p - anchor[0]) * scale, anchor[1] + (z + q - anchor[1]) * scale) for p, q in seg))
    return edges


def picture(small, big, u, neck, neck_big):
    """one view: the cells of the small head filled, the outline of the big one (scaled by u about the middle line and its neck joint, then put on the small neck joint) in red"""
    zs = [z for _, z in small] + [neck + (z - neck_big) * u for _, z in big]
    zmax = max(zs) + 2
    az = [a for a, _ in small] + [a * u for a, _ in big]
    a0, a1 = int(np.floor(min(az))) - 2, int(np.ceil(max(az))) + 2
    z0 = int(min(neck, min(z for _, z in small))) - 1
    img = Image.new('RGB', ((a1 - a0) * CELL, int(zmax - z0 + 1) * CELL), (74, 74, 85))
    d = ImageDraw.Draw(img)
    X = lambda a: (a - a0) * CELL
    Z = lambda z: (zmax - z) * CELL
    for (a, z), g in small.items():
        d.rectangle([X(a), Z(z + 1), X(a + 1) - 1, Z(z) - 1], fill=FILL.get(g, (150, 150, 150)), outline=(40, 40, 48))
    for (p, q) in outline(big, u, (0, neck_big)):
        p, q = (p[0], p[1] + neck - neck_big), (q[0], q[1] + neck - neck_big)
        d.line([X(p[0]), Z(p[1]), X(q[0]), Z(q[1])], fill=(255, 40, 40), width=2)
    return img


def main(height, codes):
    os.makedirs(os.path.join(HERE, 'overlay'), exist_ok=True)
    h = float(height) if '.' in height else int(height)
    for code in codes:
        sx, f, m = code[0], int(code[1]), int(code[2])
        a, b = entry.build(sx, h, m, f), entry.build(sx, 175, m, f)
        neck_a, neck_b = a['joints']['neck'][2], b['joints']['neck'][2]
        u = h / 175.0
        ims = []
        for across in (0, 1):
            ims.append(picture(view(a['parts']['head'], across), view(b['parts']['head'], across), u, neck_a, neck_b))
        W = sum(i.width for i in ims) + 20
        out = Image.new('RGB', (W, max(i.height for i in ims)), (74, 74, 85))
        out.paste(ims[0], (0, 0))
        out.paste(ims[1], (ims[0].width + 20, 0))
        out.save(os.path.join(HERE, 'overlay', '%s_%s.png' % (code, height)))
        print('overlay', code, flush=True)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2].split(','))
