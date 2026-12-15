"""Rules 15 and 16: measures method 1's trunk and upper arms on the 8 corner bodies and fits the style factors, the trunk depth sections and the
front shares so that the finished corner bodies have method 1's sizes. Writes rules/trunk_arm.json, the upper rows of rules/side_depth.json and
tests/m1_trunk_arms.json. Run it after freeze.py (freeze.py calls it at the end):
    uv run --with numpy --with scipy python -B measure/freeze_trunk.py     (from style_rule/)
The module never reads method 1 files; the tests read only tests/m1_trunk_arms.json."""
import json
import os
import sys

STYLE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [os.path.dirname(STYLE)]
from style_rule import build                                            # noqa: E402
from style_rule.rules import widths                                     # noqa: E402
from style_rule.tests import trunk_arm_common as T                      # noqa: E402

FLOOR = 142
CORNERS = {'m0f0': '00', 'm4f0': '04', 'm0f4': '40', 'm4f4': '44'}      # method 1 body code = sex, fat, muscle
REGIONS = ['waist', 'r80', 'r86', 'r92', 'r97']                          # trunk width regions, at the samples T.TRUNK_AT
TOP_MAX = 101
SECTIONS = dict(zip(['waist', 'r80', 'r86', 'r92', 'r97', 'r101'], T.TRUNK_AT + ('top',)))      # trunk depth sections and the sample each one is fitted on
SECTION_HEIGHT = dict(waist=74.5, r80=80, r86=86, r92=92, r97=97, r101=101)
OLD_DEPTH = dict(waist='waist', r80='rib10', r86='chest', r92='chest', r97='shoulder', r101='shoulder')      # the old sections they start from
ROUNDS, DAMP = 10, 0.6


def read(path):
    with open(path, encoding='utf-8') as fh:
        return json.load(fh)


def m1_targets():
    """{body: {'shoulder': height, 'trunk': {h: [w, d, front]}, 'arm': {h: [w, d, outer x]}}} from measure/m1_rows.json"""
    rows, out = read(os.path.join(STYLE, 'measure', 'm1_rows.json')), {}
    for body, parts in rows.items():
        sk = read(os.path.join(os.path.dirname(STYLE), 'blender', 'engine', 'skeletons', body + '.json'))['joints']
        shoulder = round(sk['shoulder_L'][2] + FLOOR, 2)
        top = min(TOP_MAX, int(round(shoulder)) - 1)         # the top sample: the row under the shoulder joint (above it method 1 has the neck)
        out[body] = dict(shoulder=shoulder, top=top, trunk={}, arm={})
        for kind, names, hs in (('trunk', ('torso_chest', 'torso_belly', 'shorts'), T.TRUNK_AT + (top,) + T.HOLDOUT), ('arm', ('upper_L', 'shoulder_L'), T.ARM_AT)):
            for h in hs:
                found = [parts[n][str(h - FLOOR)] for n in names if str(h - FLOOR) in parts[n]]
                x0, x1 = min(r[0] for r in found), max(r[1] for r in found)
                y0, y1 = min(r[2] for r in found), max(r[3] for r in found)
                if kind == 'trunk':
                    out[body][kind][h] = [2 * max(-x0, x1), y1 - y0, round(-y0 / (y1 - y0), 4)]
                else:
                    out[body][kind][h] = [x1 - x0, y1 - y0, -x0]
    return out


