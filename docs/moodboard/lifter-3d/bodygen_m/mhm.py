"""MakeHuman's own macro sliders (gender, age = young, muscle, weight, height), nothing fitted. mm, z up, x = body's left, -y = front.
Base, race and muscle/weight targets through option C's loader (../bodygen_c/mh.py, read only); height targets from assets/ here."""
import functools, os, sys
import numpy as np
from scipy.spatial import ConvexHull

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, '..', 'bodygen_c'), os.path.join(HERE, '..', 'bodygen')]
sys.dont_write_bytecode = True
import ansur
import geo
import mh

HEIGHT_DIR = os.path.join(HERE, 'assets', 'targets', 'macrodetails', 'height')
NB = geo.NB                      # the body group is vertices 0..NB-1; everything after is helper geometry and joint cubes
QUADS = np.array(mh.base()[1])


@functools.lru_cache(None)
def height_target(name):
    out = np.zeros((len(mh.base()[0]), 3))
    with open(os.path.join(HEIGHT_DIR, name + '.target'), encoding='utf-8') as fh:
        rows = np.array([line.split() for line in fh if line.strip() and not line.startswith('#')], float).reshape(-1, 4)
    out[rows[:, 0].astype(int)] = mh.frame(rows[:, 1:4])
    return out


def tri(x):
    """MakeHuman's three-way blend of a 0..1 slider; above 1 it carries the average -> max line on (our exaggeration)"""
    if x > 1:
        k = 2 * x - 1
        return {'min': 0, 'average': 1 - k, 'max': k}
    return {'min': max(0, 1 - 2 * x), 'average': 1 - abs(2 * x - 1), 'max': max(0, 2 * x - 1)}


def body(sex, muscle, weight, height=0.5):
    """all vertices (n x 3, mm), feet not yet on the floor"""
    g = {'M': 'male', 'F': 'female'}[sex]
    v = mh.base()[0].copy()
    for race in ('african', 'asian', 'caucasian'):
        v += mh.target('macrodetails/%s-%s-young' % (race, g)) / 3
    for mk, mw in tri(muscle).items():
        for wk, ww in tri(weight).items():
            if mw * ww:
                v += mw * ww * mh.target('macrodetails/universal-%s-young-%smuscle-%sweight' % (g, mk, wk))
    # height targets: no extrapolation past max muscle
    side, amount = ('max', 2 * height - 1) if height > 0.5 else ('min', 1 - 2 * height)
    if amount:
        for mk, mw in tri(min(muscle, 1)).items():
            for wk, ww in tri(weight).items():
                if mw * ww:
                    v += amount * mw * ww * height_target('%s-young-%smuscle-%sweight-%sheight' % (g, mk, wk, side))
    return v


def stature(v):
    return float(np.ptp(v[:NB, 2]))


def solve_height(sex, muscle, weight, mm):
    """the height slider value (0..1) at which the mesh stands mm tall"""
    lo, hi = 0.0, 1.0
    a, b = stature(body(sex, muscle, weight, lo)), stature(body(sex, muscle, weight, hi))
    if not a <= mm <= b:
        raise ValueError('%s: %d mm outside the slider range %.0f..%.0f' % (sex, mm, a, b))
    for _ in range(30):
        mid = (lo + hi) / 2
        if stature(body(sex, muscle, weight, mid)) < mm:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


def floor(v):
    return v - (0, 0, v[:NB, 2].min())


def girth(v, z, keep):
    """tape around the trunk at height z: convex hull of the cut, arms left out"""
    p = geo.cut(v, z, keep)
    return float(ConvexHull(p[:, :2]).area)


def arm_masks(v):
    """(left weights, right weights) on the body vertices, 0 trunk .. 1 arm"""
    jt = {n: mh.joint(v, n) for n in ('l-shoulder', 'l-elbow', 'l-hand', 'l-finger-3-4')}
    return geo.arm_weights(v, jt, 1), geo.arm_weights(v, jt, -1)


def tape(sex, v):
    """body fat by the US DoD tape equation (the one the ANSUR data uses), read off the mesh: neck, waist at 0.599 H, hips"""
    v = floor(v)
    H = stature(v)
    l, r = arm_masks(v)
    keep = (l < 0.5) & (r < 0.5)
    waist = girth(v, 0.599 * H, keep)
    neck = min(girth(v, z, keep) for z in np.linspace(0.85, 0.89, 9) * H)
    hips = max(girth(v, z, keep) for z in np.linspace(0.47, 0.55, 9) * H)
    o = dict(waistcircumference=waist, neckcircumference=neck, buttockcircumference=hips, stature=H)
    return ansur.tape_bf(sex, o), waist, neck, hips
