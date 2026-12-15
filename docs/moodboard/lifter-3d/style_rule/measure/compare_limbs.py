"""Prints, for the 8 corner bodies and each limb zone, the share of light or dark cubes in method 1, in the plain body (before the limb shading) and in the new
front picture (render/frames). From docs/moodboard/lifter-3d/:  uv run --with numpy --with scipy --with pillow python -B style_rule/measure/compare_limbs.py
The numbers m1 and plain are read from tests/m1_limbs.json; only the new picture is measured."""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import freeze_limbs as F            # noqa: E402

M = json.load(open(os.path.join(F.RULE, 'tests', 'm1_limbs.json'), encoding='utf-8'))['bodies']
print('zone            ' + ''.join(c.ljust(16) for c in F.BODIES) + '   (method 1 / plain / new)')
new = {}
for code in F.BODIES:
    lm = F.landmarks(code)
    rk = F.ranks(os.path.join(F.RULE, 'render', 'frames', code + '_175', 'stand_000.png'))
    arm, leg = F.runs(rk, 40, 99, 15, 66), F.runs(rk, 91, 129, 46, 80)
    new[code] = {z: F.shares(rk, lm, s, arm if s[0] == 'arm' else leg) for z, s in F.ZONES.items()}
f = lambda v: '--' if v is None else '%.2f' % v
for z in F.ZONES:
    print(z.ljust(16) + ''.join(('%s/%s/%s' % (f(M[c]['m1'][z]), f(M[c]['plain'][z]), f(new[c][z]))).ljust(16) for c in F.BODIES))
