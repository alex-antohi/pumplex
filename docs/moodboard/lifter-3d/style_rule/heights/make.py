"""Ten bodies at the 5 height steps of the app, front and 45 degree views, for index.html (ticket 10). From docs/moodboard/lifter-3d/:

    uv run --with numpy --with scipy --with pillow python -B style_rule/heights/make.py [KEY ...]

KEY = <code>_<height> (code: sex, fat, muscle; M04_187.5); no KEY = all 50 pictures. Builds with the module into work/, waits while any Blender runs,
renders with one Blender process into frames/<KEY>/ (../all50/blender_all50.py's twin, blender_heights.py), and writes frames.json."""
import json
import os
import subprocess
import sys
import time

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
RULE = os.path.dirname(HERE)
sys.path.insert(0, os.path.dirname(RULE))
from style_rule import export                         # noqa: E402
from style_rule.render import render, turn            # noqa: E402
from style_rule.tests import body_cache               # noqa: E402

HEIGHTS = (150, 162.5, 175, 187.5, 200)
CODES = ['M00', 'M04', 'M40', 'M44', 'M22', 'F00', 'F04', 'F40', 'F44', 'F22']
KEYS = ['%s_%s' % (c, h) for c in CODES for h in HEIGHTS]
CUBE_PX = 4     # blender_render.SCALE
FRAMES = os.path.join(HERE, 'frames')
DATES = os.path.join(HERE, 'frames.json')


VIEWS = ('000', '045')


def frame(key, view='000'):
    return os.path.join(FRAMES, key, 'stand_%s.png' % view)


def write_dates():
    """frames.json: sha and date of every frame and its size in cubes (1 cube = 1 pixel of the scene; every picture has the floor at the same distance from its bottom)"""
    try:
        with open(DATES, encoding='utf-8') as fh:
            old = json.load(fh).get('frames', {})
    except FileNotFoundError:
        old = {}
    frames = {}
    for key in KEYS:
        if all(os.path.exists(frame(key, v)) for v in VIEWS):
            was = old.get(key, {})
            stamps = [render.stamp(frame(key, v), was.get('views', {}).get(v)) for v in VIEWS]
            frames[key] = dict(sha=''.join(x['sha'][:20] for x in stamps), date=max(x['date'] for x in stamps), views=dict(zip(VIEWS, stamps)))
            with Image.open(frame(key)) as img:
                frames[key].update(wide=img.width // CUBE_PX, high=img.height // CUBE_PX)
    with open(DATES + '.tmp', 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(dict(heights=HEIGHTS, codes=CODES, frames=frames), fh, indent=1, sort_keys=True)
    os.replace(DATES + '.tmp', DATES)


def main(want):
    unknown = [k for k in want if k not in KEYS]
    if unknown:
        sys.exit('not a key: %s' % ', '.join(unknown))
    keys = want or KEYS
    work = os.path.join(HERE, 'work')
    os.makedirs(work, exist_ok=True)
    for key in keys:
        code, height = key.split('_')
        body = body_cache.get('', (code[0], HEIGHTS[[str(h) for h in HEIGHTS].index(height)], int(code[2]), int(code[1])))     # a finished body of the tests, or built now
        export.save(turn.posed(body), os.path.join(work, key + '.npz'))
    print('built', len(keys), flush=True)
    render.wait_for_blender()
    started = time.time()
    run = subprocess.run([render.blender_exe(), '-b', '--python-exit-code', '1', '-P', os.path.join(HERE, 'blender_heights.py'), '--'] + keys,
                         capture_output=True, text=True, errors='replace')
    bad = [k for k in keys for v in VIEWS if not os.path.exists(frame(k, v)) or os.path.getmtime(frame(k, v)) < started - 2]
    if run.returncode or bad:
        print(run.stdout[-3000:], run.stderr[-3000:], sep='\n')
        sys.exit('render failed: %s' % ', '.join(bad))
    write_dates()
    print('rendered %d pictures in %d s' % (len(keys), time.time() - started))


if __name__ == '__main__':
    main(sys.argv[1:])
