# traps/crack_test.py: crack hunt for base3 / base4 over the whole scapula range. Run: blender -b -P traps/crack_test.py -- <blend> [angles a,b,c]
# 1. closedness: edges used an odd number of times (voxel-corner touches count 4 = even) in the chest / trap pieces at rest.
# 2. seam test: trap vertices on the two cut planes (weight 0) posed vs the chest's own vertices at the same rest positions: max distance (must be 0).
# 3. see-through test: for a grid of scapula values (elevation -2..6 x protraction -3..3 x upward rotation -5..60, both sides) and angles, ray-cast the upper body on a 1 px grid
#    (as the renders: ortho, 1 art px per pixel), and count background pixels ENCLOSED by the body between z -75 and z -20 (not connected to the crop's top / left / right edge or the bottom).
import bpy, json, math, os, sys, time, itertools
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(HERE); sys.path.insert(0, os.path.join(BLD, 'engine')); sys.path.insert(0, HERE)
import fk, checks, trap_fk
a = sys.argv[sys.argv.index('--') + 1:]; BLEND = a[0]; ANG = [int(t) for t in a[1].split(',')] if len(a) > 1 else [0, 45, 90, 135, 180, 225, 270, 315]
bpy.ops.wm.open_mainfile(filepath=os.path.join(BLD, BLEND)); bpy.context.view_layer.update()
sk = fk.load_skeleton('M04'); PM = checks.partmap('base3'); O = bpy.data.objects
def world(ob):
    me = ob.data; n = len(me.vertices); v = np.zeros(n * 3); me.vertices.foreach_get('co', v); M = np.array(ob.matrix_world); return v.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3], [tuple(p.vertices) for p in me.polygons]
USE = ['head', 'chest', 'belly'] + [p + '_' + s for p in ('shoulder_cap', 'upper_arm', 'forearm', 'hand') for s in 'LR']
REST = {k: world(O[PM[k]]) for k in USE}
TR = {}
for s in 'LR':
    if 'trap_' + s in O: v, f = world(O['trap_' + s]); TR[s] = (v, f, tuple(O['trap_' + s]['trap_params']))
BLD_ = {}
for s in "LR":
    if "blade_" + s in O:
        v, f = world(O["blade_" + s]); BLD_[s] = (v, f, np.array([d.value for d in O["blade_" + s].data.attributes["blade_w"].data]), np.array([d.value for d in O["blade_" + s].data.attributes["blade_g"].data]))
print('blend', BLEND, 'trap parts', list(TR))
print("blade parts", list(BLD_))
# 1. closedness
def odd_edges(v, f):
    cnt = {}
    key = lambda p: tuple(np.round(p, 3))
    for q in f:
        for i in range(len(q)):
            e = tuple(sorted((key(v[q[i]]), key(v[q[(i + 1) % len(q)]])))); cnt[e] = cnt.get(e, 0) + 1
    return sum(1 for c in cnt.values() if c % 2)
print('CHECK odd edges: chest', odd_edges(*REST['chest']), 'trap', {s: odd_edges(TR[s][0], TR[s][1]) for s in TR})
# 2. seam: trap vertices on the cut planes vs the chest
def pose_all(sv):
    pose = {}
    for s in 'LR': pose['scapula_' + s] = dict(sv)
    return fk.fk(sk, pose, limits='off')['parts'], pose
worst = 0.0
rng = list(itertools.product((-2.0, 0.0, 3.0, 6.0), (-3.0, 0.0, 3.0), (-5.0, 0.0, 30.0, 60.0)))
for (e, pr, ur) in rng:
    sv = {'elevation_depression': e, 'protraction_retraction': pr, 'upward_rotation': ur}; P, pose = pose_all(sv)
    for s in TR:
        v, f, prm = TR[s]; Mt = trap_fk.trap_bone(P['chest'], s, e, pr, ur, sk['J']['scapula_' + s]); Q, _ = trap_fk.deform(v, np.zeros_like(v), prm, P['chest'], Mt, e)
        xn, xs, zb, zt = prm; seam = (np.abs(v[:, 0] - xn) < 1e-6) | (np.abs(v[:, 2] - zb) < 1e-6)
        Qc = np.c_[v[seam], np.ones(seam.sum())] @ P['chest'].T; worst = max(worst, float(np.abs(Q[seam] - Qc[:, :3]).max()))
