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
from style_rule import build, makehuman                  # noqa: E402
from style_rule.tests import common as T                 # noqa: E402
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


def widths():
    rows = style_rows()
    regions = sorted({k[0] for k in rows if not k[0].startswith('head')})
    write('widths', {r: {m: by_muscle(lambda b: float(rows[(r, m, b)]['factor'])) for m in ('width', 'depth')} for r in regions})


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
    # the hip rows: the depth of the built method 1 bodies, not of the section rules (rule 13; legs_and_hips() fits them)
    m1 = m1_sizes()
    for sex in 'MF':
        for name, sample in HIP_DEPTH.items():
            heights[sex][name] = SAMPLES[sample][1]
            e = sect[sex][name] = {'depth': {}, 'front': {}}
            for corner, code in CORNERS.items():
                e['depth'][corner] = float(m1[sex + code][sample][1])
                e['front'][corner] = m1[sex + code]['front_' + sample]
    write('side_depth', {'height': heights, 'sections': sect})


# ---- rule 13: the legs and hips, per sex and corner -------------------------------------------------------------------------------------------
# sample: (parts of the finished body, method 1 height in cubes above the floor)
SAMPLES = dict(ankle=(T.LEG_PARTS, 23), calf=(T.LEG_PARTS, 31), under_knee=(T.LEG_PARTS, 35), knee=(T.LEG_PARTS, 38), thigh_low=(T.LEG_PARTS, 42),
               thigh_mid=(T.LEG_PARTS, 47), thigh=(T.LEG_PARTS, 51), crotch=(T.HIP_PARTS, 55), hips=(T.HIP_PARTS, 61), belly=(T.HIP_PARTS, 67))
M1_PARTS = {T.LEG_PARTS: ('thigh_L', 'shin_L'), T.HIP_PARTS: ('torso_belly', 'torso_chest', 'shorts', 'thigh_L')}
# the leg factor regions and the sample each one is fitted on
LEG_FIT = dict(ankle='ankle', calf='calf', knee='under_knee', thigh_high='thigh')
HIP_FIT = dict(crotch='crotch', buttock='crotch', hips='hips', belly='belly')       # widths only; the depth is in side_depth.json
HIP_DEPTH = dict(crotch='crotch', hips='hips', belly='belly')
ROUNDS, DAMP = 8, 0.6


def m1_sizes():
    """{body (method 1 code): {sample: [width, depth], 'front_<hip sample>': front share of the depth}} from measure/m1_rows.json"""
    with open(os.path.join(STYLE, 'measure', 'm1_rows.json'), encoding='utf-8') as fh:
        rows = json.load(fh)
    out = {}
    for body, parts in rows.items():
        out[body] = {}
        for name, (kind, h) in SAMPLES.items():
            found = [parts[p][str(h - FLOOR)] for p in M1_PARTS[kind] if str(h - FLOOR) in parts[p]]
            x0, x1 = min(r[0] for r in found), max(r[1] for r in found)
            y0, y1 = min(r[2] for r in found), max(r[3] for r in found)
            if kind == T.HIP_PARTS:
                x0, x1 = -max(-x0, x1), max(-x0, x1)                          # both sides
                out[body]['front_' + name] = round(-y0 / (y1 - y0), 4)
            out[body][name] = [x1 - x0, y1 - y0]
    return out


def read(name):
    with open(os.path.join(STYLE, 'rules', name + '.json'), encoding='utf-8') as fh:
        return json.load(fh)


def legs_and_hips():
    """Fits leg_hip.json, legs.json and the hip rows of side_depth.json so that the finished corner bodies have method 1's sizes.
    Every corner uses only its own numbers, so each is fitted alone: factor *= (method 1 / built) ** DAMP."""
    m1, rows = m1_sizes(), style_rows()
    start = lambda region, m, muscle: by_muscle(lambda b: float(rows[(region, m, b)]['factor']))[muscle // 4]
    ratio = lambda m, muscle: by_muscle(lambda b: float(rows[('knee', m, b)]['method1_norm']) / float(rows[('thigh_high', m, b)]['method1_norm']))[muscle // 4]
    table, taper, side = {}, {'width': {}, 'depth': {}}, read('side_depth')
    for sex in 'MF':
        table[sex] = {r: {m: {c: start(r, m, int(c[1])) for c in CORNERS} for m in ('width', 'depth')} for r in LEG_FIT}
        table[sex].update({r: {'width': {c: start('hips' if r == 'belly' else r, 'width', int(c[1])) for c in CORNERS}} for r in HIP_FIT})
    for m in ('width', 'depth'):
        taper[m] = {sex: {c: ratio(m, int(c[1])) for c in CORNERS} for sex in 'MF'}
    legs = {'knee_over_thigh': {sex: {m: taper[m][sex] for m in taper} for sex in 'MF'}}

    def save():
        for sex in 'MF':
            for a, b in (('thigh_low', 'knee'), ('thigh_mid', 'thigh_high')):        # the taper overrides these two
                table[sex][a] = table[sex][b]
        for name, data in (('leg_hip', table), ('legs', legs), ('side_depth', side)):
            with open(os.path.join(STYLE, 'rules', name + '.json'), 'w', encoding='utf-8', newline='\n') as fh:
                json.dump(data, fh, indent=1)

    save()
    for _ in range(ROUNDS):
        for sex in 'MF':
            for corner, code in CORNERS.items():
                b = build(sex, 175, int(corner[1]), int(corner[3]))
                want = m1[sex + code]
                # rule 8 caps the shin at the knee: a method 1 shin that is wider than its knee cannot be fitted
                off = {n: [min(want[n][i], want['knee'][i] if n in ('ankle', 'calf', 'under_knee') else want[n][i]) / v
                           for i, v in enumerate(T.section(b, *SAMPLES[n]))] for n in SAMPLES}
                for region, sample in {**LEG_FIT, **HIP_FIT}.items():
                    for i, m in enumerate(table[sex][region]):
                        table[sex][region][m][corner] = round(table[sex][region][m][corner] * off[sample][i] ** DAMP, 4)
                for i, m in enumerate(('width', 'depth')):
                    legs['knee_over_thigh'][sex][m][corner] = round(min(legs['knee_over_thigh'][sex][m][corner] * off['knee'][i] ** DAMP, 1.0), 4)
                for name, sample in HIP_DEPTH.items():
                    d = side['sections'][sex][name]['depth']
                    d[corner] = round(d[corner] * off[sample][1] ** DAMP, 3)
        save()
    for name in ('leg_hip', 'legs', 'side_depth'):
        print('rules/%s.json' % name)
    with open(os.path.join(STYLE, 'tests', 'm1_legs_hips.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump({'heights': {n: h for n, (_, h) in SAMPLES.items()},
                   'sizes': {b: {n: v[n] for n in SAMPLES} for b, v in m1.items()}}, fh, separators=(',', ':'))
    print('tests/m1_legs_hips.json')


if __name__ == '__main__':
    assert cubes.CUBE_MM == 12.8
    widths()
    joints_x()
    arm_factors()
    side_depth()
    legs_and_hips()
    import freeze_trunk                                  # rules 15 and 16 (trunk and arms), after the legs and hips
    freeze_trunk.main()
