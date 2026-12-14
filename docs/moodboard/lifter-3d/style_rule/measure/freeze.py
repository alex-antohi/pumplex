"""Measures the numbers of the rules on method 1's bodies and writes them into rules/*.json. Run it again only when a rule's numbers must change:
    uv run --with numpy --with scipy python -B measure/freeze.py     (from style_rule/)
The module never reads method 1 files; it reads only these json files."""
import csv
import json
import os
import sys
from types import SimpleNamespace

import numpy as np

STYLE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIFTER = os.path.dirname(STYLE)
sys.path[:0] = [LIFTER, os.path.join(LIFTER, 'blender', 'pilot', 'generator')]
import sections as SE                                    # noqa: E402
from style_rule import makehuman                         # noqa: E402
from style_rule.rules import arms, cubes                 # noqa: E402

FLOOR = 142                                              # method 1: the sole is at z -142
# method 1 body code = sex, fat, muscle
CORNERS = {'m0f0': '00', 'm4f0': '04', 'm0f4': '40', 'm4f4': '44'}


def write(name, data):
    with open(os.path.join(STYLE, 'rules', name + '.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(data, fh, indent=1)
    print('rules/%s.json' % name)


def skeleton_m1(body):
    with open(os.path.join(LIFTER, 'blender', 'engine', 'skeletons', body + '.json'), encoding='utf-8') as fh:
        return json.load(fh)['joints']


def style_rows():
    with open(os.path.join(LIFTER, 'style_test', 'factors_joints.csv'), encoding='utf-8') as fh:
        return {(r['region'], r['measure'], r['body']): r for r in csv.DictReader(fh)}


def by_muscle(value):
    """value(body) -> [muscle 0 (mean of M00, F00), muscle 4 (mean of M04, F04)]"""
    return [round((value('M00') + value('F00')) / 2, 4), round((value('M04') + value('F04')) / 2, 4)]


def widths_and_legs():
    rows = style_rows()
    regions = sorted({k[0] for k in rows if not k[0].startswith('head')})
    write('widths', {r: {m: by_muscle(lambda b: float(rows[(r, m, b)]['factor'])) for m in ('width', 'depth')} for r in regions})
    ratio = lambda m, b: float(rows[('knee', m, b)]['method1_norm']) / float(rows[('thigh_high', m, b)]['method1_norm'])
    write('legs', {'knee_over_thigh': {m: by_muscle(lambda b: ratio(m, b)) for m in ('width', 'depth')}})


def joints_x():
    out = {}
    for sex in 'MF':
        out[sex] = {n: {} for n in ('shoulder', 'hip', 'knee', 'ankle')}
        for corner, code in CORNERS.items():
            m, f = int(corner[1]), int(corner[3])
            J = makehuman.body(sex, 1750.0, m, f)['joints']
            m1 = skeleton_m1(sex + code)
            for n in out[sex]:
                out[sex][n][corner] = round(abs(m1[n + '_L'][0]) / abs(J[n + '_L'][0]), 6)
    write('joints_x', out)


def arm_factors():
    """method 1 upper arm box / the MakeHuman upper arm (hung straight, method 1's length) in the middle of the upper arm"""
    out = {'width': {}, 'depth': {}}
    for body, folder, muscle in (('M04', 'M04', 4), ('M00', 'M00_FLAT', 0), ('F00', 'F00_FLAT', 0), ('F04', 'F04_FLAT', 4)):
        ctx = SimpleNamespace(mesh=makehuman.body(body[0], 1750.0, muscle, 0))
        p, t, length = arms.hang(ctx, 'L', 'shoulder', 'elbow')
        m1 = skeleton_m1(body)
        z0, z1 = m1['shoulder_L'][2], m1['elbow_L'][2]
        s = (z0 - z1) / length
        z = z0 + s * p[:, 2]
        band = p[(z > -58) & (z < -48) & (t > -0.5) & (t <= 1.0)] * s
        with open(os.path.join(LIFTER, 'blender', 'pilot', folder, 'shape_report.json'), encoding='utf-8') as fh:
            box = json.load(fh)['parts']['upper_L']['box']
        out['width'][body] = (box['x'][1] - box['x'][0]) / np.ptp(band[:, 0])
        out['depth'][body] = (box['y'][1] - box['y'][0]) / np.ptp(band[:, 1])
    write('arms', {k: by_muscle(v.__getitem__) for k, v in out.items()})


def side_depth():
    heights, sect = {}, {}
    for sex in 'MF':
        sect[sex], heights[sex] = {}, {}
        for corner, code in CORNERS.items():
            f, m = int(code[0]), int(code[1])
            s = SE.clamp_min(SE.sections(sex, f, m))['sec']
            tr = {k: dict(s[k]) for k in SE.TRUNK}
            tr['crotch'] = dict(s['hips'], Z=s['thigh_high']['Z'] - 0.5, d=s['hips']['d'] * 0.9, share=0.5)
            for name, v in tr.items():
                z = round(v['Z'] + FLOOR, 3)
                assert heights[sex].setdefault(name, z) == z
                e = sect[sex].setdefault(name, {'depth': {}, 'front': {}})
                e['depth'][corner] = round(v['d'], 4)
                e['front'][corner] = round(v['share'], 4)
    write('side_depth', {'height': heights, 'sections': sect})


if __name__ == '__main__':
    assert cubes.CUBE_MM == 12.8
    widths_and_legs()
    joints_x()
    arm_factors()
    side_depth()
