"""Ticket 14, test on M04: a 1 pixel line along the edge of an arm where the arm is in front of another part of the body.
A step on the finished picture, for any view angle: it needs per pixel only the part group and the depth, which a renderer on the phone has too.
The line is drawn on the pixel BEHIND the arm, so the arm does not get thinner.

From docs/moodboard/lifter-3d/ (after run.py render M04, which writes work/ids/M04/):
    uv run --with numpy --with pillow python -B style_rule/lift/outline.py"""
import glob
import json
import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
NOTHING, ARM_L, ARM_R, BODY, GEAR = range(5)
SCALE = 4          # saved picture pixels per body pixel


def line_pixels(group, depth):
    """group, depth (h, w): part group and distance from the viewer per pixel -> the pixels that get the line:
    a pixel of the body (not of that arm, not gear) with a nearer arm pixel next to it (left, right, above, below), and no empty pixel next to it
    (there the outline round the whole figure is already, a second line would make it 2 wide)."""
    g, d = np.pad(group, 1), np.pad(depth, 1)
    sides = [(np.roll(g, s, a)[1:-1, 1:-1], np.roll(d, s, a)[1:-1, 1:-1]) for s, a in ((1, 0), (-1, 0), (1, 1), (-1, 1))]
    edge = np.any([n == NOTHING for n, _ in sides], 0)
    out = np.zeros(group.shape, bool)
    for arm, other in ((ARM_L, ARM_R), (ARM_R, ARM_L)):
        out |= np.isin(group, (BODY, other)) & np.any([(n == arm) & (nd < depth) for n, nd in sides], 0)
    return out & ~edge


def draw(picture, ids, colour):
    """picture: saved PNG array (SCALE x); ids: the id pass (1 x): red = part group, green = depth"""
    group, depth = ids[..., 0].astype(int), ids[..., 1].astype(int)
    group[ids[..., 3] < 128] = NOTHING
    mask = np.repeat(np.repeat(line_pixels(group, depth), SCALE, 0), SCALE, 1)
    out = picture.copy()
    out[mask] = (*colour, 255)
    return out, int(mask.sum()) // SCALE ** 2


def main(code='M04'):
    with open(os.path.join(os.path.dirname(os.path.dirname(HERE)), 'blender', 'art.json')) as f:
        art = json.load(f)['rgb']
    colours = {'black': art['0'][0], 'skin': art['1'][0]}          # the outline colour; the darkest skin tone
    open_ = lambda p: np.array(Image.open(p).convert('RGBA'))
    jobs = [(os.path.join(HERE, 'frames', code, n), os.path.basename(n), os.path.join(HERE, 'work', 'ids', code, n))
            for n in sorted(os.path.basename(p) for p in glob.glob(os.path.join(HERE, 'work', 'ids', code, 'f*_090.png')))]
    jobs.append((os.path.join(HERE, 'frames', code + '_still', 'still_090.png'), 'still_090.png', os.path.join(HERE, 'work', 'ids', code, 'still_090.png')))
    for version, colour in colours.items():
        out = os.path.join(HERE, 'frames', '%s_%s' % (code, version))
        os.makedirs(out, exist_ok=True)
        counts = []
        for picture, name, ids in jobs:
            new, n = draw(open_(picture), open_(ids), colour)
            Image.fromarray(new).save(os.path.join(out, name))
            counts.append(n)
        print(version, 'pictures', len(counts), 'line pixels', min(counts), 'to', max(counts))


if __name__ == '__main__':
    main()
