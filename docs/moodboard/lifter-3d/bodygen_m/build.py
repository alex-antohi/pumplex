"""Inputs -> MakeHuman sliders -> posed body. Writes out/<code>/parts.npz (quads, mm) and body.json (sliders, 17 joints).
uv run --with numpy --with scipy python -B build.py bodies | grid        (table: mapping.md)"""
import json, math, os, sys
import numpy as np
from scipy.spatial import cKDTree

import mhm
import mh

HERE = os.path.dirname(os.path.abspath(__file__))
HEIGHT_MM = {1: 1500, 2: 1600, 3: 1700, 4: 1800, 5: 1900}
WEIGHT = {'M': (0.40, 0.51, 0.625, 0.74, 0.85), 'F': (0.20, 0.35, 0.50, 0.65, 0.80)}    # fat step 0..4, read on the untrained body
MUSCLE = {'M': (0.0, 0.25, 0.50, 0.75, 1.00), 'F': (0.0, 0.35, 0.70, 1.00, 1.30)}    # step 0..4; the man distorts past MakeHuman's max, the woman less
MUSCLE_SIZE = {'M': 0.35, 'F': 0.45}     # weight slider added to the lean body from step 0 to step 4: muscle brings size, not only definition
EXAG_CAP = {'M': 1.5, 'F': 1.75}    # muscle slider at exaggeration 1
ARM_DEG = (12, 20)          # from vertical; opens past 20 only where the arm would go into the body
ARM_GAP_MM = 8
BODIES = [(s, m, f, 0) for s in 'MF' for m in (0, 4) for f in (0, 4)]     # superhero versions dropped by the owner
# our joint -> MakeHuman joint helper (the midline ones; limbs get l- / r-)
MID = [('pelvis', None, 'pelvis'), ('j_belt', 'pelvis', 'spine-4'), ('j_chest', 'j_belt', 'spine-3'), ('neck', 'j_chest', 'neck'), ('head', 'neck', 'head')]
LIMB = [('shoulder', 'j_chest', 'shoulder'), ('elbow', 'shoulder', 'elbow'), ('wrist', 'elbow', 'hand'),
        ('hip', 'pelvis', 'upper-leg'), ('knee', 'hip', 'knee'), ('ankle', 'knee', 'ankle')]


# the man's muscle also grows MakeHuman's own part sliders (chest, back, V shape, shoulders, limbs): the one muscle slider
# gives too little up to its max and distorts past it. Owner: step 4 may be as big as superhero B (1.2).
PARTS = {'vshape': 1.0, 'muscle-pectoral': 1.0, 'muscle-dorsi': 1.0, 'upperarm-shoulder-muscle': 1.0, 'upperarm-muscle': 1.0,
         'lowerarm-muscle': 0.7, 'upperleg-muscle': 0.4, 'lowerleg-muscle': 0.5, 'shoulder-dist': 0.5, 'waist-circ': -0.3}
MAN_PARTS = 1.2


def add_parts(v, k):
    for name, amount in PARTS.items():
        for target in mh.SLIDERS[name]:
            v = v + mh.pair(target, k * amount)
    return v


def muscle_slider(sex, muscle, exag):
    return MUSCLE[sex][muscle] + exag * (EXAG_CAP[sex] - MUSCLE[sex][4])


def lean_weight(sex, muscle_s):
    return WEIGHT[sex][0] + MUSCLE_SIZE[sex] * min(muscle_s, MUSCLE[sex][4]) / MUSCLE[sex][4]


def turn(p, pivot, angle, side):
    """turn points towards the body by angle (rad, one per point) about the pivot, in the x-z plane. side +1 = left"""
    d = p - pivot
    x = d[:, 0] * side
    c, s = np.cos(angle), np.sin(angle)
    out = p.copy()
    out[:, 0] = pivot[0] + side * (x * c + d[:, 2] * s)      # x outwards, z down is negative
    out[:, 2] = pivot[2] + (-x * s + d[:, 2] * c)
    return out


