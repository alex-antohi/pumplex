"""Template bodies: MakeHuman CC0 base + targets, fitted to the sections of ../bodygen/model.py. No Blender.
run: uv run --with numpy --with scipy --with scikit-image python -B fit.py [M40 F44]
writes out/<code>/body.json (the model's sections, snapshot) and parts.npz (body mesh in mm + the head egg and mitten hulls)."""
import json, math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
BODYGEN = os.path.join(HERE, '..', 'bodygen')
sys.path.insert(0, BODYGEN)
sys.dont_write_bytecode = True   # nothing is written into ../bodygen
import numpy as np
from scipy.optimize import least_squares
from scipy.spatial import ConvexHull

import model
import mh
import geo

EXTRA = {'stomach-pregnant': ['stomach/stomach-pregnant'], 'hip-scale-depth': ['hip/hip-scale-depth'], 'hip-scale-horiz': ['hip/hip-scale-horiz']}
mh.SLIDERS.update(EXTRA)

BODIES = {'M40': ('M', 3, 4, 0, 0.0), 'F44': ('F', 3, 4, 4, 0.0)}
CURRENT = lambda code: os.path.join(BODYGEN, 'out', code, 'body.json')

TRUNK = ('hips', 'waist', 'rib10', 'chest', 'axilla', 'shoulder', 'neck_base', 'neck')
TRUNK_B = ('hips', 'waist', 'rib10', 'chest', 'neck_base', 'neck')   # axilla: the arm is in the cut; shoulder: the deltoid is
LEG = ('ankle', 'calf', 'knee', 'thigh_low', 'thigh_mid', 'thigh_high')
ARM = ('biceps', 'elbow', 'forearm', 'wrist')


NB0 = geo.NB


def sections(body):
    return {s['name']: s for s in body['sections']}


def whole(mask):
    return mask if len(mask) != NB0 else np.append(mask, np.zeros(len(mh.base()[0]) - NB0, bool))


def measure_z(v, keep, z):
    """(x min, x max, y min, y max) of the cut at z"""
    p = geo.cut(v, z, keep)
    return p[:, 0].min(), p[:, 0].max(), p[:, 1].min(), p[:, 1].max()


class Arm:
    """frame of one arm: s along shoulder -> wrist (in x-z), u across (in x-z), y depth. side +1 / -1"""
    def __init__(self, sh, wr, side):
        self.side = side
        self.sh = np.array(sh, float)
        d = np.array((wr[0] - sh[0], 0, wr[2] - sh[2]))
        self.a = d / np.linalg.norm(d)
        self.n = np.array((-self.a[2], 0, self.a[0])) * side   # points away from the body

    def coords(self, p):
        q = p - self.sh
        return q @ self.a, q @ self.n, q[:, 1]


def arm_cut(v, keep, arm, d):
    """(u min, u max, y min, y max) of the arm cut at distance d along the axis"""
    NB = geo.NB
    s, u, y = arm.coords(v[:NB])
    e = geo.E[keep[geo.E[:, 0]] & keep[geo.E[:, 1]]]
    a, b = s[e[:, 0]] - d, s[e[:, 1]] - d
    hit = (a > 0) != (b > 0)
    e, a, b = e[hit], a[hit], b[hit]
    f = a / (a - b)
    uu = u[e[:, 0]] + f * (u[e[:, 1]] - u[e[:, 0]])
    yy = y[e[:, 0]] + f * (y[e[:, 1]] - y[e[:, 0]])
    return uu.min(), uu.max(), yy.min(), yy.max()


