"""Eye test round 2: option M -> style warp -> superellipse cells (n 2.6, method 1's fill) -> rigid parts. Rules, same for all bodies:
 1 superellipse rows, row profiles smoothed along the height (gaussian, 1.3 rows)
 2 shoulder: trunk top flat out to the shoulder-joint width up to the neck joint; arm cap flat (rows above the first arm row repeat it)
 3 arms: width/depth factor (method 1 upper arm box / option M mid upper arm), muscle slope B+(A-B)m/4; rest arm spread by gen_body's rule
 4 legs: thigh_high -> knee linear taper with method 1's ratio (muscle slope); above thigh_high constant; straight legs (centre on the method 1 joint line)
 5 trunk depth (front/back reach) from method 1's section rules by sex, fat, muscle (generator/sections.py)
    uv run --with numpy --with scipy python build_eye2.py [OPT ...]"""
import json
import os
import sys

import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree

import build_eye as B1
from build_eye import GB, R, HERE, heights, load_factors, factor, sample_surface, centre_line, SKIN, SHIRT, SHORTS
import sections as SE

BODIES = [('M40', 4, 'M04', 'M', 0, 4), ('M00', 0, 'M00', 'M', 0, 0), ('F00', 0, 'F00', 'F', 0, 0), ('F44', 4, 'F44', 'F', 4, 4)]   # opt, muscle, m1, sex, fat, muscle
REFS = [('M40', 'M04', 'M04', 4), ('M00', 'M00', 'M00_FLAT', 0), ('F00', 'F00', 'F00_FLAT', 0), ('F40', 'F04', 'F04_FLAT', 4)]            # arm / leg factor references
PIL = os.path.join(R, 'blender', 'pilot')
SIG = 1.3


def rule(vals_by_ref, m):
    a = (vals_by_ref['M04'] + vals_by_ref['F04']) / 2; b = (vals_by_ref['M00'] + vals_by_ref['F00']) / 2
    return b + (a - b) * m / 4


def load(opt):
    f = os.path.join(R, 'bodygen_m', 'out', opt + '_h3_e000')
    with np.load(os.path.join(f, 'mesh.npz')) as d: v, t = d['v'].astype(float), d['t']
    with np.load(os.path.join(f, 'parts.npz')) as d: pv, arm = d['v'], d['arm']
    pv = pv[:len(arm)]; v[:, 0] *= -1
    w = arm[cKDTree(pv * [-1, 1, 1]).query(v)[1]]
    J = {j['name']: np.array([-j['x'], j['y'], j['z']]) for j in json.load(open(os.path.join(f, 'body.json')))['joints']}
    return v, t, w, J


def arm_points(v, t, w, J, j1, nm='L', n=90000):
    """w>=0.5 arm samples, rotated so the upper arm hangs straight, uniform scale, shoulder joint on method 1's"""
    sg = -1 if nm == 'L' else 1
    S, E = J['shoulder_' + nm], J['elbow_' + nm]; u = (E - S) / np.linalg.norm(E - S); cen = v[t].mean(1)
    tt = ((cen - S) @ u) / np.linalg.norm(E - S)
    msk = (w[t] >= 0.5).all(1) & (np.sign(cen[:, 0]) == sg) & (tt >= -0.5) & (tt <= 1.0) & (cen[:, 2] > E[2] - 20)
    p = sample_surface(v, t, msk, n)
    d = np.array([0, 0, -1.0]); a = np.cross(u, d); c = u @ d; K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    Rm = np.eye(3) + K + K @ K / (1 + c)
    s_arm = np.linalg.norm(j1('elbow_' + nm) - j1('shoulder_' + nm)) / np.linalg.norm(E - S)
    return (p - S) @ Rm.T * s_arm + j1('shoulder_' + nm)


def sk1(m1):
    sk = json.load(open(os.path.join(R, 'blender', 'engine', 'skeletons', m1 + '.json')))['joints']
    return lambda n: np.array(sk[n], float)


def arm_factors():
    """method 1 upper arm box (shape_report) / option M mid upper arm (z -58..-48 px): width, depth per reference body -> rule"""
    W, D = {}, {}
    for opt, m1, pdir, mus in REFS:
        v, t, w, J = load(opt); j1 = sk1(m1)
        p = arm_points(v, t, w, J, j1)
        s = p[(p[:, 2] > -58) & (p[:, 2] < -48)]
        b = json.load(open(os.path.join(PIL, pdir, 'shape_report.json')))['parts']['upper_L']['box']
        W[m1], D[m1] = (b['x'][1] - b['x'][0]) / np.ptp(s[:, 0]), (b['y'][1] - b['y'][0]) / np.ptp(s[:, 1])
    return W, D


