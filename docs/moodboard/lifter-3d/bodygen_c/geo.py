"""mesh helpers for the fit: the hm08 body group as triangles, plane cuts, landmark warp, arm weights. mm, z up."""
import numpy as np
from scipy.sparse import coo_matrix, diags
from scipy.sparse.csgraph import connected_components
from scipy.sparse.linalg import spsolve

import mh
import model   # ../bodygen, read only (on sys.path in fit.py)


def topology():
    """(quads as global vertex ids (body = the first NB vertices), triangles, unique edges, NB)"""
    faces = mh.base()[1]
    q = np.array(faces)
    t = np.vstack((q[:, [0, 1, 2]], q[:, [0, 2, 3]]))
    e = np.unique(np.sort(np.stack((q, np.roll(q, -1, 1)), 2).reshape(-1, 2), 1), axis=0)
    return q, t, e, int(q.max()) + 1


Q, T, E, NB = topology()
TRI = None


def reset():
    """the unsplit body (split() changes the topology)"""
    global Q, T, E, NB
    Q, T, E, NB = topology()


def cut(v, z, keep=None, axis=2):
    """points where mesh edges cross the plane coordinate[axis] = z; keep: vertex mask, both edge ends must pass"""
    e = E if keep is None else E[keep[E[:, 0]] & keep[E[:, 1]]]
    a, b = v[e[:, 0]], v[e[:, 1]]
    hit = (a[:, axis] > z) != (b[:, axis] > z)
    a, b = a[hit], b[hit]
    return a + (b - a) * ((z - a[:, axis]) / (b[:, axis] - a[:, axis]))[:, None]


def crotch_z(v, jt):
    """height where the legs part: the lowest vertex near the midline between the knee and the pelvis"""
    b = v[:NB]
    m = (np.abs(b[:, 0]) < 6) & (b[:, 2] > jt['l-knee'][2] + 100) & (b[:, 2] < jt['pelvis'][2] + 50)
    return float(b[m, 2].min())


JOINTS = ('ground', 'l-ankle', 'l-knee', 'l-upper-leg', 'pelvis', 'neck', 'head', 'l-shoulder', 'l-elbow', 'l-hand', 'l-hand-2', 'l-finger-3-4')


def joints(v):
    return {n: mh.joint(v, n) for n in JOINTS}


def warp(v, body, keys_add=()):
    """uniform scale to the height, then a monotone z map that puts the mesh landmarks on the body.json heights.
    returns the warped vertices and joints"""
    jt = joints(v)
    floor = v[:NB, 2].min(); top = v[:NB, 2].max()
    H = body['landmarks']['top']
    s = H / (top - floor)
    v = (v - (0, 0, floor)) * s
    jt = joints(v)
    L = body['landmarks']
    keys = [(0.0, 0.0), (jt['l-ankle'][2], L['ankle']), (jt['l-knee'][2], L['knee']), (crotch_z(v, jt), L['crotch']),
            (jt['l-shoulder'][2], next(j for j in body['joints'] if j['name'] == 'shoulder_L')['z']), (jt['neck'][2], L['neck_base'] + dict(keys_add).get('neck', 0.0)), (H, H)]
    x, y = zip(*keys)
    v = v.copy()
    v[:, 2] = model.pchip(x, y, np.clip(v[:, 2], 0, H)) + np.minimum(v[:, 2], 0) + np.maximum(v[:, 2] - H, 0)
    return v, joints(v), s


def seg_dist(p, a, b):
    d = b - a
    t = np.clip(((p - a) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * d, axis=1)


def parts(faces, keep):
    """the largest connected piece of faces[keep] (pieces share vertices)"""
    f = faces[keep]
    e = np.stack((f, np.roll(f, -1, 1)), 2).reshape(-1, 2)
    n = int(faces.max()) + 1
    lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(n, n)), directed=False)[1]
    big = np.bincount(lab[f[:, 0]]).argmax()
    return f[lab[f[:, 0]] == big]


def caps(f, first):
    """close every hole of the quad set f with a fan about a new vertex (ids from first): (triangles, [loop vertex ids])"""
    e = np.stack((f, np.roll(f, -1, 1)), 2).reshape(-1, 2)
    have = set(map(tuple, e.tolist()))
    nxt = {a: b for a, b in e.tolist() if (b, a) not in have}
    tris, loops = [], []
    while nxt:
        a, b = nxt.popitem()
        loop = [a, b]
        while b in nxt and b != a:
            b = nxt.pop(b)
            loop.append(b)
        if loop[-1] == loop[0]:
            loop.pop()
        c = first + len(loops)
        tris += [[loop[(i + 1) % len(loop)], loop[i], c] for i in range(len(loop))]
        loops.append(np.array(loop))
    return tris, loops