print('CHECK seam (trap vs chest on the cut planes) max distance over %d scapula combos: %.6f px' % (len(rng), worst))
# 3. see-through
X0, X1, Z0, Z1 = -56, 56, -75, -20
def holes(mask):
    # mask True = hit. background = ~mask; flood from every edge cell of the crop (top, left, right, bottom)
    H, W = mask.shape; free = ~mask; seen = np.zeros_like(free); st = []
    for x in range(W):
        for y in (0, H - 1):
            if free[y, x] and not seen[y, x]: seen[y, x] = True; st.append((y, x))
    for y in range(H):
        for x in (0, W - 1):
            if free[y, x] and not seen[y, x]: seen[y, x] = True; st.append((y, x))
    while st:
        y, x = st.pop()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            Y, X = y + dy, x + dx
            if 0 <= Y < H and 0 <= X < W and free[Y, X] and not seen[Y, X]: seen[Y, X] = True; st.append((Y, X))
    return free & ~seen
gx = np.arange(X0, X1) + 0.5; gz = np.arange(Z0, Z1) + 0.5
total = 0; bad = []; t0 = time.time()
for (e, pr, ur) in rng:
    sv = {'elevation_depression': e, 'protraction_retraction': pr, 'upward_rotation': ur}; P, pose = pose_all(sv)
    verts, polys = [], []
    for k in USE:
        v, f = REST[k]; Q = np.c_[v, np.ones(len(v))] @ P[k].T; polys += [tuple(i + len(verts) for i in q) for q in f]; verts += [tuple(x) for x in Q[:, :3]]
    for s in TR:
        v, f, prm = TR[s]; Mt = trap_fk.trap_bone(P['chest'], s, e, pr, ur, sk['J']['scapula_' + s]); Q, _ = trap_fk.deform(v, np.zeros_like(v), prm, P['chest'], Mt, e)
        polys += [tuple(i + len(verts) for i in q) for q in f]; verts += [tuple(x) for x in Q]
    for s in BLD_:
        v, f, bw, bg = BLD_[s]; Mb, cc = trap_fk.blade_bone(P["chest"], s, e, pr, ur); Q = trap_fk.blade_deform(v, bw, bg, P["chest"], Mb, cc)
        polys += [tuple(i + len(verts) for i in q) for q in f]; verts += [tuple(x) for x in Q]
    bvh = BVHTree.FromPolygons(verts, polys)
    for ang in ANG:
        c, s_ = math.cos(math.radians(ang)), math.sin(math.radians(ang)); mask = np.zeros((len(gz), len(gx)), bool)
        for iz, z in enumerate(gz):
            for ix, x in enumerate(gx):
                # camera looks along +Y at angle 0; the turntable turns the figure about Z by ang: equivalent to turning the ray origin by -ang
                o = Vector((x * c + 300 * s_ * -1 * -1 * 0 + (-300) * s_ * 0, 0, 0))
                ox, oy = x * c - (-300) * s_ * -1, 0
                # origin on the view line: (x, -300) rotated by -ang ; direction (0, 1) rotated by -ang
                ox = x * c + (-300) * s_; oy = x * s_ * -1 + (-300) * c; dx, dy = s_, c
                # rotate by -ang: (px, py) -> (px c + py s, -px s + py c)
                ox = x * c + (-300) * s_; oy = -x * s_ + (-300) * c; dx = 0 * c + 1 * s_; dy = -0 * s_ + 1 * c
                if bvh.ray_cast(Vector((ox, oy, z)), Vector((dx, dy, 0)))[0] is not None: mask[iz, ix] = True
        hl = holes(mask[::-1]); n = int(hl.sum())
        if n: ys_, xs_ = np.nonzero(hl); bad.append((e, pr, ur, ang, n, int(xs_.mean() + X0), int(Z1 - ys_.mean()))); 
        total += n
print('CHECK see-through: %d views with enclosed background pixels, %d pixels in total, of %d views (%.0f s)' % (len(bad), total, len(rng) * len(ANG), time.time() - t0))
for b in bad[:40]: print("  HOLE e %g prot %g ur %g angle %d: %d px at X %d Z %d" % b)
