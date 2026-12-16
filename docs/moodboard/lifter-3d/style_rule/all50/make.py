"""All 50 bodies at one height, front view only, for index.html (ticket 15). From docs/moodboard/lifter-3d/:

    uv run --with numpy --with scipy --with pillow python -B style_rule/all50/make.py [CODE ...]

CODE = sex, fat, muscle (M04 = man, muscle 4, fat 0); no CODE = all 50. Builds with the module into work/, waits while any Blender runs,
renders with one Blender process into frames/<CODE>/ (blender_all50.py), and writes frames.json. It never touches any mark."""
import json
import os
import subprocess
import sys
import time

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
RULE = os.path.dirname(HERE)
sys.path.insert(0, os.path.dirname(RULE))
from style_rule import build, export                  # noqa: E402
from style_rule.render import render, turn            # noqa: E402

HEIGHT = 175
VIEW = 'stand_000.png'
CUBE_PX = 4     # blender_render.SCALE: one cube is 4 x 4 pixels in a frame
CODES = ['%s%d%d' % (s, f, m) for s in 'MF' for f in range(5) for m in range(5)]
FRAMES = os.path.join(HERE, 'frames')
DATES = os.path.join(HERE, 'frames.json')


def frame(code):
    return os.path.join(FRAMES, code, VIEW)


def write_dates():
    """frames.json: sha and date of every frame, the size in cubes, and the width (in cubes, centred) that holds every body"""
    try:
        with open(DATES, encoding='utf-8') as fh:
            old = json.load(fh).get('frames', {})
    except FileNotFoundError:
        old = {}
    frames, half, wide, high = {}, 0, 0, 0
    for code in CODES:
        if not os.path.exists(frame(code)):
            continue
        frames[code] = render.stamp(frame(code), old.get(code))
        with Image.open(frame(code)) as img:
            w, h = img.width // CUBE_PX, img.height // CUBE_PX
            left, _, right, _ = img.getchannel('A').getbbox()
        half = max(half, w / 2 - left // CUBE_PX, -(-right // CUBE_PX) - w / 2)
        wide, high = max(wide, w), max(high, h)
    data = dict(height_cm=HEIGHT, wide=wide, high=high, crop=min(wide, 2 * (int(half) + 2)), frames=frames)
    with open(DATES + '.tmp', 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(data, fh, indent=1, sort_keys=True)
    os.replace(DATES + '.tmp', DATES)


def main(want):
    unknown = [c for c in want if c not in CODES]
    if unknown:
        sys.exit('not a body code: %s' % ', '.join(unknown))
    codes = want or CODES
    work = os.path.join(HERE, 'work')
    os.makedirs(work, exist_ok=True)
    for code in codes:
        body = build(code[0], HEIGHT, int(code[2]), int(code[1]))
        export.save(turn.posed(body), os.path.join(work, code + '.npz'))
        print('built', code, flush=True)
    render.wait_for_blender()
    started = time.time()
    run = subprocess.run([render.blender_exe(), '-b', '--python-exit-code', '1', '-P', os.path.join(HERE, 'blender_all50.py'), '--'] + codes,
                         capture_output=True, text=True, errors='replace')
    bad = [c for c in codes if not os.path.exists(frame(c)) or os.path.getmtime(frame(c)) < started - 2]
    if run.returncode or bad:
        print(run.stdout[-3000:], run.stderr[-3000:], sep='\n')
        sys.exit('render failed: %s' % ', '.join(bad))
    write_dates()
    print('rendered %d bodies in %d s' % (len(codes), time.time() - started))


if __name__ == '__main__':
    main(sys.argv[1:])