def tuck(p, jt, side):
    """the top of a cut-off arm narrows towards its axis, so that its rim stays inside the lofted upper arm"""
    flip = np.array((side, 1, 1))
    sh, el = jt['l-shoulder'] * flip, jt['l-elbow'] * flip
    upper = np.linalg.norm(el - sh)
    axis = (el - sh) / upper
    s = (p - sh) @ axis
    t = np.clip((s - 0.42 * upper) / (0.33 * upper), 0, 1)
    k = 0.4 + 0.6 * t * t * (3 - 2 * t)
    on = sh + np.outer(s, axis)
    return on + (p - on) * k[:, None]


def split(v, jt):
    """the arms cut off the body: the torso flush at the shoulder, each arm from mid upper arm down as a closed piece that turns rigidly
    (the shoulder and upper arm between them are lofted from the model, fit.upper_arm).
    Sets this module's topology (Q, TRI, E, NB) to the new mesh. Returns (vertices, arm weight left, right) - 0 or 1."""
    global Q, E, NB, TRI
    faces = np.array(mh.base()[1])
    b = v[:NB]
    drop = np.zeros(len(faces), bool)
    arm_faces = []
    for side in (1, -1):
        flip = np.array((side, 1, 1))
        sh, el, ha, tip = (jt[n] * flip for n in ('l-shoulder', 'l-elbow', 'l-hand', 'l-finger-3-4'))
        tip = ha + (tip - ha) * 1.6
        upper = np.linalg.norm(el - sh)
        axis = (el - sh) / upper
        c = b[faces].mean(1)
        s = (c - sh) @ axis
        dist = np.minimum(np.minimum(seg_dist(c, sh, el), seg_dist(c, el, ha)), seg_dist(c, ha, tip))
        own = (c[:, 0] * side > 0.55 * sh[0] * side) & (dist < 0.6 * upper)
        arm_faces.append(parts(faces, own & (s > 0.42 * upper)))
        drop |= own & (s > 0.04 * upper)
    torso = parts(faces, ~drop)
    out = [v[:NB]]
    n = NB
    quads = [torso]
    ids = [np.zeros(NB)]
    for k, f in enumerate(arm_faces):
        used = np.unique(f)
        new = np.full(NB, -1)
        new[used] = n + np.arange(len(used))
        out.append(tuck(v[used], jt, 1 - 2 * k))
        quads.append(new[f])
        ids.append(np.full(len(used), k + 1.0))
        n += len(used)
    allv = np.vstack(out)
    who = np.concatenate(ids)
    for f in quads:   # straighten the cut rims
        for loop in caps(f, 0)[1]:
            for _ in range(6):
                allv[loop] = 0.5 * allv[loop] + 0.25 * (allv[np.roll(loop, 1)] + allv[np.roll(loop, -1)])
    tris = []
    extra, extra_who = [], []
    for k, f in enumerate(quads):
        t, loops = caps(f, n + len(extra))
        tris += t
        extra += [allv[l].mean(0) for l in loops]
        extra_who += [float(k)] * len(loops)
    allv = np.vstack((allv, extra))
    who = np.concatenate((who, extra_who))
    Q = np.vstack(quads)
    TRI = np.array(tris)
    qe = np.stack((Q, np.roll(Q, -1, 1)), 2).reshape(-1, 2)
    te = np.stack((TRI, np.roll(TRI, -1, 1)), 2).reshape(-1, 2)
    E = np.unique(np.sort(np.vstack((qe, te)), 1), axis=0)
    NB = len(allv)
    return allv, (who == 1).astype(float), (who == 2).astype(float)


def arm_weights(v, jt, side):
    """0 = trunk, 1 = arm, smooth in between (harmonic over the mesh between two seeds). side +1 = left (+x)"""
    b = v[:NB]
    flip = np.array((side, 1, 1))
    sh, el, ha, tip = (jt[n] * flip for n in ('l-shoulder', 'l-elbow', 'l-hand', 'l-finger-3-4'))
    tip = ha + (tip - ha) * 1.4
    axis = (el - sh) / np.linalg.norm(el - sh)
    upper = np.linalg.norm(el - sh)
    s = (b - sh) @ axis
    dist = np.minimum(np.minimum(seg_dist(b, sh, el), seg_dist(b, el, ha)), seg_dist(b, ha, tip))
    own = b[:, 0] * side > 0
    one = own & (s > 0.55 * upper) & (dist < 0.5 * upper)
    zero = ~own | (s < -0.03 * upper) | (dist > 0.62 * upper) | (b[:, 0] * side < 0.65 * sh[0] * side) | ((s < 0.45 * upper) & (dist > 0.36 * upper))
    one &= ~zero
    A = coo_matrix((np.ones(len(E)), (E[:, 0], E[:, 1])), shape=(NB, NB))
    A = (A + A.T).tocsr()
    Lap = (diags(np.asarray(A.sum(1)).ravel()) - A).tocsr()
    w = one.astype(float)
    free = np.where(~one & ~zero)[0]
    fixed = np.where(one | zero)[0]
    if len(free):
        w[free] = spsolve(Lap[free][:, free].tocsc(), -Lap[free][:, fixed] @ w[fixed])
    return np.clip(w, 0, 1)
