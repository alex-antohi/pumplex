"""The fast loop (ticket 10): the overlay check on M00 M04 M22 M44 F00 F22 F44 (all: on the 50 bodies). From docs/moodboard/lifter-3d/:
    uv run --with numpy --with scipy --with pillow python -B -u style_rule/heights/check7.py [150] [162.5] [all]"""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from style_rule import entry                                        # noqa: E402
from style_rule.tests.overlay_check import failures                  # noqa: E402

CODES = 'M00,M04,M22,M44,F00,F22,F44'.split(',')
if 'all' in sys.argv:
    CODES = [s + str(f) + str(m) for s in 'MF' for f in range(5) for m in range(5)]
start, rows = time.time(), 0
for h in [float(a) for a in sys.argv[1:] if a != 'all'] or [150.0]:
    for code in CODES:
        sex, fat, muscle = code[0], int(code[1]), int(code[2])
        t = time.time()
        small = entry.build(sex, h, muscle, fat)
        built = time.time() - t
        bad = failures(small, entry.full175(sex, muscle, fat))
        rows += len(bad)
        print(code, h, 'small body %.1f s' % built, ' | '.join('%s %s %g want %g' % b for b in bad), flush=True)
print('failing rows', rows, 'in %.0f s' % (time.time() - start))
