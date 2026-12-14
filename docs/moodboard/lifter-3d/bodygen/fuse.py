# bodygen/fuse.py: round 2, spec 4.6 step 1b. tubes.npz -> ONE closed surface with soft joins (numpy, scipy, scikit-image; no Blender).
# run: uv run --with numpy --with scipy --with scikit-image python fuse.py <code> [<code> ...]   or   --all
# Per tube: every quad sampled 3 x 3 (point + face normal), nearest sample by cKDTree; signed distance on a 4 mm grid, each tube only inside its bbox + 80 mm,
# d = (p - q) . n within near_mm of the surface, else sign x |p - q|. Fields are joined with the polynomial smooth-min:
#   arm to trunk  k = 0.30 x biceps b, full from the axilla down to 30 % of the axilla-to-elbow drop, linear to 0 at 60 %
#   leg to trunk  k = 0.25 x thigh_high b x clip(|x| / thigh_high cx, 0, 1)  (0 on the midline, so the thigh gap survives); the two legs only meet as a plain min
#   foot to leg   k = 0.30 x ankle b
# Only x >= 0 is computed; the grid is mirrored (x = 0 is a grid plane), marching cubes on the whole body. Writes out/<code>/fused.npz (v mm, f triangles, normals outward).
import glob, json, os, sys, time
import numpy as np
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import model as Mo

F = Mo.P['fuse']
OUT = os.path.join(Mo.A.HERE, 'out')

def samples(v, q):
    """3 x 3 points on every quad and the unit normal of the quad (zero-area quads dropped)"""
    p = v[q]; p0, p1, p2, p3 = p[:, 0], p[:, 1], p[:, 2], p[:, 3]
    n = np.cross(p2 - p0, p3 - p1); L = np.linalg.norm(n, axis=1); ok = L > 1e-9
    n = n[ok] / L[ok, None]
    u = (np.arange(F['samples']) + 0.5) / F['samples']
    pts = [((1 - a) * (1 - b) * p0 + a * (1 - b) * p1 + a * b * p2 + (1 - a) * b * p3)[ok] for a in u for b in u]
    return np.concatenate(pts), np.tile(n, (len(pts), 1))