def write(name, data, indent=1):
    with open(os.path.join(STYLE, *name), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(data, fh, indent=indent) if indent else json.dump(data, fh, separators=(',', ':'))


def write_targets(m1):
    write(('tests', 'm1_trunk_arms.json'), {'heights': {'trunk': list(T.TRUNK_AT), 'holdout': list(T.HOLDOUT), 'arm': list(T.ARM_AT)},
                                           'sizes': {b: {k: {str(h): v for h, v in d.items()} if isinstance(d, dict) else d for k, d in m.items()} for b, m in m1.items()}},
          indent=None)


def main():
    m1 = m1_targets()
    old, side, arms0 = read(os.path.join(STYLE, 'rules', 'widths.json')), read(os.path.join(STYLE, 'rules', 'side_depth.json')), \
        read(os.path.join(STYLE, 'rules', 'arms.json')) if os.path.exists(os.path.join(STYLE, 'rules', 'arms.json')) else None
    old_depth = {sex: {n: side['sections'][sex][n] for n in side['sections'][sex]} for sex in 'MF'}
    start = lambda region, m, c: old[widths.OLD.get(region, region)][m][int(c[1]) // 4]
    table = {}
    for sex in 'MF':
        table[sex] = {r: {'width': {c: start(r, 'width', c) for c in CORNERS}} for r in REGIONS}
        table[sex]['arm'] = {m: {end: {c: arms0[m][int(c[1]) // 4] for c in CORNERS} for end in ('low', 'high')} for m in ('width', 'depth')}
        for n in SECTIONS:
            old_sec = old_depth[sex].get(OLD_DEPTH[n]) or old_depth[sex][n]
            side['sections'][sex][n] = {'depth': dict(old_sec['depth']), 'front': dict(old_sec['front'])}
            side['height'][sex][n] = SECTION_HEIGHT[n]
        for gone in ('iliac', 'rib10', 'chest', 'shoulder'):
            side['sections'][sex].pop(gone, None)
            side['height'][sex].pop(gone, None)

    def save():
        for sex in 'MF':
            table[sex]['shoulder'] = {'width': dict(table[sex]['r97']['width'], **{c: v for c, v in own_shoulder[sex].items()})}
        write(('rules', 'trunk_arm.json'), table)
        write(('rules', 'side_depth.json'), side)

    own_shoulder = {sex: {} for sex in 'MF'}      # the corners whose shoulder joint is high enough to have its own row; the others use the r97 value

    def tie():
        for sex in 'MF':
            for c, code in CORNERS.items():
                if m1[sex + code]['top'] <= T.TRUNK_AT[-1] or c not in own_shoulder[sex]:
                    own_shoulder[sex][c] = table[sex]['r97']['width'][c]

    tie()
    save()
    for rnd in range(ROUNDS):
        worst = 0
        for sex in 'MF':
            for corner, code in CORNERS.items():
                b = build(sex, 175, int(corner[1]), int(corner[3]))
                want = m1[sex + code]
                S = want['shoulder']
                top = want['top']
                if top > T.TRUNK_AT[-1]:
                    got = T.trunk_row(b, top, S)
                    own_shoulder[sex][corner] = round(own_shoulder[sex].get(corner, table[sex]['r97']['width'][corner]) * (want['trunk'][top][0] / got[0]) ** DAMP, 4)
                for region, h in zip(REGIONS, T.TRUNK_AT):
                    got = T.trunk_row(b, h, S)
                    worst = max(worst, abs(got[0] - want['trunk'][h][0]))
                    t = table[sex][region]['width']
                    t[corner] = round(t[corner] * (want['trunk'][h][0] / got[0]) ** DAMP, 4)
                for name, h in ((n, top if h == 'top' else h) for n, h in SECTIONS.items()):
                    got = T.trunk_row(b, h, S)
                    worst = max(worst, abs(got[1] - want['trunk'][h][1]))
                    sec = side['sections'][sex][name]
                    sec['depth'][corner] = round(sec['depth'][corner] * (want['trunk'][h][1] / got[1]) ** DAMP, 3)
                    sec['front'][corner] = round(min(max(sec['front'][corner] + 0.8 * (want['trunk'][h][2] - got[2]), 0.2), 0.8), 4)
                for i, m in enumerate(('width', 'depth')):
                    for end, hs in (('low', T.ARM_AT[:2]), ('high', T.ARM_AT[3:])):
                        ratio = 1.0
                        for h in hs:
                            ratio *= (want['arm'][h][i] / T.arm_row(b, h, S)[i]) ** (1 / len(hs))
                        t = table[sex]['arm'][m][end]
                        t[corner] = round(t[corner] * ratio ** DAMP, 4)
                for h in T.ARM_AT:
                    worst = max(worst, abs(T.arm_row(b, h, S)[0] - want['arm'][h][0]), abs(T.arm_row(b, h, S)[1] - want['arm'][h][1]))
        tie()
        save()
        print('round', rnd, 'worst size error (cubes)', worst)
    write_targets(m1)
    print('rules/trunk_arm.json, rules/side_depth.json, tests/m1_trunk_arms.json')


if __name__ == '__main__':
    main()