def solve(sex, body, start):
    """macro muscle / weight and the sliders that bring the raw template closest to the sections"""
    S = sections(body)
    names = list(mh.SLIDERS)
    v0, jt0, _ = geo.warp(mh.body(sex, *start), body)
    wl, wr = geo.arm_weights(v0, jt0, 1), geo.arm_weights(v0, jt0, -1)
    trunk_keep = whole(wl + wr < 0.5)
    arm_keep = wl > 0.5
    J = {j['name']: j for j in body['joints']}
    sh_z = J['shoulder_L']['z']
    total = math.dist((J['shoulder_L']['x'], sh_z), (J['wrist_L']['x'], J['wrist_L']['z']))

    def residuals(p):
        v, jt, _ = geo.warp(mh.body(sex, p[0], p[1], zip(names, p[2:])), body)
        r = []
        for name in TRUNK:
            s = S[name]
            x0, x1, y0, y1 = measure_z(v, trunk_keep, s['z'])
            if name in TRUNK_B:
                r.append(math.log((x1 - x0) / s['b']))
            r.append(math.log((y1 - y0) / (s['front'] + s['back'])))
        half = whole((wl + wr < 0.5) & (v[:geo.NB, 0] > 0))
        for name in LEG:
            s = S[name]
            x0, x1, y0, y1 = measure_z(v, half, s['z'] - 2)
            r += [math.log((x1 - x0) / s['b']), math.log((y1 - y0) / (s['front'] + s['back']))]
        arm = Arm(jt['l-shoulder'], jt['l-hand'], 1)
        length = np.linalg.norm((jt['l-hand'] - jt['l-shoulder'])[[0, 2]])
        for name in ARM:
            s = S[name]
            u0, u1, y0, y1 = arm_cut(v, arm_keep, arm, (sh_z - s['z']) * length / total)
            r += [0.7 * math.log((u1 - u0) / s['b']), 0.7 * math.log((y1 - y0) / (s['front'] + s['back']))]
        return np.concatenate((r, 0.05 * p[2:]))

    lo = np.array([0.0, 0.0] + [-1.0] * len(names))
    hi = np.array([1.0, 1.0] + [1.0] * len(names))
    p0 = np.clip(np.array(list(start) + [0.0] * len(names)), lo, hi)
    # muscle is what the step says; weight and the sliders are free
    lo[0] = start[0] - 0.1
    sol = least_squares(residuals, p0, bounds=(lo, hi), diff_step=1e-3, max_nfev=60, loss='soft_l1', f_scale=0.15)
    p = sol.x
    n = len(residuals(p)) - len(names)
    print('  solve: muscle %.2f weight %.2f, rms log error %.3f -> %.3f, sliders %s' % (
        p[0], p[1], np.sqrt(np.mean(residuals(p0)[:n] ** 2)), np.sqrt(np.mean(residuals(p)[:n] ** 2)),
        ' '.join('%s %+.2f' % (k, s) for k, s in zip(names, p[2:]) if abs(s) > 0.15)))
    return p[0], p[1], dict(zip(names, p[2:]))


