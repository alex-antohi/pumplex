"""Writes tests/m1_bust.json: method 1's chest line (the curve under each breast of a woman) from its front cube codes (measure/m1_front.json), for the 4 women and
M04 and M44: per body the half width at row 95 and, per row from 93 to 106, the |x| of the dark cubes (mid-dark or darker shirt tones) in the left half.
From docs/moodboard/lifter-3d/:  uv run python -B style_rule/measure/freeze_bust.py"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
DARK = ('4f4164', '8672a5')         # the two darkest tones of the shirt ladder
BODIES = ('F00', 'F04', 'F40', 'F44', 'M04', 'M44')

D = json.load(open(os.path.join(HERE, 'm1_front.json'), encoding='utf-8'))
out = {}
for body in BODIES:
    cells = {}
    for part in ('torso_chest', 'torso_belly'):
        for key, (y, h) in D[body][part].items():
            x, z = map(int, key.split(','))
            if (x, z) not in cells or y < cells[(x, z)][0]:
                cells[(x, z)] = (y, h)
    xs = [x for (x, z) in cells if z == 95 - 142]
    out[body] = dict(hw=(max(xs) - min(xs) + 1) / 2.0,
                     rows={str(k): sorted(-x for (x, z), (y, h) in cells.items() if z == k - 142 and h in DARK and x < -1) for k in range(93, 107)})
with open(os.path.join(os.path.dirname(HERE), 'tests', 'm1_bust.json'), 'w', encoding='utf-8', newline='\n') as fh:
    json.dump(out, fh, separators=(',', ':'))
print('tests/m1_bust.json written')
