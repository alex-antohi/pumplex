"""The MakeHuman body in plain numpy, no Blender: any sex, height in mm, muscle 0..4, fat 0..4.

The sliders, the pose (arms down) and the 17 joints are bodygen_m/build.py, read only. This file adds what Blender did in bodygen_m/blend.py
(one level of Catmull-Clark) and takes any height and any muscle / fat value between the steps.
Frame: mm, x = the body's left, -y = front, z = up, floor at z 0."""
import functools
import glob
import hashlib
import json
import os
import sys
import tempfile

import numpy as np
from scipy.spatial import cKDTree

_BODYGEN = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'bodygen_m')
if _BODYGEN not in sys.path:
    sys.path.insert(0, _BODYGEN)
import build as mhbuild    # noqa: E402
import mhm                 # noqa: E402

SLIDER = (-0.6, 1.6)       # height slider range searched; outside 0..1 carries MakeHuman's min / max line on


def _step(table, level):
    """value of a 0..4 step table at any level between the steps"""
    return float(np.interp(level, range(len(table)), table))


def _shape(sex, muscle, fat, slider):
    """build.shape() with the fat step as a number: lean body at this muscle + what the fat adds to the untrained body"""
    s = _step(mhbuild.MUSCLE[sex], muscle)
    v = mhbuild.shape(sex, s, 0, slider)
    w = mhbuild.WEIGHT[sex]
    if fat > 0:
        v = v + mhm.body(sex, 0, _step(w, fat), slider) - mhm.body(sex, 0, w[0], slider)
    return v


def _quads_subdivided(v, q):
    """one level of Catmull-Clark on a quad mesh (open edges keep the boundary rule) -> (vertices, triangles)"""
    n = len(v)
    face = v[q].mean(1)
    ends = np.stack((q, np.roll(q, -1, 1)), 2).reshape(-1, 2)
    edges, inverse, uses = np.unique(np.sort(ends, 1), axis=0, return_inverse=True, return_counts=True)
    inverse = inverse.reshape(-1)
    face_sum = np.zeros((len(edges), 3))
    np.add.at(face_sum, inverse, np.repeat(face, 4, axis=0))
    mid = v[edges].mean(1)
    border = uses == 1
    edge_point = np.where(border[:, None], mid, (v[edges].sum(1) + face_sum) / 4)
    valence = np.zeros(n)
    f_avg, r_avg, b_sum, b_count = np.zeros((n, 3)), np.zeros((n, 3)), np.zeros((n, 3)), np.zeros(n)
    np.add.at(valence, edges.ravel(), 1)
    np.add.at(r_avg, edges.ravel(), np.repeat(mid, 2, axis=0))
    faces_at = np.zeros(n)
    np.add.at(f_avg, q.ravel(), np.repeat(face, 4, axis=0))
    np.add.at(faces_at, q.ravel(), 1)
    for a, b in ((0, 1), (1, 0)):
        np.add.at(b_sum, edges[border, a], v[edges[border, b]])
        np.add.at(b_count, edges[border, a], 1)
    used = valence > 0
    out = v.copy()
    k = valence[used][:, None]
    out[used] = (f_avg[used] / faces_at[used][:, None] + 2 * r_avg[used] / k + (k - 3) * v[used]) / k
    edge_of_border = b_count == 2
    out[edge_of_border] = (6 * v[edge_of_border] + b_sum[edge_of_border]) / 8
    points = np.vstack((out, edge_point, face))
    corner_edge = n + inverse.reshape(-1, 4)
    centre = n + len(edges) + np.arange(len(q))
    quads = np.concatenate([np.stack((q[:, i], corner_edge[:, i], centre, corner_edge[:, i - 1]), 1) for i in range(4)])
    tris = np.concatenate((quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]))
    return points, tris


CACHE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cache')      # *.npz, not in git; safe to delete


@functools.lru_cache(maxsize=1)
def _version():
    """changes when this file or the code of bodygen_m, bodygen_c or bodygen changes, so that an old saved body is never used.
    The MakeHuman data files are fixed: delete cache/ if they ever change"""
    h = hashlib.sha1()
    top = os.path.dirname(_BODYGEN)
    for path in [os.path.abspath(__file__)] + [p for d in ('bodygen_m', 'bodygen_c', 'bodygen') for p in sorted(glob.glob(os.path.join(top, d, '*.py')))]:
        with open(path, 'rb') as fh:
            h.update(fh.read())
    return h.hexdigest()


@functools.lru_cache(maxsize=256)
def body(sex, height_mm, muscle, fat):
    """make_body(), saved on disk: the MakeHuman body never changes while the rules are edited, and it was half of the build time"""
    key = hashlib.sha1(repr((_version(), sex, float(height_mm), float(muscle), float(fat))).encode()).hexdigest()
    path = os.path.join(CACHE, key + '.npz')
    try:
        with np.load(path) as z:
            meta = json.loads(str(z['meta']))
            return dict(v=z['v'], t=z['t'], arm=z['arm'], joints=dict(zip(meta['joints'], z['joints'])), parents=meta['parents'])
    except Exception:            # not saved yet, or a broken file: make it
        pass
    b = make_body(sex, height_mm, muscle, fat)
    try:
        os.makedirs(CACHE, exist_ok=True)
        fd, tmp = tempfile.mkstemp(suffix='.npz', dir=CACHE)
        with os.fdopen(fd, 'wb') as fh:
            np.savez(fh, v=b['v'], t=b['t'], arm=b['arm'], joints=np.array(list(b['joints'].values())),
                     meta=json.dumps(dict(joints=list(b['joints']), parents=b['parents'])))
        os.replace(tmp, path)    # whole file or nothing: other processes may read at the same time
    except OSError:
        pass
    return b


def make_body(sex, height_mm, muscle, fat):
    """-> dict: v (vertices, mm), t (triangles), arm (0 trunk .. 1 arm, per vertex), joints {name: (3,) mm}, parents. The same inputs give the same body."""
    lo, hi = SLIDER
    for _ in range(30):
        mid = (lo + hi) / 2
        if mhm.stature(_shape(sex, muscle, fat, mid)) < height_mm:
            lo = mid
        else:
            hi = mid
    v = _shape(sex, muscle, fat, (lo + hi) / 2)
    if abs(mhm.stature(v) - height_mm) > 2:
        raise ValueError('%s: %.0f mm is outside the height range of the MakeHuman sliders' % (sex, height_mm))
    v = mhm.floor(v)
    weights = np.maximum(*mhm.arm_masks(v))
    posed, joints, _ = mhbuild.pose(v)
    points, tris = _quads_subdivided(np.asarray(posed, float), mhm.QUADS)
    arm = weights[:mhm.NB][cKDTree(posed).query(points)[1]]
    return dict(v=points, t=tris, arm=arm, joints={j['name']: np.asarray(j['at'], float) for j in joints},
                parents={j['name']: j['parent'] for j in joints})