def leg_ratios():
    F = load_factors(); rw, rd = {}, {}
    for opt, m1, pdir, mus in REFS:
        lab = m1
        # method 1 norms are stored per body in factors_joints.csv (labels M04 M00 F00 F04)
        import csv
        rows = {(r['region'], r['measure'], r['body']): float(r['method1_norm']) for r in csv.DictReader(open(os.path.join(R, 'style_test', 'factors_joints.csv')))}
        rw[lab] = rows[('knee', 'width', lab)] / rows[('thigh_high', 'width', lab)]
        rd[lab] = rows[('knee', 'depth', lab)] / rows[('thigh_high', 'depth', lab)]
    return rw, rd


def prof(P, k0, k1):
    """per row k0..k1: x half width, x centre, y centre, y depth; invalid rows interpolated; gaussian smoothed"""
    ks = np.arange(k0, k1 + 1); n = len(ks); hw = np.full(n, np.nan); cx = hw.copy(); cy = hw.copy(); dd = hw.copy()
    for i, k in enumerate(ks):
        q = P[np.abs(P[:, 2] + k + 0.5) <= 0.5]
        if len(q) < 8: continue
        hw[i] = np.ptp(q[:, 0]) / 2; cx[i] = (q[:, 0].min() + q[:, 0].max()) / 2; cy[i] = (q[:, 1].min() + q[:, 1].max()) / 2; dd[i] = np.ptp(q[:, 1])
    ok = ~np.isnan(hw)
    out = []
    for a in (hw, cx, cy, dd):
        a = np.interp(ks, ks[ok], a[ok]); out.append(gaussian_filter1d(a, SIG, mode='nearest'))
    return ks, out


