"""Measures how much of each limb zone is light or dark in method 1's front pictures, once, into tests/m1_limbs.json (rule 18: the light and dark areas of the limbs, for the sessions that give the limbs their shape; nothing is painted from it).
From docs/moodboard/lifter-3d/:
    uv run --with numpy --with scipy --with pillow python -B style_rule/measure/freeze_limbs.py [BASELINE_DIR]
Input: method 1's lit front pictures (blender/pilot/frames/<folder>/stand_000.png, 1 cube = 1 pixel, saved x 4) and, as a baseline, the new bodies' pictures
with plain limbs (BASELINE_DIR/<code>_175/stand_000.png; they come from the build before the limb shading, because the render light gives a plain limb some tone).
The picture rows: row y = 149 - k (k = cubes above the floor); the zones are given against the joint rows of the body (the module's own landmarks).
For each corner body and zone: the share of the zone's cubes that are light (column 3, 4) or dark (column 0, 1) in method 1 and in the baseline.
Only the numbers in tests/m1_limbs.json are used by the tests; the module reads none of it."""
import json
import os
import sys
from unittest import mock

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
RULE = os.path.dirname(HERE)
LIFTER = os.path.dirname(RULE)
sys.path.insert(0, LIFTER)
import style_rule                               # noqa: E402
from style_rule.rules import detail_lines       # noqa: E402

BODIES = {'M04': 'M04', 'M00': 'M00_FLAT', 'M40': 'M40_FLAT', 'M44': 'M44_FLAT', 'F00': 'F00_FLAT', 'F04': 'F04_FLAT', 'F40': 'F40_FLAT', 'F44': 'F44_FLAT'}
RANK = {'5e3548': 0, '8c605c': 1, 'd39a6a': 2, 'e4bc97': 3, 'f6dcc0': 4}
INK = '0b0414'
# zone: (limb, joint above, joint below or None, rows from the joint at the top, rows from the joint at the bottom, u from, u to, kind)
# k = joint + offset; u = 0 at the outer edge of the limb, 1 at the inner edge; kind: light = column 3 or 4, dark = column 0 or 1
ZONES = {
    'delt_light':   ('arm', 'shoulder', +9.0, +1.0, 0.00, 0.55, 'light'),
    'delt_crease':  ('arm', 'shoulder', +0.5, -1.5, 0.00, 0.45, 'dark'),
    'biceps_light': ('arm', 'shoulder', -3.5, None, 0.00, 0.35, 'light'),          # down to the elbow + 8
    'elbow_crease': ('arm', 'elbow', +6.0, +1.0, 0.00, 0.70, 'dark'),
    'fore_light':   ('arm', 'elbow', -1.5, -9.5, 0.00, 0.40, 'light'),
    'wrist_crease': ('arm', 'wrist', +4.0, 0.0, 0.00, 0.70, 'dark'),
    'thigh_light':  ('leg', 'hip', +0.5, -6.5, 0.05, 0.60, 'light'),
    'knee_crease':  ('leg', 'knee', +3.5, -2.5, 0.00, 1.00, 'dark'),
    'shin_light':   ('leg', 'knee', -3.0, -12.0, 0.00, 0.30, 'light'),
}


def ranks(path):
    a = np.array(Image.open(path).convert('RGBA'))[2::4, 2::4]
    rk = np.full(a.shape[:2], -2)
    for y in range(a.shape[0]):
        for x in range(a.shape[1]):
            if a[y, x, 3]:
                h = '%02x%02x%02x' % tuple(a[y, x, :3])
                rk[y, x] = RANK.get(h, -4 if h == INK else -3)
    return rk


def runs(rk, y0, y1, xl, xr):
    """per picture row: (first x, last x) of the skin run at the left silhouette (the picture's left limb)"""
    out = {}
    for y in range(y0, y1):
        skin = np.flatnonzero(rk[y, xl:xr] >= 0)
        if len(skin) < 4:
            continue
        s = e = int(skin[0])
        while e + 1 < xr - xl and rk[y, xl + e + 1] >= 0:
            e += 1
        out[y] = (xl + s, xl + e)
    return out


def shares(rk, lm, zone, rows_of):
    limb, joint, top, bottom, u0, u1, kind = zone
    if bottom is None:
        bottom = lm['elbow'] + 8 - lm[joint]
    k_hi, k_lo = lm[joint] + top, lm[joint] + bottom
    hits = total = 0
    for y, (o, e) in rows_of.items():
        k = 149 - y
        if not k_lo <= k <= k_hi:
            continue
        w = e - o + 1
        for x in range(o, e + 1):
            if u0 <= (x - o) / w < u1:
                total += 1
                hits += (rk[y, x] >= 3) if kind == 'light' else (0 <= rk[y, x] <= 1)
    return round(hits / total, 3) if total else None


def landmarks(code):
    seen = {}
    with mock.patch.object(detail_lines, 'apply', lambda ctx: seen.setdefault('ctx', ctx)):
        style_rule.build(code[0], 175, int(code[2]), int(code[1]))
    return {k: float(v) for k, v in seen['ctx'].lm.items()}


def main(base_dir):
    out = {}
    for code, folder in BODIES.items():
        lm = landmarks(code)
        entry = {}
        for tag, path in (('m1', os.path.join(LIFTER, 'blender', 'pilot', 'frames', folder, 'stand_000.png')),
                          ('plain', os.path.join(base_dir, code + '_175', 'stand_000.png'))):
            rk = ranks(path)
            arm_rows = runs(rk, 40, 99, 15, 66)
            leg_rows = runs(rk, 91, 129, 46, 80)
            entry[tag] = {z: shares(rk, lm, spec, arm_rows if spec[0] == 'arm' else leg_rows) for z, spec in ZONES.items()}
        out[code] = entry
        print(code, {z: (entry['m1'][z], entry['plain'][z]) for z in ZONES})
    with open(os.path.join(RULE, 'tests', 'm1_limbs.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(dict(note='share of the cubes of a zone that are light (column 3, 4) or dark (column 0, 1) in the front picture; m1 = method 1, plain = the new body before the limb shading. Made by measure/freeze_limbs.py.',
                       zones={z: list(v) for z, v in ZONES.items()}, bodies=out), fh, indent=1)
    print('tests/m1_limbs.json written')


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(RULE, 'render', 'frames'))