def smooth_step(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def curve(stations, z):
    """monotone cubic through (z, value) stations, constant beyond the ends"""
    zs, ys = zip(*sorted(stations))
    return model.pchip(zs, ys, np.clip(z, zs[0], zs[-1]))


def pose_arm(v, w, jt, body, side):
    """turn the arm about the shoulder onto the model's arm line, move the shoulder onto the model's, scale the three segment lengths.
    returns the moved copy of all vertices (to be blended by w) and the new Arm frame"""
    NB = geo.NB
    J = {j['name']: j for j in body['joints']}
    S = sections(body)
    flip = np.array((side, 1, 1))
    sh, el, ha, tip = (jt[n] * flip for n in ('l-shoulder', 'l-elbow', 'l-hand', 'l-finger-3-4'))
    Jt = lambda n: np.array((side * J[n + '_L']['x'], 0.0, J[n + '_L']['z']))
    tsh, tel, twr = Jt('shoulder'), Jt('elbow'), Jt('wrist')
    ang = lambda d: math.atan2(d[0] * side, -d[2])   # from straight down, outwards
    turn = ang(twr - tsh) - ang(ha - sh)
    bv = v[:NB]

    def rot(p, pivot, angles):
        q = p - pivot
        c, s = np.cos(angles), np.sin(angles)
        out = q.copy()
        out[:, 0] = q[:, 0] * c - q[:, 2] * s * side
        out[:, 2] = q[:, 0] * s * side + q[:, 2] * c
        return out + pivot

    # angle scaled by the weight: the shoulder bends instead of collapsing
    p = rot(bv, sh, turn * w)
    el2 = rot(el[None], sh, turn)[0]
    ha2 = rot(ha[None], sh, turn)[0]
    old = Arm(sh, ha2, side)
    upper = np.linalg.norm(el2 - sh)
    s = old.coords(p)[0]
    # straighten the elbow in the front view: forearm onto the model's line
    bend = ang(twr - tsh) - ang(ha2 - el2)
    p = rot(p, el2, bend * w * smooth_step((s - upper + 40) / 80))
    ha3 = rot(ha2[None], el2, bend)[0]
    tip3 = rot(rot(tip[None], sh, turn), el2, bend)[0]
    arm = Arm(sh, ha3, side)
    s, u, y = arm.coords(p)
    s_el = arm.coords(el2[None])[0][0]
    s_wr = arm.coords(ha3[None])[0][0]
    s_tip = arm.coords(tip3[None])[0][0]
    t_el = np.linalg.norm(tel - tsh)
    t_wr = np.linalg.norm(twr - tsh)
    fingertip = J['shoulder_L']['z'] - S['fingertip']['z']
    s_new = np.interp(s, (0, s_el, s_wr, s_tip, s_tip + 100), (0, t_el, t_wr, fingertip - 8, fingertip + 92))
    s_new = np.where(s < 0, s, s_new)
    # the elbow and wrist joints sit on y = their own forward offset; bring the axis to the body line
    y_axis = np.interp(s, (0, s_el, s_wr, s_tip), (sh[1], el2[1], ha3[1] + 15, tip3[1] + 30))
    y = y - (y_axis - sh[1])
    end = Arm(tsh, twr, side)
    out = v.copy()
    out[:NB] = tsh + np.outer(s_new, end.a) + np.outer(u, end.n) + np.outer(y, (0, 1, 0))
    wrist_s = t_wr
    return out, end, wrist_s


def conform(v, w_l, w_r, arms, body, y_shift, rounds=8, damp=0.7):
    """scale breadth and depth section by section until the cuts match; trunk, legs (each side) and arms"""
    NB = geo.NB
    S = sections(body)
    L = body['landmarks']
    J = {j['name']: j for j in body['joints']}
    w = w_l + w_r
    nall = len(v)
    trunk_keep = whole(w < 0.5)
    v = v.copy()
    crotch, hips_z = L['crotch'], S['hips']['z']
    sh_z = J['shoulder_L']['z']
    for it in range(rounds):
        bv = v[:NB]
        x, y, z = bv[:, 0].copy(), bv[:, 1].copy(), bv[:, 2].copy()
        # ---- trunk
        sx, sy, c0, c1 = [], [], [], []
        for name in TRUNK:
            s = S[name]
            x0, x1, y0, y1 = measure_z(v, trunk_keep, s['z'])
            if name in TRUNK_B:
                sx.append((s['z'], (s['b'] / (x1 - x0)) ** damp))
            sy.append((s['z'], ((s['front'] + s['back']) / (y1 - y0)) ** damp))
            mid = (y0 + y1) / 2
            want = (s['back'] - s['front']) / 2
            c0.append((s['z'], mid))
            c1.append((s['z'], mid + damp * ((want + y_shift[name]) - mid)))
        sx.append((S['jaw']['z'] + 20, 1.0))
        sy.append((S['jaw']['z'] + 20, 1.0))
        tx = x * curve(sx, z) - x
        ty = curve(c1, z) + (y - curve(c0, z)) * curve(sy, z) - y
        fade = 1 - smooth_step((z - S['jaw']['z']) / 40)
        tx, ty = tx * fade, ty * fade
        # ---- legs
        lx, ly = np.zeros(NB), np.zeros(NB)
        for side, ww in ((1, w_l), (-1, w_r)):
            own = bv[:, 0] * side > 0
            keep = whole((w < 0.5) & own)
            st = {k: [] for k in ('sx', 'sy', 'm', 'c', 'y0', 'y1')}
            for name in LEG:
                s = S[name]
                x0, x1, y0, y1 = measure_z(v, keep, s['z'] - 2)
                if side < 0:
                    x0, x1 = -x1, -x0
                st['sx'].append((s['z'], ((s['b'] + (2 if name in ('ankle', 'calf') else 0)) / (x1 - x0)) ** damp))
                st['sy'].append((s['z'], ((s['front'] + s['back']) / (y1 - y0)) ** damp))
                mid = (x0 + x1) / 2
                st['m'].append((s['z'], mid))
                st['c'].append((s['z'], mid + damp * (s['cx'] - mid)))
                ym = (y0 + y1) / 2
                st['y0'].append((s['z'], ym))
                st['y1'].append((s['z'], ym + damp * ((s['back'] - s['front']) / 2 + y_shift[name] - ym)))
            ax = np.abs(x)
            zl = z
            nx = curve(st['c'], zl) + (ax - curve(st['m'], zl)) * curve(st['sx'], zl)
            ny = curve(st['y1'], zl) + (y - curve(st['y0'], zl)) * curve(st['sy'], zl)
            lx[own] = (side * nx - x)[own]
            ly[own] = (ny - y)[own]
        # below the crotch the legs rule; between crotch and hips both, with the midline held by the trunk
        lam = 1 - smooth_step((z - crotch + 40) / (hips_z - crotch + 80))
        lam_x = lam * np.where(z > crotch - 60, smooth_step(np.abs(x) / 50), 1.0)
        dx = lam_x * lx + (1 - lam) * tx
        dy = lam * ly + (1 - lam) * ty
        arm_free = 1 - w
        v[:NB, 0] += dx * arm_free
        v[:NB, 1] += dy * arm_free
        # ---- arms
        for side, ww, (arm, wrist_s) in ((1, w_l, arms[0]), (-1, w_r, arms[1])):
            keep = ww > 0.5
            su, sv, cu, cv = [], [], [], []
            # the upper arm is lofted from the model (upper_arm); the template arm starts below its middle
            bic, elb = S['biceps'], S['elbow']
            low = {k: 0.55 * bic[k] + 0.45 * elb[k] for k in ('z', 'b', 'front', 'back')}
            for s in (low, elb, S['forearm'], S['wrist']):
                d = sh_z - s['z']
                u0, u1, y0, y1 = arm_cut(v, keep, arm, d)
                su.append((d, (s['b'] / (u1 - u0)) ** damp))
                sv.append((d, ((s['front'] + s['back']) / (y1 - y0)) ** damp))
                cu.append((d, (u0 + u1) / 2))
                cv.append((d, (y0 + y1) / 2))
            ss, uu, yy = arm.coords(v[:NB])
            # ratios fade to 1 into the shoulder and into the hand
            fade = 1 - smooth_step((ss - wrist_s - 10) / 60)
            du = (uu - curve(cu, ss)) * (curve(su, ss) - 1) * fade
            dv = (yy - curve(cv, ss)) * (curve(sv, ss) - 1) * fade
            # the axis drifts to the joint line
            du -= damp * curve(cu, ss) * fade
            dv -= damp * curve(cv, ss) * fade
            v[:NB] += (np.outer(du, arm.n) + np.outer(dv, (0, 1, 0))) * ww[:, None]
    return v


def relax(v, weight, rounds):
    """Laplacian smoothing of the template where weight > 0"""
    NB = geo.NB
    v = v.copy()
    e = np.vstack((geo.E, geo.E[:, ::-1]))
    n = np.maximum(np.bincount(e[:, 0], minlength=NB), 1)[:, None]
    weight = weight * (np.bincount(e[:, 0], minlength=NB) > 0)
    for _ in range(rounds):
        mean = np.column_stack([np.bincount(e[:, 0], v[e[:, 1], k], NB) for k in range(3)]) / n
        v[:NB] += 0.5 * weight[:, None] * (mean - v[:NB])
    return v


def feet(v, jt, body, sex):
    """each foot: length and breadth of the model, pointing straight ahead, ankle over the model's ankle"""
    NB = geo.NB
    with open(os.path.join(BODYGEN, 'fits.json'), encoding='utf-8') as fh:
        C = json.load(fh)[sex]['const']
    J = {j['name']: j for j in body['joints']}
    ank = body['landmarks']['ankle']
    bv = v[:NB]
    lam = 1 - smooth_step((bv[:, 2] - ank * 0.4) / (ank * 0.55))
    for side in (1, -1):
        own = (bv[:, 0] * side > 0) & (bv[:, 2] < ank * 0.8)
        p = bv[own]
        cov = np.cov((p[:, :2] - p[:, :2].mean(0)).T)
        axis = np.linalg.eigh(cov)[1][:, -1]
        if axis[1] > 0:
            axis = -axis
        ang = math.atan2(axis[0], -axis[1])   # turned out by this much
        c, s = math.cos(ang), math.sin(ang)
        mid = p[:, :2].mean(0)
        sel = (bv[:, 0] * side > 0) & (lam > 0)
        q = bv[sel, :2] - mid
        a = q @ np.array((-s, c))   # along the foot, back positive
        b = q @ np.array((c, s))
        ao = (p[:, :2] - mid) @ np.array((-s, c))
        bo = (p[:, :2] - mid) @ np.array((c, s))
        heel = C['foot_length'] * 0.24
        na = heel + (a - ao.max()) * C['foot_length'] / np.ptp(ao)
        nb = (b - (bo.max() + bo.min()) / 2) * C['foot_breadth'] / np.ptp(bo)
        new = np.column_stack((J['ankle_L']['x'] * side + nb, na))
        l = lam[sel][:, None]
        bv[sel, :2] = bv[sel, :2] * (1 - l) + new * l
    # the instep slopes down from the ankle: at the ankle section only the leg is left
    S = sections(body)
    a = S['ankle']
    z, y = bv[:, 2], bv[:, 1]
    open_ = smooth_step((ank - z) / 35)   # 0 at the ankle and above, 1 well below
    near = z < ank + 40
    front = a['front'] + 1 + open_ * C['foot_length']
    back = a['back'] + 1 + open_ * C['foot_length'] * 0.2
    bv[near, 1] = np.clip(y, -front, back)[near]
    v[:NB, 2] = np.maximum(v[:NB, 2], 0)
    return v


def lofted(secs, levels=40):
    """(b, front, back, z) stations -> points of a smooth solid: rings at many levels, monotone cubic in between"""
    z = [q[3] for q in secs]
    zq = np.linspace(z[0], z[-1], levels)
    b, f, k = (model.pchip(z, [q[i] for q in secs], zq) for i in range(3))
    return np.vstack([np.column_stack((model.ring(b[i], f[i], k[i], 2.0, 72), np.full(72, zq[i]))) for i in range(levels)])


def skin(p, n=72):
    """the rings of lofted() as a closed mesh: unlike a hull it keeps the hollow between neck and jaw"""
    rows = len(p) // n
    tris = []
    for i in range(rows - 1):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            tris += [[a, b, b + n], [a, b + n, a + n]]
    low, high = len(p), len(p) + 1
    for k in range(n):
        tris += [[low, (k + 1) % n, k], [high, (rows - 1) * n + k, (rows - 1) * n + (k + 1) % n]]
    return np.vstack((p, p[:n].mean(0), p[-n:].mean(0))), np.array(tris)


def egg(body):
    """the plain head and neck: rings lofted through the model's neck and head sections, top at the body's height"""
    S = sections(body)
    j = S['jaw']
    top = body['landmarks']['top']
    n = S['neck']
    # the neck comes with the egg; its lower end tapers away inside the body, so no rim shows
    st = [(n['b'] * 0.5, n['front'] * 0.4, n['back'] * 0.5, n['z'] - 48), (n['b'] * 0.86, n['front'] * 0.82, n['back'] * 0.86, n['z'] - 22),
          (n['b'], n['front'], n['back'], n['z'])]
    st += [(S[n]['b'], S[n]['front'], S[n]['back'], S[n]['z']) for n in ('jaw', 'head_wide', 'head_upper', 'head_top', 'crown')]
    st += [(S['crown']['b'] * 0.3, S['crown']['front'] * 0.3, S['crown']['back'] * 0.3, top)]
    return skin(lofted(st))


def mitten(body, arm):
    """the model's hand sections (wrist, hand, fingertip) along the posed arm"""
    S = sections(body)
    sh_z = next(j for j in body['joints'] if j['name'] == 'shoulder_L')['z']
    d = {n: sh_z - S[n]['z'] for n in ('wrist', 'hand', 'fingertip')}
    w, h, t = S['wrist'], S['hand'], S['fingertip']
    st = [(w['b'] * 0.9, w['front'] * 0.9, w['back'] * 0.9, d['wrist'] - 12),
          (w['b'] * 1.05, w['front'], w['back'], d['wrist'] + 8),
          (h['b'], h['front'], h['back'], d['hand']), (t['b'] * 1.05, t['front'], t['back'], d['fingertip'] - 12),
          (t['b'] * 0.45, t['front'] * 0.5, t['back'] * 0.5, d['fingertip'] + 6)]
    p = lofted(st, 30)
    return hull(arm.sh + np.outer(p[:, 2], arm.a) + np.outer(p[:, 0], arm.n) + np.outer(p[:, 1], (0, 1, 0)))


def upper_arm(body, arm):
    """shoulder cap, deltoid and upper arm: the model's arm sections lofted along the posed arm"""
    S = sections(body)
    J = next(j for j in body['joints'] if j['name'] == 'shoulder_L')
    sh_x, sh_z = J['x'], J['z']
    st = [(n, sh_z - S[n]['z'], S[n]['cx'] - sh_x, S[n]['b'], S[n]['front'], S[n]['back']) for n in ('cap', 'deltoid', 'biceps', 'elbow')]
    cap, delt, bic, el = st
    mid = lambda i: 0.45 * el[i] + 0.55 * bic[i]
    rows = [(cap[1] - 26, cap[2] - 14, cap[3] * 0.25, cap[4] * 0.3, cap[5] * 0.3),
            (cap[1] - 14, cap[2] - 6, cap[3] * 0.75, cap[4] * 0.8, cap[5] * 0.8),
            (cap[1] + 8, cap[2], cap[3] * 1.12, cap[4] * 1.1, cap[5] * 1.1),
            (delt[1] + 10, delt[2] * 0.9, delt[3], delt[4], delt[5]),
            (bic[1], bic[2], bic[3] * 0.98, bic[4] * 0.98, bic[5] * 0.98),
            (mid(1), 0.0, mid(3) * 0.9, mid(4) * 0.9, mid(5) * 0.9)]
    z = [r[0] for r in rows]
    zq = np.linspace(z[0], z[-1], 40)
    u, b, f, k = (model.pchip(z, [r[i] for r in rows], zq) for i in (1, 2, 3, 4))
    pts = []
    for i in range(len(zq)):
        ring = model.ring(b[i], f[i], k[i], 2.0, 72)
        pts.append(arm.sh + np.outer(np.full(72, zq[i]), arm.a) + np.outer(ring[:, 0] + u[i], arm.n) + np.outer(ring[:, 1], (0, 1, 0)))
    return hull(np.vstack(pts))


def hull(p):
    h = ConvexHull(p)
    idx = {o: i for i, o in enumerate(h.vertices)}
    tris = []
    for tri, eq in zip(h.simplices, h.equations):
        a, b, c = p[tri]
        if np.dot(np.cross(b - a, c - a), eq[:3]) < 0:
            tri = tri[::-1]
        tris.append([idx[i] for i in tri])
    return p[h.vertices], np.array(tris)


def make(short):
    sex, height, muscle, fat, exag = BODIES[short]
    body = model.make(sex, height, muscle, fat, exag)
    code = body['inputs']['code']
    with open(CURRENT(code), encoding='utf-8') as fh:
        cur = json.load(fh)
    if abs(cur['rest_abduction_deg'] - body['rest_abduction_deg']) > 0.01:
        print('  note: arm angle now %s, current body has %s; using the current body' % (body['rest_abduction_deg'], cur['rest_abduction_deg']))
        body['rest_abduction_deg'] = cur['rest_abduction_deg']
        body['joints'] = cur['joints']
    out = os.path.join(HERE, 'out', code)
    os.makedirs(out, exist_ok=True)
    print(code, 'arm angle', body['rest_abduction_deg'])

    geo.reset()
    NB = geo.NB
    start = (min(1.0, 0.5 + muscle / 8), 0.35 + 0.65 * fat / 4)
    m, weight, sliders = solve(sex, body, start)
    v, jt, _ = geo.warp(mh.body(sex, m, weight, sliders), body)
    v, w_l, w_r = geo.split(v, jt)
    NB = geo.NB

    # arms: posed copy, blended by the weights
    al, arm_l, wr_l = pose_arm(v, w_l, jt, body, 1)
    ar, arm_r, wr_r = pose_arm(v, w_r, jt, body, -1)
    v[:NB] = v[:NB] + (al[:NB] - v[:NB]) * w_l[:, None] + (ar[:NB] - v[:NB]) * w_r[:, None]
    arms = ((arm_l, wr_l), (arm_r, wr_r))

    # the template's own front-back curve is kept: one shift for all stations (median of model minus mesh)
    S = sections(body)
    keep = whole(w_l + w_r < 0.5)
    shift = []
    for name in ('hips', 'waist', 'chest', 'shoulder'):
        x0, x1, y0, y1 = measure_z(v, keep, S[name]['z'])
        shift.append((S[name]['back'] - S[name]['front']) / 2 - (y0 + y1) / 2)
    v[:, 1] += float(np.median(shift))
    y_shift = {}
    for name in TRUNK + LEG:
        s = S[name]
        kk = keep if name in TRUNK else whole((w_l + w_r < 0.5) & (v[:NB, 0] > 0))
        x0, x1, y0, y1 = measure_z(v, kk, s['z'] - (0 if name in TRUNK else 2))
        want = (s['back'] - s['front']) / 2
        y_shift[name] = 0.6 * ((y0 + y1) / 2 - want)
    y_shift['ankle'] = y_shift['thigh_high'] = 0.0   # the model's own place: the foot is built around it, one side is hidden at the thigh

    aw = w_l + w_r
    zz = v[:, 2]
    detail = smooth_step((zz - 700) / 100) * (1 - smooth_step((zz - 1400) / 60)) * (aw < 0.5)
    v = relax(v, detail * (0.5 if sex == 'M' else 1.0), 4)
    if sex == 'F':   # mannequin chest: no nipple points
        for side in (1, -1):   # round off what sticks out: a ball about the point of each breast
            near = np.where((v[:, 0] * side > 30) & (np.abs(v[:, 2] - S['chest']['z']) < 90) & (aw < 0.5))[0]
            tip = v[near[np.argmin(v[near, 1])]]
            ball = np.clip(2 * (1 - np.linalg.norm(v - tip, axis=1) / 75), 0, 1) * (aw < 0.5)
            v = relax(v, ball, 60)
    v = conform(v, w_l, w_r, arms, body, y_shift, rounds=10)
    v = feet(v, jt, body, sex)

    # head and hands are plain: the template's own are pulled inside the egg and the mittens
    bv = v[:NB]
    free = (w_l + w_r) < 0.5
    z = bv[:, 2].copy()
    neck_z = S['neck']['z']
    st = [S[n] for n in ('neck_base', 'neck', 'jaw', 'head_wide', 'head_upper', 'head_top', 'crown')]
    zs = [q['z'] for q in st]
    zq = np.clip(z, zs[0], zs[-1])
    fr, bk, br = (model.pchip(zs, [q[k] for q in st], zq) for k in ('front', 'back', 'b'))
    shrink = 1 - 0.35 * smooth_step((z - neck_z + 8) / 20)
    t = smooth_step((z - neck_z + 30) / 25) * free * smooth_step((200 - np.abs(bv[:, 0])) / 80)
    cy = np.clip(bv[:, 1], -fr * shrink, bk * shrink)
    cx = np.clip(bv[:, 0], -br / 2 * shrink, br / 2 * shrink)
    bv[:, 0] += t * (cx - bv[:, 0])
    bv[:, 1] += t * (cy - bv[:, 1])
    bv[:, 2] = np.where(free, np.minimum(z, body['landmarks']['top'] - 6 * smooth_step((z - neck_z) / 100)), z)

    extras = [egg(body)]
    for arm, ww, wrist_s in ((arm_l, w_l, wr_l), (arm_r, w_r, wr_r)):
        s, u, y = arm.coords(bv)
        hand = (ww > 0.5) & (s > wrist_s - 5)
        extras.append(mitten(body, arm))
        extras.append(upper_arm(body, arm))
        k = smooth_step((s - wrist_s + 50) / 30) * (ww > 0.5)
        half_u = 0.35 * S['wrist']['b']
        half_y = 0.35 * S['wrist']['front'] * 2
        du = (np.clip(u, -half_u, half_u) - u) * k
        dy = (np.clip(y, -half_y / 2, half_y / 2) - y) * k
        ds = (np.minimum(s, wrist_s + 55) - s) * k
        bv += np.outer(du, arm.n) + np.outer(dy, (0, 1, 0)) + np.outer(ds, arm.a)

    with open(os.path.join(out, 'body.json'), 'w', encoding='utf-8') as fh:
        json.dump(model.rounded(body), fh, indent=1, default=float)
    # spots the Blender step smooths a little more: the base of the throat, and the chest tips of the female body
    soft = [(0.0, -S['neck']['front'], S['neck']['z'] - 18, 55.0)]
    if sex == 'F':
        for side in (1, -1):
            near = np.where((bv[:, 0] * side > 30) & (np.abs(bv[:, 2] - S['chest']['z']) < 90) & (w_l + w_r < 0.5))[0]
            soft.append(tuple(bv[near[np.argmin(bv[near, 1])]]) + (65.0,))
    data = dict(soft=np.array(soft), joint=np.array([[j['x'], j['y'], j['z']] for j in body['joints'] if j['name'].startswith('shoulder')]), v=bv.astype(np.float32), q=geo.Q, tri=geo.TRI, w_arm_l=w_l.astype(np.float32), w_arm_r=w_r.astype(np.float32))
    for i, (ev, et) in enumerate(extras):
        data['ev%d' % i] = ev.astype(np.float32)
        data['et%d' % i] = et
    np.savez_compressed(os.path.join(out, 'parts.npz'), **data)
    print('  wrote', os.path.relpath(out, HERE))


if __name__ == '__main__':
    for short in sys.argv[1:] or list(BODIES):
        make(short)
