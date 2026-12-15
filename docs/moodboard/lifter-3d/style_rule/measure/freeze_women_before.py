"""The build before rules 24 and 25 (the women's lower body, the mesh bulk): the width of every row of trunk, thigh_L and shin_L of the 8 corners, for
tests/test_women.py (men and the women's upper body and boots did not change). From docs/moodboard/lifter-3d/:
    uv run --with numpy --with scipy --with pillow python -B style_rule/measure/freeze_women_before.py
It switches the two rules off in the running process. Run it only on a build without them (it was run once, on 15 December 2026)."""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(os.path.dirname(HERE)))
from style_rule.rules import women, widths       # noqa: E402
women.LEAN = women.HEAVY = 1.0
widths.BULK = ()
from style_rule.tests.common import CORNERS, body, cubes, rows        # noqa: E402

out = {}
for spec in CORNERS:
    b = body(*spec)
    out['%s%d%d' % (spec[0], spec[3], spec[2])] = {n: {str(z): r[0] for z, r in rows(cubes(b, n)).items()} for n in ('trunk', 'thigh_L', 'shin_L')}
with open(os.path.join(os.path.dirname(HERE), 'tests', 'women_before.json'), 'w', encoding='utf-8') as fh:
    json.dump(out, fh)
print('done', len(out))
