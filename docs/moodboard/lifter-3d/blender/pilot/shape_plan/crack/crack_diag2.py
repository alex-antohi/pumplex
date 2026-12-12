# pilot/crack_body.py: STEP 8 test = traps/crack_test.py for any body (copy, <body> argument, a smaller scapula grid: elevation 0 / 6, upward rotation 0 / 60, protraction 0; 8 angles). Run: blender -b -P pilot/crack_body.py -- <abs blend> <body> [angles]
# original: traps/crack_test.py: crack hunt for base3 / base4 over the whole scapula range. Run: blender -b -P traps/crack_test.py -- <blend> [angles a,b,c]
# 1. closedness: edges used an odd number of times (voxel-corner touches count 4 = even) in the chest / trap pieces at rest.
# 2. seam test: trap vertices on the two cut planes (weight 0) posed vs the chest's own vertices at the same rest positions: max distance (must be 0).
# 3. see-through test: for a grid of scapula values (elevation -2..6 x protraction -3..3 x upward rotation -5..60, both sides) and angles, ray-cast the upper body on a 1 px grid
#    (as the renders: ortho, 1 art px per pixel), and count background pixels ENCLOSED by the body between z -75 and z -20 (not connected to the crop's top / left / right edge or the bottom).
import bpy, json, math, os, sys, time, itertools
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
HERE = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))), "traps"); BLD = os.path.dirname(HERE); sys.path.insert(0, os.path.join(BLD, "engine")); sys.path.insert(0, HERE)
import fk, checks, trap_fk
a = sys.argv[sys.argv.index('--') + 1:]; BLEND = a[0]; BODY = a[1]; ANG = [int(t) for t in a[2].split(',')] if len(a) > 2 else [0, 45, 90, 135, 180, 225, 270, 315]
bpy.ops.wm.open_mainfile(filepath=os.path.join(BLD, BLEND)); bpy.context.view_layer.update()
sk = fk.load_skeleton(BODY); PM = checks.partmap('base3'); O = bpy.data.objects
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
rng = list(itertools.product((0.0, 6.0), (0.0,), (0.0, 60.0)))
for (e, pr, ur) in rng:
    sv = {'elevation_depression': e, 'protraction_retraction': pr, 'upward_rotation': ur}; P, pose = pose_all(sv)
    for s in TR:
        v, f, prm = TR[s]; Mt = trap_fk.trap_bone(P['chest'], s, e, pr, ur, sk['J']['scapula_' + s]); Q, _ = trap_fk.deform(v, np.zeros_like(v), prm, P['chest'], Mt, e)
        xn, xs, zb, zt = prm; seam = (np.abs(v[:, 0] - xn) < 1e-6) | (np.abs(v[:, 2] - zb) < 1e-6)
        Qc = np.c_[v[seam], np.ones(seam.sum())] @ P['chest'].T; worst = max(worst, float(np.abs(Q[seam] - Qc[:, :3]).max()))
print('CHECK seam (trap vs chest on the cut planes) max distance over %d scapula combos: %.6f px' % (len(rng), worst))
# ---- scratch diagnosis (shape_plan/crack): WHERE are the new enclosed pixels, per component; and the same count with the arms left out ----
X0, X1, Z0, Z1 = -56, 56, -75, -20
gx = np.arange(X0, X1) + 0.5; gz = np.arange(Z0, Z1) + 0.5
def holes(mask):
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
def comps(hl):
    H, W = hl.shape; seen = np.zeros_like(hl); out = []
    for y in range(H):
        for x in range(W):
            if hl[y, x] and not seen[y, x]:
                st = [(y, x)]; seen[y, x] = True; c = []
                while st:
                    a, b = st.pop(); c.append((a, b))
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        Y, X = a + dy, b + dx
                        if 0 <= Y < H and 0 <= X < W and hl[Y, X] and not seen[Y, X]: seen[Y, X] = True; st.append((Y, X))
                ys = [p[0] for p in c]; xs = [p[1] for p in c]
                out.append((len(c), min(xs) + X0, max(xs) + X0, Z1 - 1 - max(ys), Z1 - 1 - min(ys)))      # n, x range, z range (world)
    return out
