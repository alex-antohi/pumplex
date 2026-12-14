"""MakeHuman CC0 assets -> numpy. assets/base.obj (hm08) + assets/targets/**.target (plain text: vertex index, dx, dy, dz).
Frame used here: mm, x = the body's left, -y = front, z = up (MakeHuman: decimetres, y up, faces +z)."""
import functools, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, 'assets')


def frame(p):
    """MakeHuman coordinates -> ours"""
    return np.column_stack((p[:, 0], -p[:, 2], p[:, 1])) * 100.0


@functools.lru_cache(None)
def base():
    """(all vertices n x 3, faces of the group 'body' as vertex index lists, {joint name: vertex indices})"""
    v, faces, joints, group = [], [], {}, ''
    with open(os.path.join(ASSETS, 'base.obj'), encoding='utf-8') as fh:
        for line in fh:
            if line.startswith('v '):
                v.append([float(a) for a in line.split()[1:4]])
            elif line.startswith('g '):
                group = line.split()[1]
            elif line.startswith('f '):
                f = [int(a.split('/')[0]) - 1 for a in line.split()[1:]]
                if group == 'body':
                    faces.append(f)
                elif group.startswith('joint-'):
                    joints.setdefault(group[6:], set()).update(f)
    return frame(np.array(v)), faces, {k: np.array(sorted(i)) for k, i in joints.items()}


@functools.lru_cache(None)
def target(name):
    """dense offsets (n x 3, mm) of targets/<name>.target"""
    n = len(base()[0])
    out = np.zeros((n, 3))
    with open(os.path.join(ASSETS, 'targets', name + '.target'), encoding='utf-8') as fh:
        rows = np.array([line.split() for line in fh if line.strip() and not line.startswith('#')], float).reshape(-1, 4)
    out[rows[:, 0].astype(int)] = frame(rows[:, 1:4])
    return out


# one slider s in -1..1 -> the decr or incr target; limbs are applied to both sides
def pair(name, s):
    if s == 0:
        return 0
    return abs(s) * target(name + ('-incr' if s > 0 else '-decr'))


SLIDERS = {
    **{k: ['measure/measure-%s' % k] for k in ('ankle-circ', 'bust-circ', 'calf-circ', 'hips-circ', 'knee-circ', 'neck-circ', 'thigh-circ', 'underbust-circ',
                                               'upperarm-circ', 'waist-circ', 'wrist-circ', 'shoulder-dist', 'frontchest-dist')},
    **{k: ['torso/torso-%s' % k] for k in ('muscle-pectoral', 'muscle-dorsi', 'scale-depth', 'scale-horiz', 'vshape')},
    **{'%s-%s' % (limb, kind): ['armslegs/%s-%s-%s' % (side, limb, kind) for side in 'lr']
       for limb in ('upperarm', 'lowerarm', 'upperleg', 'lowerleg') for kind in ('muscle', 'fat')},
    'upperarm-shoulder-muscle': ['armslegs/%s-upperarm-shoulder-muscle' % side for side in 'lr'],
    'buttocks-volume': ['buttocks/buttocks-volume'],
}


def body(sex, muscle, weight, sliders=()):
    """base + race (a third each) + universal muscle/weight (bilinear over min, average, max) + sliders. muscle, weight in 0..1, 0.5 = average"""
    g = {'M': 'male', 'F': 'female'}[sex]
    v = base()[0].copy()
    for race in ('african', 'asian', 'caucasian'):
        v += target('macrodetails/%s-%s-young' % (race, g)) / 3

    def tri(x):
        return {'min': max(0, 1 - 2 * x), 'average': 1 - abs(2 * x - 1), 'max': max(0, 2 * x - 1)}
    for mk, mw in tri(muscle).items():
        for wk, ww in tri(weight).items():
            if mw * ww:
                v += mw * ww * target('macrodetails/universal-%s-young-%smuscle-%sweight' % (g, mk, wk))
    for name, s in dict(sliders).items():
        for t in SLIDERS[name]:
            v += pair(t, s)
    return v


def joint(v, name):
    return v[base()[2][name]].mean(axis=0)
