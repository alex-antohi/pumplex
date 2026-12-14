"""Eye test, step 1+2: option M mesh -> style warp (one rule for every body) -> rigid parts voxelised -> npz parts for render_eye.py.

    uv run --with numpy --with scipy python build_eye.py

Rule (all 4 bodies the same): factor(region, muscle m) = B + (A - B) * m / 4, width and depth apart, A = mean of M04/F04, B = mean of M00/F00
(style_test/factors_joints.csv). Heights joint-aligned (ankle, knee, hip, belt, chest, shoulder, neck of option M -> the same joints of method 1's
skeleton). Each section is scaled around its own centre, factors interpolated smoothly (pchip) between the region heights.
Head, forearms, fists, boots: method 1's own objects (kept in the pilot blend by render_eye.py)."""
import csv
import json
import os
import sys

import numpy as np
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
R = os.path.dirname(os.path.dirname(HERE))              # lifter-3d
sys.path.insert(0, os.path.join(R, 'blender', 'pilot', 'generator'))
import gen_body as GB                                    # noqa: E402  (imported only: voxel mesh helpers)

# (option M code, muscle, method 1 code, method 1 skeleton file)
BODIES = [('M40', 4, 'M04'), ('M00', 0, 'M00'), ('F00', 0, 'F00'), ('F44', 4, 'F44')]
SKIN, SHIRT, SHORTS = 0, 1, 2
rng = np.random.default_rng(7)


def heights(m):
    A, K, H, B, C, S, N, T = (m[k] for k in 'AKHBCSNT'); L = H - A
    return [('ankle', A, 'leg'), ('calf', A + .35 * (K - A), 'leg'), ('knee', K, 'leg'), ('thigh_low', K + .25 * (H - K), 'leg'), ('thigh_mid', K + .5 * (H - K), 'leg'),
            ('thigh_high', K + .8 * (H - K), 'leg'), ('crotch', H - .10 * L, 'trunk'), ('buttock', H - .03 * L, 'trunk'), ('hips', H + .25 * (B - H), 'trunk'),
            ('belly', H + .6 * (B - H), 'trunk'), ('waist', B, 'trunk'), ('low_chest', B + .5 * (C - B), 'trunk'), ('chest', C, 'trunk'), ('armpit', B + .8 * (S - B), 'trunk'),
            ('shoulder', S, 'trunk'), ('neck_base', S + .4 * (N - S), 'trunk'), ('neck', S + .8 * (N - S), 'trunk')]


def load_factors():
    f = {}
    for r in csv.DictReader(open(os.path.join(R, 'style_test', 'factors_joints.csv'))):
        f[(r['region'], r['measure'], r['body'])] = float(r['factor'])
    return f


def factor(F, region, measure, m):
    a = (F[(region, measure, 'M04')] + F[(region, measure, 'F04')]) / 2
    b = (F[(region, measure, 'M00')] + F[(region, measure, 'F00')]) / 2
    return b + (a - b) * m / 4


