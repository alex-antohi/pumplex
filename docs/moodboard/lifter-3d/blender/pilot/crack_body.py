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
HERE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'traps'); BLD = os.path.dirname(HERE); sys.path.insert(0, os.path.join(BLD, 'engine')); sys.path.insert(0, HERE)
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
# 3. see-through (round 3, C1): every NEW enclosed hole (no pixel overlap with a rest-pose hole of the same angle) is tested again with the head and the arms left out (the caps stay):
#    still enclosed = a CRACK (must be 0); opens without the arms = air pocket ARM; opens without the head (or needs both) = air pocket HEAD. Pockets are printed, they do not fail.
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
def comps(hl):
    H, W = hl.shape; seen = np.zeros_like(hl); out = []
    for y in range(H):
        for x in range(W):
            if hl[y, x] and not seen[y, x]:
                st = [(y, x)]; seen[y, x] = True; c = []
                while st:
                    p, q = st.pop(); c.append((p, q))
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        Y, X = p + dy, q + dx
                        if 0 <= Y < H and 0 <= X < W and hl[Y, X] and not seen[Y, X]: seen[Y, X] = True; st.append((Y, X))
                out.append(c)
    return out
gx = np.arange(X0, X1) + 0.5; gz = np.arange(Z0, Z1) + 0.5
ARMS = [p + '_' + s for p in ('upper_arm', 'forearm', 'hand') for s in 'LR']
def mask_of(P, e, pr, ur, ang, parts):
    verts, polys = [], []
    for k in parts:
        v, f = REST[k]; Q = np.c_[v, np.ones(len(v))] @ P[k].T; polys += [tuple(i + len(verts) for i in q) for q in f]; verts += [tuple(x) for x in Q[:, :3]]
    for s in TR:
        v, f, prm = TR[s]; Mt = trap_fk.trap_bone(P['chest'], s, e, pr, ur, sk['J']['scapula_' + s]); Q, _ = trap_fk.deform(v, np.zeros_like(v), prm, P['chest'], Mt, e)
        polys += [tuple(i + len(verts) for i in q) for q in f]; verts += [tuple(x) for x in Q]
    for s in BLD_:
        v, f, bw, bg = BLD_[s]; Mb, cc = trap_fk.blade_bone(P["chest"], s, e, pr, ur, BCEN); Q = trap_fk.blade_deform(v, bw, bg, P["chest"], Mb, cc)
        polys += [tuple(i + len(verts) for i in q) for q in f]; verts += [tuple(x) for x in Q]
    bvh = BVHTree.FromPolygons(verts, polys); c, s_ = math.cos(math.radians(ang)), math.sin(math.radians(ang)); mask = np.zeros((len(gz), len(gx)), bool)
    for iz, z in enumerate(gz):
        for ix, x in enumerate(gx):
            ox = x * c + (-300) * s_; oy = -x * s_ + (-300) * c      # the turntable turns the figure about Z by ang = the ray turned by -ang
            if bvh.ray_cast(Vector((ox, oy, z)), Vector((s_, c, 0)))[0] is not None: mask[iz, ix] = True
    return mask[::-1]
J4 = json.load(open(os.path.join(os.path.dirname(os.path.join(BLD, BLEND)), BLEND.replace('.blend', '_joints.json')))) if os.path.exists(os.path.join(os.path.dirname(os.path.join(BLD, BLEND)), BLEND.replace('.blend', '_joints.json'))) else {}
BCEN = J4.get('blades', {}).get('centre'); print('blade centre', BCEN)      # None = trap_fk's default (M04)
NOHA = [k for k in USE if k not in ARMS + ['head']]; NOARM = [k for k in USE if k not in ARMS]; NOHEAD = [k for k in USE if k != 'head']
P0, _ = pose_all({'elevation_depression': 0.0, 'protraction_retraction': 0.0, 'upward_rotation': 0.0})
REST_M = {ang: mask_of(P0, 0.0, 0.0, 0.0, ang, USE) for ang in ANG}; REST_H = {ang: holes(REST_M[ang]) for ang in ANG}
# C2: at rest, front and back: no background pixel in the columns |X| < xn between the head top and Z -45 (neck, trap top and the jaw leave no gap)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import shape_rule as SRm
at = []
neck_box = {}
xn = int(math.ceil(SRm.shape(BODY, 0.45)["neck"]["NECKW"] / 2.0)); neck_gap = {}; Zrow = gz[::-1]
for ang in (0, 180):
    if ang in REST_M:
        m = REST_M[ang]; g = 0
        for ix, x in enumerate(gx):
            if abs(x) < xn:
                col = m[:, ix]; hit = np.nonzero(col)[0]
                if len(hit): seg = col[hit.min():]; zz = Zrow[hit.min():]; miss = np.nonzero(~seg & (zz >= -45.0))[0]; g += len(miss); at.extend((ang, float(x), float(zz[m])) for m in miss)
        neck_gap[ang] = g
        box = REST_H[ang][:, [i for i, x in enumerate(gx) if abs(x) <= xn + 2]]; zr = [i for i, z in enumerate(gz[::-1]) if -35.0 <= z < -26.0]; neck_box[ang] = int(box[zr].sum())      # round 3c J: enclosed background px in |X| <= xn + 2, rows 26..34, at rest
cracks = 0; pocket = {'arm': 0, 'head': 0}; total = 0; t0 = time.time(); rng_s = [r for r in rng if r != (0.0, 0.0, 0.0)]; listing = []
for (e, pr, ur) in rng_s:
    sv = {'elevation_depression': e, 'protraction_retraction': pr, 'upward_rotation': ur}; P, pose = pose_all(sv)
    for ang in ANG:
        hl = holes(mask_of(P, e, pr, ur, ang, USE)); new = [c for c in comps(hl) if not any(REST_H[ang][p, q] for p, q in c)]
        if not new: continue
        var = None
        for c in new:
            if var is None: var = {'noha': holes(mask_of(P, e, pr, ur, ang, NOHA)), 'noarm': holes(mask_of(P, e, pr, ur, ang, NOARM))}
            n = len(c); ys_ = [p for p, q in c]; xs_ = [q for p, q in c]
            if any(var['noha'][p, q] for p, q in c): kind = 'CRACK'; cracks += n
            elif not any(var['noarm'][p, q] for p, q in c): kind = 'air pocket HEAD'; pocket['head'] += n
            else: kind = 'air pocket ARM'; pocket['arm'] += n
            total += n; listing.append((kind, e, pr, ur, ang, n, int(np.mean(xs_) + X0), int(Z1 - np.mean(ys_))))
print('CHECK see-through: cracks %d px, air pockets arm %d px head %d px, %d new px in total, of %d views (%.0f s)' % (cracks, pocket['arm'], pocket['head'], total, len(rng_s) * len(ANG), time.time() - t0))
for b in listing[:60]: print("  %s e %g prot %g ur %g angle %d: %d px at X %d Z %d" % b)
print('CHECK neck box enclosed px (rest, front/back, |X|<=xn+2, rows 26..34):', neck_box); print('CHECK neck base gap px (rest, front/back):', neck_gap, 'at (angle, X, Z):', at[:12])
json.dump({'cracks': cracks, 'air_pockets_arm': pocket['arm'], 'air_pockets_head': pocket['head'], 'neck_gap_px': neck_gap, 'neck_box_enclosed_px': neck_box, 'xn': xn, 'seam_max': worst}, open(os.path.join(os.path.dirname(os.path.join(BLD, BLEND)), 'crack_report.json'), 'w'), indent=1)