def mask_of(P, e, pr, ur, ang, parts, traps=True):
    verts, polys = [], []
    for k in parts:
        v, f = REST[k]; Q = np.c_[v, np.ones(len(v))] @ P[k].T; polys += [tuple(i + len(verts) for i in q) for q in f]; verts += [tuple(x) for x in Q[:, :3]]
    if traps:
        for s in TR:
            v, f, prm = TR[s]; Mt = trap_fk.trap_bone(P['chest'], s, e, pr, ur, sk['J']['scapula_' + s]); Q, _ = trap_fk.deform(v, np.zeros_like(v), prm, P['chest'], Mt, e)
            polys += [tuple(i + len(verts) for i in q) for q in f]; verts += [tuple(x) for x in Q]
        for s in BLD_:
            v, f, bw, bg = BLD_[s]; Mb, cc = trap_fk.blade_bone(P["chest"], s, e, pr, ur); Q = trap_fk.blade_deform(v, bw, bg, P["chest"], Mb, cc)
            polys += [tuple(i + len(verts) for i in q) for q in f]; verts += [tuple(x) for x in Q]
    bvh = BVHTree.FromPolygons(verts, polys); c, s_ = math.cos(math.radians(ang)), math.sin(math.radians(ang)); mask = np.zeros((len(gz), len(gx)), bool)
    for iz, z in enumerate(gz):
        for ix, x in enumerate(gx):
            ox = x * c + (-300) * s_; oy = -x * s_ + (-300) * c
            if bvh.ray_cast(Vector((ox, oy, z)), Vector((s_, c, 0)))[0] is not None: mask[iz, ix] = True
    return mask[::-1]
# ---- diag 2: for every hole component, which parts close it (leave a group out: is the pixel still enclosed?) + the head / trap profile in the front view ----
ARMS = [p + '_' + s for p in ('upper_arm', 'forearm', 'hand') for s in 'LR']; CAPS = ['shoulder_cap_L', 'shoulder_cap_R']
SETS = {'noarm': ([k for k in USE if k not in ARMS], True), 'nohead': ([k for k in USE if k != 'head'], True), 'nocap': ([k for k in USE if k not in ARMS + CAPS], True), 'notrap': (USE, False)}
def low(mask):      # per column: world Z of the lowest hit and of the highest hit (front view), or None
    out = {}
    for ix in range(mask.shape[1]):
        ys = np.nonzero(mask[:, ix])[0]
        if len(ys): out[ix + X0] = (Z1 - 1 - ys.max(), Z1 - ys.min())
    return out
P0, _ = pose_all({'elevation_depression': 0.0, 'protraction_retraction': 0.0, 'upward_rotation': 0.0})
hd = low(mask_of(P0, 0, 0, 0, 0, ['head'], traps=False)); print('HEAD front: column -> bottom Z', {x: v[0] for x, v in hd.items() if x >= 0})
def trap_top(e, ur):
    P, _ = pose_all({'elevation_depression': e, 'protraction_retraction': 0.0, 'upward_rotation': ur}); verts, polys = [], []
    for s in TR:
        v, f, prm = TR[s]; Mt = trap_fk.trap_bone(P['chest'], s, e, 0, ur, sk['J']['scapula_' + s]); Q, _ = trap_fk.deform(v, np.zeros_like(v), prm, P['chest'], Mt, e)
        polys += [tuple(i + len(verts) for i in q) for q in f]; verts += [tuple(x) for x in Q]
    bvh = BVHTree.FromPolygons(verts, polys); out = {}
    for x in gx:
        zs = [z for z in np.arange(-20, -60, -0.25) if bvh.ray_cast(Vector((x, -300, z)), Vector((0, 1, 0)))[0] is not None]
        if zs and x > 0: out[int(x - 0.5)] = round(max(zs) + 0.125, 1)
    return out
for (e, ur) in ((0, 0), (6, 0), (6, 60)): print('TRAP top front e %g ur %g:' % (e, ur), trap_top(float(e), float(ur)))
cp = low(mask_of(P0, 0, 0, 0, 0, ['shoulder_cap_R'], traps=False)); print('CAP R front: column -> (bottom, top)', cp)
tot = {}
for ang in ANG:
    r_all = holes(mask_of(P0, 0, 0, 0, ang, USE))
    for (e, ur) in ((6.0, 0.0), (0.0, 60.0), (6.0, 60.0)):
        P, _ = pose_all({'elevation_depression': e, 'protraction_retraction': 0.0, 'upward_rotation': ur})
        h = holes(mask_of(P, e, 0, ur, ang, USE))
        if not h.sum() or (r_all.sum() and e == 6.0 and ur == 0.0 and h.sum() <= r_all.sum()): continue
        var = {k: holes(mask_of(P, e, 0, ur, ang, parts, traps=tr)) for k, (parts, tr) in SETS.items()}
        for (n, xa, xb, za, zb) in comps(h):
            sub = np.zeros_like(h); sub[(Z1 - 1 - zb):(Z1 - za), (xa - X0):(xb - X0 + 1)] = True; sub &= h
            need = [k[2:] for k in SETS if not (var[k] & sub).any()]      # leaving this group out opens the hole: the group is part of its wall
            cls = 'ARM' if 'arm' in need else ('HEAD' if 'head' in need else 'BODY')
            if n > 40: cls = 'RESTGAP'
            tot[cls] = tot.get(cls, 0) + n
            print('HOLE ang %d e %g ur %g: %d px X %d..%d Z %d..%d walls %s -> %s' % (ang, e, ur, n, xa, xb, za, zb, need, cls))
print('TOTAL by class', tot)