def pose(v):
    """arms down: each arm turns about its shoulder joint by angle x skin weight. returns (v, 17 joints, degrees)"""
    w = mhm.arm_masks(v)
    body = v[:mhm.NB]
    J = {n: mh.joint(v, n).copy() for n in mh.base()[2]}
    rest = {}
    for side, k in ((1, 'l'), (-1, 'r')):
        a = J[k + '-hand'] - J[k + '-shoulder']
        rest[k] = math.degrees(math.atan2(a[0] * side, -a[2]))
    still = cKDTree(body[(w[0] < 0.05) & (w[1] < 0.05)])
    elbow_s = np.linalg.norm(J['l-elbow'] - J['l-shoulder'])
    axis = (J['l-elbow'] - J['l-shoulder']) / elbow_s
    low = (w[0] > 0.98) & ((body - J['l-shoulder']) @ axis > elbow_s)       # forearm and hand

    def free(deg):
        p = turn(body[low], J['l-shoulder'], np.full(low.sum(), math.radians(rest['l'] - deg)), 1)
        return still.query(p)[0].min() >= ARM_GAP_MM
    deg = 30
    while deg > ARM_DEG[0] and free(deg - 1):
        deg -= 1
    out = body.copy()
    for i, (side, k) in enumerate(((1, 'l'), (-1, 'r'))):
        sh = J[k + '-shoulder']
        a = math.radians(rest[k] - deg)
        out = out + turn(body, sh, a * w[i], side) - body
        for n in ('elbow', 'hand'):
            J[k + '-' + n] = turn(J[k + '-' + n][None], sh, np.array([a]), side)[0]
    joints = [dict(name=n, parent=p, at=J[m]) for n, p, m in MID]
    for k, s in (('l', '_L'), ('r', '_R')):
        joints += [dict(name=n + s, parent=p if p in ('j_chest', 'pelvis') else p + s, at=J[k + '-' + m]) for n, p, m in LIMB]
    return out, joints, deg


def shape(sex, muscle_s, fat, height):
    """lean body at this muscle + what fat step `fat` adds to the UNTRAINED body (MakeHuman's weight slider does little on muscular ones)"""
    w = WEIGHT[sex]
    base = lean_weight(sex, muscle_s)
    v = mhm.body(sex, muscle_s, base, height)
    if sex == 'M':
        v = add_parts(v, MAN_PARTS * min(muscle_s, 1))
    if fat:
        v = v + mhm.body(sex, 0, w[fat], height) - mhm.body(sex, 0, w[0], height)
    return v


def make(code, sex, muscle_s, fat, inputs, height_mm=1700):
    lo, hi = 0.0, 1.0
    for _ in range(20):
        h = (lo + hi) / 2
        if mhm.stature(shape(sex, muscle_s, fat, h)) < height_mm:
            lo = h
        else:
            hi = h
    assert abs(mhm.stature(shape(sex, muscle_s, fat, h)) - height_mm) < 1, 'height out of the slider range'
    v = mhm.floor(shape(sex, muscle_s, fat, h))
    bf = mhm.tape(sex, v)[0]
    out, joints, deg = pose(v)
    folder = os.path.join(HERE, 'out', code)
    os.makedirs(folder, exist_ok=True)
    w = mhm.arm_masks(v)
    np.savez_compressed(os.path.join(folder, 'parts.npz'), v=out.astype(np.float32), q=mhm.QUADS, arm=(np.maximum(*w)).astype(np.float32))
    info = dict(inputs=inputs, sliders=dict(gender=int(sex == 'M'), age_years=25, muscle=round(muscle_s, 3), weight=round(lean_weight(sex, muscle_s), 3), fat_weight=WEIGHT[sex][fat], height=round(h, 4), proportions='neutral'),
                stature_mm=round(mhm.stature(out), 1), tape_bf=round(float(bf), 3), arm_deg=deg,
                joints=[dict(name=j['name'], parent=j['parent'], x=round(float(j['at'][0]), 2), y=round(float(j['at'][1]), 2), z=round(float(j['at'][2]), 2)) for j in joints])
    with open(os.path.join(folder, 'body.json'), 'w', encoding='utf-8') as fh:
        json.dump(info, fh, indent=1)
    print('%-16s muscle %.2f fat %d height %.3f  stature %.0f  arm %d deg  tape bf %.1f %%' % (code, muscle_s, fat, h, info['stature_mm'], deg, 100 * bf), flush=True)


def code_of(s, m, f, e):
    return '%s%d%d_h3_e%03d' % (s, m, f, e * 100)


def main(what):
    if what == 'bodies':
        for s, m, f, e in BODIES:
            make(code_of(s, m, f, e), s, muscle_slider(s, m, e), f, dict(sex=s, height=3, muscle=m, fat=f, exag=e))
    elif what == 'grid':
        for s in 'MF':
            for m in range(5):
                for f in range(5):
                    make('grid/%s%d%d' % (s, m, f), s, MUSCLE[s][m], f, dict(sex=s, height=3, muscle=m, fat=f, exag=0))


if __name__ == '__main__':
    main(sys.argv[1])
