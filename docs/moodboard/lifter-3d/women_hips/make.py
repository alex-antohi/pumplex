"""Women's hips and legs in 3 sizes, for the owner's choice (15 December 2026). From docs/moodboard/lifter-3d/:
    uv run --with numpy --with scipy python -B women_hips/make.py
A test only: it squeezes the finished cubes in width. The rule module is not changed."""
import glob, os, subprocess, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
from style_rule import build, export
from style_rule.render.render import blender_exe, wait_for_blender
SIZES = {'A': 1.0, 'B': 0.92, 'C': 0.85}
BODIES = {'F04': (4, 0), 'F44': (4, 4)}       # muscle, fat

def factor(row, f):          # row above the floor: full change from the knee to the hips, none at the boots and the waist
    return float(np.interp(row, [14, 20, 38, 70, 82], [1, (1 + f) / 2, f, f, 1]))

def squeeze(part, f):
    cubes, codes = np.asarray(part['cubes']), np.asarray(part['codes'])
    old = {tuple(c): i for i, c in enumerate(cubes.tolist())}
    out, pick = [], []
    for y, z in {(c[1], c[2]) for c in cubes.tolist()}:
        g = factor(z + 142, f)
        for x in range(-45, 45):
            i = old.get((int(np.floor((x + 0.5) / g)), y, z))
            if i is not None:
                out.append((x, y, z)); pick.append(i)
    return dict(part, cubes=np.array(out, cubes.dtype), codes=codes[pick])

keys = []
for name, (m, f) in BODIES.items():
    b = build('F', 175, m, f)
    for size, share in SIZES.items():
        parts = {p: squeeze(q, share) if p == 'trunk' or p.startswith(('thigh', 'shin')) else q for p, q in b['parts'].items()}
        key = '%s_%s' % (name, size)
        export.save(dict(b, parts=parts), os.path.join(HERE, 'render', 'work', key + '.npz')); keys.append(key)
    print('built', name, flush=True)
wait_for_blender()
r = subprocess.run([blender_exe(), '-b', '--python-exit-code', '1', '-P', os.path.join(HERE, 'render', 'blender_render.py'), '--'] + keys, capture_output=True, text=True, errors='replace')
print(r.returncode, r.stdout[-600:], r.stderr[-1500:])