def tube_field(v, q, X, Y, Z):
    """signed distance of one tube on the grid (the outside value beyond its bbox + margin)"""
    out = np.full((len(X), len(Y), len(Z)), F['outside'], np.float32)
    lo, hi = v.min(axis=0) - F['bbox_margin_mm'], v.max(axis=0) + F['bbox_margin_mm']
    ix, iy, iz = (np.where((C >= l) & (C <= h))[0] for C, l, h in zip((X, Y, Z), lo, hi))
    if not (len(ix) and len(iy) and len(iz)): return out
    P, N = samples(v, q); tree = cKDTree(P)
    gy, gz = np.meshgrid(Y[iy], Z[iz], indexing='ij'); yz = np.column_stack((gy.ravel(), gz.ravel()))
    step = max(1, 300000 // len(yz))
    for a in range(0, len(ix), step):
        xs = X[ix[a:a + step]]
        pts = np.column_stack((np.repeat(xs, len(yz)), np.tile(yz, (len(xs), 1))))
        dist, k = tree.query(pts, workers=-1)
        plane = ((pts - P[k]) * N[k]).sum(axis=1)
        val = np.where(dist <= F['near_mm'], plane, np.where(plane >= 0, dist, -dist))
        out[ix[a]:ix[a] + len(xs), iy[0]:iy[-1] + 1, iz[0]:iz[-1] + 1] = val.reshape(len(xs), len(iy), len(iz))
    return out

def smin(a, b, k):
    """polynomial smooth minimum; k = 0 (or less) is the plain minimum"""
    k = np.maximum(k, 1e-6)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25

def fuse(body, t):
    g = F['grid_mm']; S = {s['name']: s for s in body['sections']}; J = {j['name']: j for j in body['joints']}
    every = np.vstack([t[c + '_v'] for c in ('trunk', 'leg_L', 'leg_R', 'arm_L', 'arm_R', 'foot_L', 'foot_R')])
    pad = 4 * g
    X = np.arange(0.0, every[:, 0].max() + pad, g)
    Y = np.arange(np.floor((every[:, 1].min() - pad) / g) * g, every[:, 1].max() + pad, g)
    Z = np.arange(np.floor((every[:, 2].min() - pad) / g) * g, every[:, 2].max() + pad, g)
    f = {c: tube_field(t[c + '_v'], t[c + '_q'], X, Y, Z) for c in ('trunk', 'leg_L', 'leg_R', 'arm_L', 'arm_R', 'foot_L', 'foot_R')}
    ax, az = X[:, None, None], Z[None, None, :]
    k_leg = F['k_leg_of_thigh_high_b'] * S['thigh_high']['b'] * np.clip(ax / S['thigh_high']['cx'], 0, 1)
    z_ax, z_el = body['landmarks']['axilla'], J['elbow_L']['z']
    full, zero = z_ax - F['arm_full_to'] * (z_ax - z_el), z_ax - F['arm_zero_at'] * (z_ax - z_el)
    k_arm = F['k_arm_of_biceps_b'] * S['biceps']['b'] * np.clip((az - zero) / (full - zero), 0, 1)
    legs = smin(np.minimum(f['leg_L'], f['leg_R']), np.minimum(f['foot_L'], f['foot_R']), F['k_foot_of_ankle_b'] * S['ankle']['b'])
    field = smin(f['trunk'], legs, k_leg)
    field = smin(field, np.minimum(f['arm_L'], f['arm_R']), k_arm)
    full_field = np.concatenate((field[:0:-1], field), axis=0)          # x = -N .. N
    full_field = np.pad(full_field, 1, constant_values=F['outside'])    # closed at the borders
    v, tri, _, _ = marching_cubes(full_field, 0.0, spacing=(g, g, g))
    v = v + (-(len(X) - 1) * g - g, Y[0] - g, Z[0] - g)
    p = v[tri]
    if np.einsum('ij,ij->i', p[:, 0], np.cross(p[:, 1], p[:, 2])).sum() < 0: tri = tri[:, ::-1]
    return v.astype(np.float32), tri.astype(np.int32)

OUT_B = os.path.join(Mo.A.HERE, 'out_b')

def fuse_muscle(body, t, T, folder):
    """option B: tubes + muscle primitives (muscles.py) + a girth solve E(p) so that C6 holds; returns (v, tri, report text)"""
    import muscles as Mu
    PM = Mu.PM
    g = F['grid_mm']; S = {s['name']: s for s in body['sections']}; J = {j['name']: j for j in body['joints']}
    names = ('trunk', 'leg_L', 'leg_R', 'arm_L', 'arm_R', 'foot_L', 'foot_R')
    every = np.vstack([t[c + '_v'] for c in names]); pad = 4 * g
    X = np.arange(0.0, every[:, 0].max() + pad, g)
    Y = np.arange(np.floor((every[:, 1].min() - pad) / g) * g, every[:, 1].max() + pad, g)
    Z = np.arange(np.floor((every[:, 2].min() - pad) / g) * g, every[:, 2].max() + pad, g)
    cache = os.path.join(folder, '_tubefields.npz')   # dev cache of the slow tube fields (delete to rebuild)
    if os.path.exists(cache):
        with np.load(cache) as d: f = {c: d[c] for c in names}
    else:
        f = {c: tube_field(t[c + '_v'], t[c + '_q'], X, Y, Z) for c in names}
        np.savez(cache, **f)
    lines = []; log = lambda s: (lines.append(s), print(s, flush=True))
    rig = Mu.Rig(body, X, Y, Z, f, log)
    core = {c: f[c] + rig.shrink_field(c) + rig.flatten_field(c) for c in names[:5]}
    core.update(foot_L=f['foot_L'], foot_R=f['foot_R'])
    ax, az = X[:, None, None], Z[None, None, :]
    k_leg = F['k_leg_of_thigh_high_b'] * S['thigh_high']['b'] * np.clip(ax / S['thigh_high']['cx'], 0, 1)
    z_ax, z_el = body['landmarks']['axilla'], J['elbow_L']['z']
    full_to, zero_at = z_ax - F['arm_full_to'] * (z_ax - z_el), z_ax - F['arm_zero_at'] * (z_ax - z_el)
    k_arm = F['k_arm_of_biceps_b'] * S['biceps']['b'] * np.clip((az - zero_at) / (full_to - zero_at), 0, 1)
    legs = smin(np.minimum(core['leg_L'], core['leg_R']), np.minimum(core['foot_L'], core['foot_R']), F['k_foot_of_ankle_b'] * S['ankle']['b'])
    tl = smin(core['trunk'], legs, k_leg)
    tl = rig.smin_prims(tl, 'tl', smin)
    arms = np.minimum(core['arm_L'], core['arm_R'])
    del core, f
    # ---- girth solve: E = e_side nx^2 + (e_front | e_back) ny^2 about the section centre, pchip in z, trunk and leg blended by a smoothstep from crotch to hips
    z_cr, z_hi, z_neck, z_jaw = S['crotch']['z'], S['hips']['z'], S['neck']['z'], S['jaw']['z']
    sm = Mu.smoothstep
    w_t = sm((Z - z_cr) / (z_hi - z_cr)) * (1 - sm((Z - z_neck) / (z_jaw - z_neck)))
    w_l = (1 - sm((Z - z_cr) / (z_hi - z_cr))) * sm(Z / S['ankle']['z'])
    tr_names = ['hips', 'waist', 'rib10', 'chest', 'axilla', 'shoulder', 'neck_base', 'neck']
    lg_names = ['ankle', 'calf', 'knee', 'thigh_low', 'thigh_mid', 'thigh_high']
    e = {n: np.zeros(3) for n in tr_names + lg_names}   # side, front, back
    Lz = sorted((s for s in body['sections'] if s['chain'] == 'leg'), key=lambda s: s['z'])
    cx_leg = Mo.pchip([s['z'] for s in Lz], [s['cx'] for s in Lz], np.clip(Z, Lz[0]['z'], Lz[-1]['z']))
    r2 = X[:, None] ** 2 + Y[None, :] ** 2; nx2_t = (X[:, None] ** 2 / np.maximum(r2, 1e-6))[:, :, None]
    dx2 = (X[:, None, None] - cx_leg[None, None, :]) ** 2; nx2_l = dx2 / (dx2 + Y[None, :, None] ** 2 + 1e-6)
    front = (Y < 0)[None, :, None]
    def curve(names_, k):
        zs = [S[n]['z'] for n in names_]; v = [e[n][k] for n in names_]
        if names_ is tr_names: zs, v = [z_cr] + zs, [0.0] + v
        return Mo.pchip(zs, v, np.clip(Z, zs[0], zs[-1]))
    def E_field():
        out = np.zeros(tl.shape, np.float32)
        for names_, nx2, w in ((tr_names, nx2_t, w_t), (lg_names, nx2_l, w_l)):
            es, ef, eb = (curve(names_, k) * w for k in range(3))
            out += (nx2 * es[None, None, :] + (1 - nx2) * np.where(front, ef[None, None, :], eb[None, None, :])).astype(np.float32)
        return out
    def assemble(E):
        fld = smin(tl + E, arms, k_arm)
        return rig.smin_prims(fld, 'arm', smin)
    def whole(fld): return np.concatenate((fld[:0:-1], fld), axis=0)
    xf0 = -(len(X) - 1) * g
    import check_mesh as CM
    from skimage.measure import find_contours
    K = CM.K; Tc = {c: (t[c + '_v'], t[c + '_q']) for c in names}
    sections = [S[n] for n in tr_names + lg_names]
    hidden = {s['name']: CM.covered(s, Tc) for s in sections}
    def measure(full):
        res = {}
        for s in sections:
            fz = (s['z'] - Z[0]) / g; i0 = int(np.floor(fz)); a = fz - i0
            sl = (1 - a) * full[:, :, i0] + a * full[:, :, i0 + 1]
            p = np.vstack([c for c in find_contours(sl, 0.0)]) if len(find_contours(sl, 0.0)) else np.zeros((0, 2))
            p = np.column_stack((xf0 + p[:, 0] * g, Y[0] + p[:, 1] * g))
            half = s['b'] / 2 + K['window_mm']
            lo, hi = (-half, half) if s['chain'] == 'trunk' else (max(0.0, s['cx'] - half), s['cx'] + half)
            p = p[(p[:, 0] >= lo) & (p[:, 0] <= hi)]
            res[s['name']] = {'out': p[:, 0].max() - s['cx'], 'in': s['cx'] - p[:, 0].min(), 'front': -p[:, 1].min(), 'back': p[:, 1].max()} if len(p) else None
        return res
    def residuals(res):
        """(section, side, reach - target) of every side that C6 measures (not hidden)"""
        out = []
        for s in sections:
            r, h = res[s['name']], hidden[s['name']]
            if r is None: continue
            other_leg = s['chain'] == 'leg' and h.get('in') == {'leg_R'}
            if 'out' not in h and ('in' not in h or other_leg):
                out.append((s['name'], 'side', float(np.mean([r['out']] + ([] if other_leg else [r['in']])) - s['b'] / 2)))
            for k in ('front', 'back'):
                if k not in h: out.append((s['name'], k, r[k] - s[k]))
        return out
    idx = {'side': 0, 'front': 1, 'back': 2}
    E = np.zeros(tl.shape, np.float32)
    for it in range(PM['solve_iters'] + 1):
        fld = assemble(E); full = whole(fld)
        rs = residuals(measure(full))
        log('solve pass %d: max |residual| %.1f mm, mean |residual| %.1f mm over %d reaches' % (it, max(abs(r[2]) for r in rs), np.mean([abs(r[2]) for r in rs]), len(rs)))
        if it == PM['solve_iters']: break
        for name, side, err in rs:
            s = S[name]; w = max(float((w_t if s['chain'] == 'trunk' else w_l)[int(round((s['z'] - Z[0]) / g))]), PM['solve_min_weight'])
            e[name][idx[side]] += PM['solve_gain'] * err / w
        E = E_field()
    big = [(n, sd, r) for n, sd, r in rs if abs(r) > 2.0]
    log('final residuals over 2 mm: ' + (', '.join('%s %s %+.1f' % x for x in big) or 'none'))
    log('E (side, front, back) mm: ' + '; '.join('%s %s' % (n, np.round(v, 1).tolist()) for n, v in e.items() if np.abs(v).max() > 0.05))
    full = np.pad(full, 1, constant_values=F['outside'])
    v, tri, _, _ = marching_cubes(full, 0.0, spacing=(g, g, g))
    v = v + (xf0 - g, Y[0] - g, Z[0] - g)
    p = v[tri]
    if np.einsum('ij,ij->i', p[:, 0], np.cross(p[:, 1], p[:, 2])).sum() < 0: tri = tri[:, ::-1]
    return v.astype(np.float32), tri.astype(np.int32), lines

def main():
    args = sys.argv[1:]
    muscles = '--muscles' in args or Mo.P['muscle']['enabled']
    args = [a for a in args if a != '--muscles']
    codes = sorted(os.path.basename(os.path.dirname(x)) for x in glob.glob(os.path.join(OUT, '*', 'tubes.npz'))) if args == ['--all'] else args
    if not codes: sys.exit('usage: fuse.py <code> [<code> ...] | --all')
    t0 = time.time()
    for code in codes:
        t1 = time.time()
        with open(os.path.join(OUT, code, 'body.json'), encoding='utf-8') as fh: body = json.load(fh)
        t = np.load(os.path.join(OUT, code, 'tubes.npz'))
        if muscles:
            folder = os.path.join(OUT_B, code); os.makedirs(folder, exist_ok=True)
            v, tri, lines = fuse_muscle(body, t, None, folder)
            np.savez_compressed(os.path.join(folder, 'fused.npz'), v=v, f=tri)
            with open(os.path.join(folder, 'body.json'), 'w', encoding='utf-8') as fh: json.dump(body, fh, indent=1)
            with open(os.path.join(folder, 'muscle.txt'), 'w', encoding='utf-8') as fh: fh.write('\n'.join(lines))
            print('%s: fused with muscles %d vertices, %d triangles, %.1f s' % (code, len(v), len(tri), time.time() - t1), flush=True)
            continue
        v, tri = fuse(body, t)
        np.savez_compressed(os.path.join(OUT, code, 'fused.npz'), v=v, f=tri)
        print('%s: fused %d vertices, %d triangles, %.1f s' % (code, len(v), len(tri), time.time() - t1), flush=True)
    print('FUSE total %.1f s for %d bodies' % (time.time() - t0, len(codes)))

if __name__ == '__main__': main()