def build(opt, mus, m1, sex, fat, mus_code):
    F = load_factors(); v, t, w, J = load(opt); j1 = sk1(m1)
    mm = dict(A=J['ankle_L'][2], K=J['knee_L'][2], H=J['hip_L'][2], B=J['j_belt'][2], C=J['j_chest'][2], S=J['shoulder_L'][2], N=J['neck'][2], T=v[:, 2].max())
    lm_opt = [mm[k] for k in 'AKHBCSN']; lm_px = [j1('ankle_L')[2], j1('knee_L')[2], j1('hip_L')[2], j1('j_belt')[2], j1('j_chest')[2], j1('shoulder_L')[2], j1('neck')[2]]
    zmap = lambda z: np.interp(z, lm_opt, lm_px)
    Lopt, Topt = mm['H'] - mm['A'], mm['S'] - mm['H']; s_leg, s_tr = (lm_px[2] - lm_px[0]) / Lopt, (lm_px[5] - lm_px[2]) / Topt
    tab = {}
    for kind in ('leg', 'trunk'):
        rr = [(z, n) for n, z, k in heights(mm) if k == kind]; zs = np.array([z for z, _ in rr])
        tab[kind] = (zs, np.array([factor(F, n, 'width', mus) for _, n in rr]), np.array([factor(F, n, 'depth', mus) for _, n in rr]))
    def fac(kind, z):
        zs, fw, fd = tab[kind]; zc = np.clip(z, zs[0], zs[-1]); return GB.pchip(zs, fw, zc), GB.pchip(zs, fd, zc)
    keep = (w[t] < 0.5).all(1); cen = v[t].mean(1); z_cr = mm['H'] - 0.10 * Lopt
    S1 = SE.clamp_min(SE.sections(sex, fat, mus_code)); sec = S1['sec']
    G = GB.Grid(); info = dict(body=opt, m1=m1)
    zb, zh, zsh = lm_px[3], lm_px[2], lm_px[5]
    col_trunk = lambda z: SHIRT if z >= zb else (SHORTS if z >= zh else SKIN)
    rw, rd = leg_ratios(); r_w, r_d = rule(rw, mus), rule(rd, mus)
    # ---- legs
    zth = tab['leg'][0][5]                                          # option M z of thigh_high
    for nm, sg in (('L', -1), ('R', 1)):
        msk = keep & (cen[:, 2] >= mm['A']) & (cen[:, 2] < z_cr) & (np.sign(cen[:, 0]) == sg)
        p = B1.sample_surface(v, t, msk, 220000)
        zq = np.linspace(p[:, 2].min(), p[:, 2].max(), 60); cx, cy = centre_line(p, zq)
        cx_o, cy_o = np.interp(p[:, 2], zq, cx), np.interp(p[:, 2], zq, cy); fw, fd = fac('leg', p[:, 2])
        q = np.stack([sg * 0 + fw * s_leg * (p[:, 0] - cx_o), fd * s_leg * (p[:, 1] - cy_o), zmap(p[:, 2])], 1)
        k0, k1 = int(np.floor(-q[:, 2].max())), int(np.ceil(-q[:, 2].min()))
        ks, (hw, _, _, dd) = prof(q, k0, k1)
        zc = -(ks + 0.5); zt, zk = float(zmap(zth)), lm_px[1]
        i_t = int(np.argmin(np.abs(zc - zt))); i_k = int(np.argmin(np.abs(zc - zk)))
        for arr, r in ((hw, r_w), (dd, r_d)):
            top = arr[i_t]; arr[:i_t] = top                          # above thigh_high: constant
            lo, hi = sorted((i_t, i_k)); arr[lo:hi + 1] = np.linspace(top, top * r, hi - lo + 1)   # thigh_high -> knee: method 1's taper
            arr[hi:] = np.minimum(arr[hi:], arr[hi])                   # nothing below the knee wider than the knee (straight legs)
        hw, dd = gaussian_filter1d(hw, 1.0, mode='nearest'), gaussian_filter1d(dd, 1.0, mode='nearest')
        for i, k in enumerate(ks):
            z = zc[i]; cxl = float(np.interp(z, [lm_px[0], lm_px[1], lm_px[2]], [j1('ankle_' + nm)[0], j1('knee_' + nm)[0], j1('hip_' + nm)[0]]))
            lab = (10 if z >= zk else 12) + (nm == 'R')
            G.fill(int(k), int(round(cxl)), max(hw[i], 1), 0, max(dd[i] / 2, 1), max(dd[i] / 2, 1), lab, SHORTS if (z >= zh and z < zb) else SKIN)
    # ---- trunk: width from the warp, depth from method 1's rules (sections by sex / fat / muscle)
    msk = keep & (cen[:, 2] >= z_cr) & (cen[:, 2] <= mm['N'])
    p = B1.sample_surface(v, t, msk, 330000)
    fw, fd = fac('trunk', p[:, 2]); q = np.stack([fw * s_tr * p[:, 0], fd * s_tr * p[:, 1], zmap(p[:, 2])], 1)
    k0, k1 = int(np.floor(-q[:, 2].max())), int(np.ceil(-q[:, 2].min()))
    ks, (hw, _, _, dd) = prof(q, k0, k1); zc = -(ks + 0.5)
    i_s = int(np.argmin(np.abs(zc - zsh))); hw_top = hw[i_s]
    hw[zc > zsh] = hw_top                                               # square shoulders: flat to the neck joint, full shoulder width
    sec_tr = {kk: dict(sec[kk]) for kk in SE.TRUNK}
    sec_tr['crotch'] = dict(sec['hips'], Z=sec['thigh_high']['Z'] - 0.5, d=sec['hips']['d'] * 0.9, share=0.5)
    names = sorted(['crotch'] + SE.TRUNK, key=lambda n: sec_tr[n]['Z']); Zs = np.array([sec_tr[n]['Z'] for n in names])
    for i in range(1, len(Zs)):
        if Zs[i] - Zs[i - 1] < 1.5: Zs[i] = Zs[i - 1] + 1.5
    Dd = np.array([sec_tr[n]['d'] for n in names]); Sh = np.array([sec_tr[n]['share'] for n in names])
    for i, k in enumerate(ks):
        z = zc[i]; zq_ = np.clip(z, Zs[0], Zs[-1]); d_ = float(GB.pchip(Zs, Dd, zq_)); sh_ = float(GB.pchip(Zs, Sh, zq_))
        G.fill(int(k), 0, max(hw[i], 1), 0, max(sh_ * d_, 1), max((1 - sh_) * d_, 1), 1, col_trunk(z), overwrite=False, centre=True)
    # ---- arms
    Wf, Df = arm_factors(); a_w, a_d = rule(Wf, mus), rule(Df, mus); fb = json.load(open(os.path.join(PIL, m1 if m1 == 'M04' else m1 + '_FLAT', 'shape_report.json')))
    own_arm = {}
    for nm, lab, sg in (('L', 4, -1), ('R', 5, 1)):
        p = arm_points(v, t, w, J, j1, nm)
        jx = j1('shoulder_' + nm)
        q = np.stack([jx[0] + a_w * (p[:, 0] - jx[0]), jx[1] + a_d * (p[:, 1] - jx[1]), p[:, 2]], 1)
        q = q[(q[:, 2] < j1('shoulder_' + nm)[2] + 2) & (q[:, 2] > j1('elbow_' + nm)[2] - 1)]       # elbow row is where the old forearm starts
        k0, k1 = int(np.floor(-q[:, 2].max())), int(np.ceil(-q[:, 2].min()))
        ks, (hw, _, _, dd) = prof(q, k0, k1)
        capm = (-(ks + 0.5)) > jx[2] - 6; hw[capm] = hw.max(); dd[capm] = dd.max()                   # boxy deltoid cap: the cap rows take the widest arm row
        top_k = int(-(-34.0)) if False else 34                                                       # arm cap top = trunk top row (method 1: -34)
        for k in range(top_k, int(ks[0])): G.fill(k, int(round(jx[0])), max(hw[0], 1), 0, max(dd[0] / 2, 1), max(dd[0] / 2, 1), lab, SKIN, overwrite=False)   # flat boxy cap
        for i, k in enumerate(ks): G.fill(int(k), int(round(jx[0])), max(hw[i], 1), 0, max(dd[i] / 2, 1), max(dd[i] / 2, 1), lab, SKIN, overwrite=False)
    # ---- rest arm spread: gen_body rule (smallest angle, 0.5 steps, that clears the old forearm + hand box and the upper arm below the cap)
    rest = (G.lab == 1) | np.isin(G.lab, (10, 11, 12, 13)); rest = GB.dilate(rest)
    fbx = fb['parts']['fore_L']['box']; cells = []
    for ix in range(fbx['x'][0], fbx['x'][1]):
        for iy in range(fbx['y'][0], fbx['y'][1]):
            for z in range(-91, fbx['z'][1]): cells.append((ix + 0.5, iy + 0.5, z + 0.5))
    ia = np.argwhere(G.lab == 4); upper = np.stack([ia[:, 0] + GB.X0 + 0.5, ia[:, 1] + GB.Y0 + 0.5, -(ia[:, 2] + 0.5)], 1)
    pos = np.vstack([np.array(cells), upper]); sh = j1('shoulder_L'); pos = pos[pos[:, 2] < sh[2] - 10]
    abd = 45.0
    for a2 in range(0, 91):
        th = np.radians(a2 * 0.5); pp = pos - sh; x = pp[:, 0] * np.cos(th) + pp[:, 2] * np.sin(th); z = -pp[:, 0] * np.sin(th) + pp[:, 2] * np.cos(th)
        qq = np.stack([x + sh[0], pp[:, 1] + sh[1], z + sh[2]], 1); ix = np.floor(qq[:, 0] - GB.X0).astype(int); iy = np.floor(qq[:, 1] - GB.Y0).astype(int); iz = np.floor(-qq[:, 2]).astype(int)
        ok = (ix >= 0) & (ix < GB.NX) & (iy >= 0) & (iy < GB.NY) & (iz >= 0) & (iz < GB.NZ)
        if not rest[ix[ok], iy[ok], iz[ok]].any(): abd = a2 * 0.5; break
    info['rest_abduction_deg'] = abd
    # ---- parts out
    nmz = {1: 'trunk', 4: 'upper_arm_L', 5: 'upper_arm_R', 10: 'thigh_L', 11: 'thigh_R', 12: 'shin_L', 13: 'shin_R'}
    own = {n: G.lab == i for i, n in nmz.items()}; grad = GB.normal_field(G.lab > 0)
    out = os.path.join(HERE, 'work2', m1, 'parts'); os.makedirs(out, exist_ok=True)
    for fn in os.listdir(out): os.remove(os.path.join(out, fn))
    for n, mk in own.items():
        if not mk.any(): continue
        vv, qq, cc = GB.mesh(mk, G.col)
        np.savez_compressed(os.path.join(out, n + '.npz'), v=GB.to_world(vv), q=qq[:, ::-1], c=cc, n=GB.vertex_normals(grad, vv))
    info.update(s_leg=float(s_leg), s_tr=float(s_tr), arm_w=float(a_w), arm_d=float(a_d), leg_taper=[float(r_w), float(r_d)], voxels=int((G.lab > 0).sum()))
    json.dump(info, open(os.path.join(HERE, 'work2', m1, 'info.json'), 'w')); print(info)


if __name__ == '__main__':
    want = sys.argv[1:]
    for b in BODIES:
        if not want or b[0] in want: build(*b)
