"""The legs before rule 26 (the muscle shapes at the front of the legs): the x range, the y range and the number of cubes of every row of thigh_L and shin_L, for tests/test_leg_relief.py
(the outline does not change). From docs/moodboard/lifter-3d/:  uv run --with numpy --with scipy --with pillow python -B style_rule/measure/freeze_legs_before_relief.py
It switches rule 26 off in the running process; the legs are those after rule 27 (the gap between the legs). Run once on 15 December 2026 and again after rule 27."""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(os.path.dirname(HERE)))
from style_rule.rules import thigh       # noqa: E402
thigh.carve = lambda *a, **k: None          # rule 26 off (rule 27 is on)
from style_rule.tests.common import CORNERS, body, cubes       # noqa: E402

BODIES = CORNERS + [('F', 175, 2, 2), ('M', 175, 2, 2), ('F', 160, 3, 1), ('M', 190, 1, 3)]
out = {}
for spec in BODIES:
    b = body(*spec)
    res = {}
    for n in ('thigh_L', 'shin_L'):
        c = cubes(b, n)
        res[n] = {str(z): [int(c[c[:, 2] == z][:, 0].min()), int(c[c[:, 2] == z][:, 0].max()), int(c[c[:, 2] == z][:, 1].min()), int(c[c[:, 2] == z][:, 1].max()), int((c[:, 2] == z).sum())]
                  for z in sorted(set(c[:, 2].tolist()))}
    out['%s_%d_%d_%d' % spec] = res
with open(os.path.join(os.path.dirname(HERE), 'tests', 'legs_before_relief.json'), 'w', encoding='utf-8') as fh:
    json.dump(out, fh)
print('done', len(out))