def sample_surface(v, t, mask, n):
    tri = t[mask]; a, b, c = v[tri[:, 0]], v[tri[:, 1]], v[tri[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2
    i = rng.choice(len(tri), n, p=area / area.sum())
    u, w = rng.random(n), rng.random(n); f = u + w > 1; u[f], w[f] = 1 - u[f], 1 - w[f]
    return a[i] + (b[i] - a[i]) * u[:, None] + (c[i] - a[i]) * w[:, None]


def smooth_curve(z, val, zq, sig=25.0):
    """gaussian-weighted local mean of val(z) at zq (mm)"""
    w = np.exp(-0.5 * ((zq[:, None] - z[None, :]) / sig) ** 2)
    return (w * val[None, :]).sum(1) / w.sum(1)


def centre_line(p, zq):
    """own centre line of a part: mid of the x range and of the y range per height bin, smoothed"""
    bins = np.arange(p[:, 2].min(), p[:, 2].max() + 8, 8.0); idx = np.digitize(p[:, 2], bins)
    zs, cx, cy = [], [], []
    for i in np.unique(idx):
        q = p[idx == i]
        if len(q) < 8: continue
        zs.append(q[:, 2].mean()); cx.append((q[:, 0].min() + q[:, 0].max()) / 2); cy.append((q[:, 1].min() + q[:, 1].max()) / 2)
    zs, cx, cy = map(np.array, (zs, cx, cy))
    return smooth_curve(zs, cx, zq), smooth_curve(zs, cy, zq)


def fill_rows(G, P, label, colour_fn, overwrite=True, nb=120):
    """P px points of one part -> cells. per row: star-shaped envelope (max radius per angle bin) around the row's own centre"""
    k0, k1 = int(np.floor(-P[:, 2].max())) - 1, int(np.ceil(-P[:, 2].min())) + 1
    for k in range(max(k0, 0), min(k1, GB.NZ - 1) + 1):
        zc = -(k + 0.5); q = P[np.abs(P[:, 2] - zc) <= 0.5]
        if len(q) < 6: continue
        cx, cy = (q[:, 0].min() + q[:, 0].max()) / 2, (q[:, 1].min() + q[:, 1].max()) / 2
        dx, dy = q[:, 0] - cx, q[:, 1] - cy; ang = np.arctan2(dy, dx); r = np.hypot(dx, dy)
        b = ((ang + np.pi) / (2 * np.pi) * nb).astype(int) % nb
        env = np.zeros(nb); np.maximum.at(env, b, r)
        have = env > 0
        if have.sum() < 3: continue
        bc = (np.arange(nb) + 0.5) / nb * 2 * np.pi - np.pi
        env = np.interp(bc, bc[have], env[have], period=2 * np.pi)
        xs = np.arange(GB.NX) + GB.X0 + 0.5; ys = np.arange(GB.NY) + GB.Y0 + 0.5
        ix = np.where((xs > cx - r.max() - 1) & (xs < cx + r.max() + 1))[0]; iy = np.where((ys > cy - r.max() - 1) & (ys < cy + r.max() + 1))[0]
        if not len(ix) or not len(iy): continue
        X, Y = np.meshgrid(xs[ix] - cx, ys[iy] - cy, indexing='ij'); rr = np.hypot(X, Y); aa = np.arctan2(Y, X)
        e = np.interp(aa, bc, env, period=2 * np.pi); ins = rr <= e
        sub = G.lab[ix[0]:ix[-1] + 1, iy[0]:iy[-1] + 1, k]; subc = G.col[ix[0]:ix[-1] + 1, iy[0]:iy[-1] + 1, k]
        sel = ins if overwrite else ins & (sub == 0)
        sub[sel] = label; subc[sel] = colour_fn(zc)


def build(opt, mus, m1):
    F = load_factors()
    f = os.path.join(R, 'bodygen_m', 'out', opt + '_h3_e000')
    with np.load(os.path.join(f, 'mesh.npz')) as d: v, t = d['v'].astype(float), d['t']
    with np.load(os.path.join(f, 'parts.npz')) as d: pv, arm = d['v'], d['arm']
    pv = pv[:len(arm)]
    v[:, 0] *= -1                                         # option M: L = +x; method 1: L = -x
    w = arm[cKDTree(pv * [-1, 1, 1]).query(v)[1]]
    J = {j['name']: np.array([-j['x'], j['y'], j['z']]) for j in json.load(open(os.path.join(f, 'body.json')))['joints']}
    sk = json.load(open(os.path.join(R, 'blender', 'engine', 'skeletons', m1 + '.json')))['joints']
    j1 = lambda n: np.array(sk[n], float)
    mm = dict(A=J['ankle_L'][2], K=J['knee_L'][2], H=J['hip_L'][2], B=J['j_belt'][2], C=J['j_chest'][2], S=J['shoulder_L'][2], N=J['neck'][2], T=v[:, 2].max())
    lm_opt = [mm[k] for k in 'AKHBCSN']; lm_px = [j1('ankle_L')[2], j1('knee_L')[2], j1('hip_L')[2], j1('j_belt')[2], j1('j_chest')[2], j1('shoulder_L')[2], j1('neck')[2]]
    zmap = lambda z: np.interp(z, lm_opt, lm_px)          # piecewise linear, joint aligned (above the neck it is dropped anyway)
    Lopt, Topt = mm['H'] - mm['A'], mm['S'] - mm['H']; s_leg, s_tr = (lm_px[2] - lm_px[0]) / Lopt, (lm_px[5] - lm_px[2]) / Topt
    # region tables
    regs = heights(mm)
    tab = {}
    for kind in ('leg', 'trunk'):
        rr = [(z, n) for n, z, k in regs if k == kind]
        zs = np.array([z for z, _ in rr])
        tab[kind] = (zs, np.array([factor(F, n, 'width', mus) for _, n in rr]), np.array([factor(F, n, 'depth', mus) for _, n in rr]))
    def fac(kind, z):
        zs, fw, fd = tab[kind]
        return GB.pchip(zs, fw, np.clip(z, zs[0], zs[-1])), GB.pchip(zs, fd, np.clip(z, zs[0], zs[-1]))
    keep = (w[t] < 0.5).all(1); cen = v[t].mean(1)
    z_cr = mm['H'] - 0.10 * Lopt
    G = GB.Grid(); info = dict(body=opt, m1=m1, mus=mus)
    zb, zh, zs_ = lm_px[3], lm_px[2], lm_px[5] - 2.0
    def col_trunk(z): return SKIN if z > zs_ + 1.5 else (SHIRT if z >= zb else (SHORTS if z >= zh else SKIN))
    # ---- legs, one rigid part per leg (thigh / shin cut at the knee)
    legpts = {}
    for nm, sg in (('L', -1), ('R', 1)):
        msk = keep & (cen[:, 2] >= mm['A']) & (cen[:, 2] < z_cr) & (np.sign(cen[:, 0]) == sg)
        p = sample_surface(v, t, msk, 220000)
        zq = np.linspace(p[:, 2].min(), p[:, 2].max(), 60); cx, cy = centre_line(p, zq)
        cx_o, cy_o = np.interp(p[:, 2], zq, cx), np.interp(p[:, 2], zq, cy)
        cy_a = float(np.interp(mm['A'], zq, cy)); fw, fd = fac('leg', p[:, 2])
        xl = np.interp(p[:, 2], [mm['A'], mm['K'], mm['H']], [j1('ankle_' + nm)[0], j1('knee_' + nm)[0], j1('hip_' + nm)[0]])
        q = np.stack([xl + fw * s_leg * (p[:, 0] - cx_o), (cy_o - cy_a) * s_leg + fd * s_leg * (p[:, 1] - cy_o), zmap(p[:, 2])], 1)
        legpts[nm] = q
        for lab, sel in ((10 + (nm == 'R'), q[:, 2] >= lm_px[1]), (12 + (nm == 'R'), q[:, 2] < lm_px[1])):
            fill_rows(G, q[sel], lab, lambda z: SHORTS if (z >= zh and z < zb) else SKIN)
    # ---- trunk, one rigid part
    msk = keep & (cen[:, 2] >= z_cr) & (cen[:, 2] <= mm['N'])
    p = sample_surface(v, t, msk, 330000)
    zq = np.linspace(p[:, 2].min(), p[:, 2].max(), 60); cx, cy = centre_line(p, zq)
    cy_o = np.interp(p[:, 2], zq, cy); cy_h = float(np.interp(mm['H'], zq, cy)); fw, fd = fac('trunk', p[:, 2])
    q = np.stack([fw * s_tr * p[:, 0], (cy_o - cy_h) * s_tr + fd * s_tr * (p[:, 1] - cy_o), zmap(p[:, 2])], 1)
    q = q[p[:, 2] <= mm['N']]
    fill_rows(G, q, 1, col_trunk, overwrite=False)
    info['trunk_px'] = [float(q[:, 2].min()), float(q[:, 2].max())]
    # ---- upper arms: rigid, rotated to hang straight, uniform scale (no arm factors exist)
    for nm, lab, sg in (('L', 4, -1), ('R', 5, 1)):
        S, E = J['shoulder_' + nm], J['elbow_' + nm]; u = (E - S) / np.linalg.norm(E - S)
        tt = ((cen - S) @ u) / np.linalg.norm(E - S)
        dist = np.linalg.norm(np.cross(cen - S, u), axis=1)
        msk = (np.sign(cen[:, 0]) == sg) & (tt >= -0.5) & (tt <= 1.0) & (cen[:, 2] > E[2] - 20) & (dist < 95) & ((w[t] >= 0.5).all(1) | (tt < 0.35))
        p = sample_surface(v, t, msk, 90000)
        d = np.array([0, 0, -1.0]); a = np.cross(u, d); c = u @ d; K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
        Rm = np.eye(3) + K + K @ K / (1 + c)
        s_arm = np.linalg.norm(j1('elbow_' + nm) - j1('shoulder_' + nm)) / np.linalg.norm(E - S)
        q = (p - S) @ Rm.T * s_arm + j1('shoulder_' + nm)
        fill_rows(G, q, lab, lambda z: SKIN, overwrite=False)
    # ---- masks -> parts
    names = {1: 'trunk', 4: 'upper_arm_L', 5: 'upper_arm_R', 10: 'thigh_L', 11: 'thigh_R', 12: 'shin_L', 13: 'shin_R'}
    own = {n: G.lab == i for i, n in names.items()}
    grad = GB.normal_field(G.lab > 0)
    out = os.path.join(HERE, 'work', m1, 'parts'); os.makedirs(out, exist_ok=True)
    for fn in os.listdir(out): os.remove(os.path.join(out, fn))
    for n, mk in own.items():
        if not mk.any(): continue
        vv, qq, cc = GB.mesh(mk, G.col)
        np.savez_compressed(os.path.join(out, n + '.npz'), v=GB.to_world(vv), q=qq[:, ::-1], c=cc, n=GB.vertex_normals(grad, vv))
    occ = G.lab > 0; zz = np.argwhere(occ)[:, 2]; xx = np.argwhere(occ)[:, 0] + GB.X0
    info.update(s_leg=s_leg, s_tr=s_tr, voxels=int(occ.sum()), body_rows=[int(-zz.max() - 1), int(-zz.min())], x_range=[int(xx.min()), int(xx.max() + 1)])
    json.dump(info, open(os.path.join(HERE, 'work', m1, 'info.json'), 'w'))
    print(opt, '->', m1, info)


if __name__ == '__main__':
    want = sys.argv[1:]
    for opt, mus, m1 in BODIES:
        if not want or opt in want: build(opt, mus, m1)
