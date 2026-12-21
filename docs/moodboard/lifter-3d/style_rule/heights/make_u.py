"""The frames for head_size4.html (ticket 10): the body under 175 cm (the 175 cm body made smaller in all directions, variant U) next to the 175 cm body.
From docs/moodboard/lifter-3d/:

    uv run --with numpy --with scipy --with pillow python -B -u style_rule/heights/make_u.py HEIGHT CODES

HEIGHT 150 or 162.5; CODES with commas. A 175 cm frame that is there is kept. The row counts of U next to the true h/175 values are printed."""
import os
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(os.path.dirname(HERE)))
from style_rule import entry, export                    # noqa: E402
from style_rule.render import render, turn              # noqa: E402



def rows_of(b):
    P, J = b['parts'], b['joints']
    floor = min(p['cubes'][:, 2].min() for p in P.values())
    top = max(p['cubes'][:, 2].max() for p in P.values())
    return int(top - floor + 1), int(P['head']['cubes'][:, 2].max() - P['head']['cubes'][:, 2].min() + 1), J['hip_L'][2] - floor, J['neck'][2] - floor


def main(height, codes):
    work = os.path.join(HERE, 'work')
    os.makedirs(work, exist_ok=True)
    h = float(height) if '.' in height else int(height)
    keys = []
    for code in codes:
        sx, f, m = code[0], int(code[1]), int(code[2])
        ref = rows_of(entry.build(sx, 175, m, f))
        for v in ('U',):
            b = entry.build(sx, h, m, f)
            key = '%s_%s_%s' % (code, height, v)
            export.save(turn.posed(b), os.path.join(work, key + '.npz'))
            keys.append(key)
            rows, head, hip, neck = rows_of(b)
            u = h / 175.0
            print('%s rows %d head %d trunk %.1f legs %.1f | true head %.1f trunk %.1f legs %.1f' % (key, rows, head, neck - hip, hip, ref[1] * u, (ref[3] - ref[2]) * u, ref[2] * u), flush=True)
        if not os.path.exists(os.path.join(HERE, 'frames', code + '_175', 'stand_090.png')):
            export.save(turn.posed(entry.build(sx, 175, m, f)), os.path.join(work, code + '_175.npz'))
            keys.append(code + '_175')
    render.wait_for_blender()
    run = subprocess.run([render.blender_exe(), '-b', '--python-exit-code', '1', '-P', os.path.join(HERE, 'blender_heights.py'), '--'] + keys,
                         capture_output=True, text=True, errors='replace')
    if run.returncode:
        sys.exit(run.stdout[-3000:] + run.stderr[-3000:])
    print('rendered', len(keys), flush=True)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2].split(','))
