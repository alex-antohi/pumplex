# generator/gen_body.py: STEPS 4-5. sections -> rows -> filled cells per part (1 px = 1 cube) -> closed quad meshes (npz) + skeleton json + shape_report. numpy only.
# frame: X right (L = -X), Y back (face -Y), Z up, px. Row k covers Z from -(k+1) to -k (centre -(k+0.5)); cell column ix covers x from ix + X0 to ix + X0 + 1; cell iy covers y from iy + Y0.
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sections as SE
HERE = SE.HERE; ENG = os.path.join(HERE, '..', '..', 'engine', 'skeletons')
X0, Y0 = -64, -32; NX, NY, NZ = 128, 64, 144; NEXP = 2.6
PARTS = ['chest', 'belly', 'pelvis', 'upper_arm_L', 'upper_arm_R', 'fore_L', 'fore_R', 'hand_L', 'hand_R', 'thigh_L', 'thigh_R', 'shin_L', 'shin_R', 'shoe_L', 'shoe_R']
SKIN, SHIRT, SHORTS, SHOE, SOLE = 0, 1, 2, 3, 4
def pchip(x, y, xq):
    """monotone cubic (Fritsch-Carlson); x strictly increasing"""
    x = np.asarray(x, float); y = np.asarray(y, float); h = np.diff(x); d = np.diff(y) / h; n = len(x); m = np.zeros(n)
    for i in range(1, n - 1):
        if d[i - 1] * d[i] > 0: w1 = 2 * h[i] + h[i - 1]; w2 = h[i] + 2 * h[i - 1]; m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
    def end(h0, h1, d0, d1):
        v = ((2 * h0 + h1) * d0 - h0 * d1) / (h0 + h1)
        if v * d0 <= 0: return 0.0
        if d0 * d1 <= 0 and abs(v) > 3 * abs(d0): return 3 * d0
        return v
    m[0] = end(h[0], h[1], d[0], d[1]) if n > 2 else d[0]; m[-1] = end(h[-1], h[-2], d[-1], d[-2]) if n > 2 else d[-1]
    q = np.asarray(xq, float); i = np.clip(np.searchsorted(x, q) - 1, 0, n - 2); t = (q - x[i]) / h[i]
    h00 = 2 * t ** 3 - 3 * t ** 2 + 1; h10 = t ** 3 - 2 * t ** 2 + t; h01 = -2 * t ** 3 + 3 * t ** 2; h11 = t ** 3 - t ** 2
    return h00 * y[i] + h10 * h[i] * m[i] + h01 * y[i + 1] + h11 * h[i] * m[i + 1]
_t = np.linspace(0, 1, 4001)[:-1] + 0.5 / 4000; _w = (1 - _t ** NEXP) ** (1 / NEXP); KAPPA = float((_t * _w).sum() / _w.sum())     # centroid of a half superellipse = KAPPA x its reach
def rowZ(k): return -(k + 0.5)
class Grid:
    def __init__(s): s.lab = np.zeros((NX, NY, NZ), np.int8); s.col = np.zeros((NX, NY, NZ), np.uint8)
    def fill(s, k, cx, hw, ay, Fc, Bc, part, colour, n=NEXP, overwrite=True, centre=False):
        """one row: centre column cx (integer cell edge), half width hw cells, axis y ay (integer), front reach Fc, back reach Bc (cells)"""
        if k < 0 or k >= NZ: return
        xs = np.arange(NX) + X0 + 0.5 - cx; ys = np.arange(NY) + Y0 + 0.5 - ay
        u = np.where(ys < 0, -ys / max(Fc, 1e-6), ys / max(Bc, 1e-6))
        m = (np.abs(xs / hw)[:, None] ** n + np.abs(u)[None, :] ** n) <= 1.0
        if centre:      # whole-cell shift that brings the row's own centroid onto the body line (stagger <= 1 px by construction)
            cen = (m.sum(0) * (np.arange(NY) + Y0 + 0.5)).sum() / m.sum(); ay = ay - int(round(cen))
            ys = np.arange(NY) + Y0 + 0.5 - ay; u = np.where(ys < 0, -ys / max(Fc, 1e-6), ys / max(Bc, 1e-6)); m = (np.abs(xs / hw)[:, None] ** n + np.abs(u)[None, :] ** n) <= 1.0
        sel = m if overwrite else m & (s.lab[:, :, k] == 0)
        s.lab[:, :, k][sel] = part; s.col[:, :, k][sel] = colour
def chain_rows(sec, names, cx_fn, zlo=None, zhi=None, kind='trunk'):
    """yield (k, cx, hw, ay, Fc, Bc) for the rows between the lowest and highest section of the chain (centre Z inside)"""
    S = sorted((sec[n]['Z'], n) for n in names); Z = np.array([z for z, _ in S]); nm = [n for _, n in S]
    for i in range(1, len(Z)):
        if Z[i] - Z[i - 1] < 1.5: Z[i] = Z[i - 1] + 1.5
    b = np.array([sec[n]['b'] for n in nm]); d = np.array([sec[n]['d'] for n in nm]); sh = np.array([sec[n]['share'] for n in nm])
    F = sh * d; B = (1 - sh) * d; cy = KAPPA * (F - B) if kind == 'trunk' else np.zeros(len(nm))
    lo = Z[0] if zlo is None else max(Z[0], zlo); hi = Z[-1] if zhi is None else min(Z[-1], zhi)
    for k in range(int(math.floor(-hi - 0.5)) - 1, int(math.ceil(-lo - 0.5)) + 2):
        z = rowZ(k)
        if z > hi + 1e-9 or z < lo - 1e-9: continue
        bq, Fq, Bq, cq = (float(pchip(Z, v, z)) for v in (b, F, B, cy))
        yield k, z, max(1, int(round(bq / 2))), int(round(cq)), max(1, int(round(Fq))), max(1, int(round(Bq)))
def build(sex, f, m, style=None, steps=None):
    S = SE.clamp_min(SE.sections(sex, f, m, style, steps)); sec = S['sec']; st = S['style']
    G = Grid(); info = {}
    # --- landmarks / joints (today's rules: belt = waist height, chest joint 10.5 above, shoulder joint 2 under the shoulder section, hip joint 1.5 under the crotch)
    zb = sec['waist']['Z']; zc = zb + 10.5; zs = sec['shoulder']['Z'] - 2.0; zh = sec['thigh_high']['Z'] - 1.5; zk = sec['knee']['Z']; za = sec['ankle']['Z']
    # --- legs: centre line x
    thb = sec['thigh_high']['b']; hipx = int(round(min(max(sec['hips']['b'] / 2 - thb / 2, thb / 2 + 0.5), thb / 2 + 1)))
    kneex = int(round(hipx * 1.0636 - (1.3 if sex == 'F' else 0))); ankx = int(round(0.963 * hipx))
    legZ = [sec['thigh_high']['Z'], zk, za]; legX = [hipx, kneex, ankx]
    def legx(z): return int(round(np.interp(-z, [-q for q in legZ], legX)))
    ztop_leg = sec['hips']['Z']
    sec_leg = {k: dict(sec[k]) for k in SE.LEGS}; sec_leg['thigh_top'] = dict(sec['thigh_high'], Z=ztop_leg)
    # --- trunk
    cols_trunk = lambda z: SKIN if z > zs + 1.5 else (SHIRT if z >= zb else SHORTS)
    sec_tr = {k: dict(sec[k]) for k in SE.TRUNK}
    sec_tr['crotch'] = dict(sec['hips'], Z=sec['thigh_high']['Z'] - 0.5, b=min(sec['hips']['b'], 2 * (hipx + thb / 2)), d=sec['hips']['d'] * 0.9, share=0.5)
    for k, z, hw, ay, Fc, Bc in chain_rows(sec_tr, ['crotch'] + SE.TRUNK, None):
        part = 1 if z >= zc else (2 if z >= zb else 3)          # chest / belly / pelvis
        G.fill(k, 0, hw, 0, Fc, Bc, part, cols_trunk(z), centre=True)
    # --- legs (both sides). thigh_top row above the hip joint belongs to the pelvis
    for sg, nm in ((-1, 'L'), (1, 'R')):
        for k, z, hw, ay, Fc, Bc in chain_rows(sec_leg, ['thigh_top'] + SE.LEGS, None, kind='leg'):
            part = 3 if z >= zh else (10 + (nm == 'R') if z >= zk else 12 + (nm == 'R'))
            part = 3 if z >= zh else (10 + (nm == 'R') if z >= zk else 12 + (nm == 'R'))
            G.fill(k, sg * legx(z), hw, 0, Fc, Bc, part, SHORTS if z >= zh and z < zb else SKIN)
    # (part ids: 1 chest 2 belly 3 pelvis 4/5 upper arm L/R 6/7 fore 8/9 hand 10/11 thigh 12/13 shin 14/15 shoe)
    # --- shoes: 29 x 21 px, same on all bodies; top merges into the ankle section
    ab, ad = sec['ankle']['b'], sec['ankle']['d']; wsh = max(int(round(ab * 1.25 + 4)), 12); Hs = 21; zsole = st['floor']
    for sg, nm in ((-1, 'L'), (1, 'R')):
        for j in range(Hs):
            k = int(-zsole - 1 - j); t = j / (Hs - 1); s_ = max(0.0, (t - 0.38) / 0.62); s_ = s_ * s_ * (3 - 2 * s_)
            back = 9 + (ad / 2 + 1 - 9) * s_; front = -20 + (-(ad / 2 + 1) + 20) * s_ + (2.5 * (1 - min(1, j / 3.0)) if j < 3 else 0)
            hwx = max(2, int(round((wsh / 2) * (1 - s_) + (ab / 2 + 0.5) * s_)))
            L = (back - front) / 2; yc = (back + front) / 2
            G.fill(k, sg * ankx, hwx, int(round(yc)), max(1, int(round(L))), max(1, int(round(L))), 14 + (nm == 'R'), SOLE if j == 2 else (5 if j < 2 else SHOE))
    # --- arms
    dz = sec['deltoid']['b']; chest_half = max(sec['chest']['b'], sec['rib10']['b']) / 2
    jx = int(round(sec['shoulder']['b'] / 2 - 0.5)); armx = jx
    sec_arm = {k: dict(sec[k]) for k in SE.ARM}
    wr = sec['wrist']; sec_arm['cap'] = dict(sec['deltoid'], Z=zs + 3.0, b=sec['deltoid']['b'] * 0.8, d=sec['deltoid']['d'] * 0.8, share=0.5)
    sec_arm['hand'] = dict(wr, Z=wr['Z'] - 3.5, b=max(7.0, wr['b'] * 1.35), d=max(7.0, wr['d'] * 1.9), share=0.5)
    sec_arm['tip'] = dict(wr, Z=wr['Z'] - 9.0, b=max(5.0, wr['b'] * 1.0), d=max(6.0, wr['d'] * 1.3), share=0.5)
    ze, zw = sec['elbow']['Z'], wr['Z']
    for sg, nm in ((-1, 'L'), (1, 'R')):
        for k, z, hw, ay, Fc, Bc in chain_rows(sec_arm, ['cap'] + SE.ARM + ['hand', 'tip'], None, kind='leg'):
            part = (4 if z >= ze else (6 if z >= zw else 8)) + (nm == 'R')
            G.fill(k, sg * armx, hw, 0, Fc, Bc, part, SKIN, overwrite=False)
    # joints (rest, today's format)
    J = {'pelvis': [0, 0, zh], 'j_belt': [0, 0, zb], 'j_chest': [0, 0, zc], 'neck': [0, 0.5, st['neck_z']], 'arms_root': [0, 0, zs - 0.5]}
    for sg, nm in ((-1, 'L'), (1, 'R')):
        J.update({'shoulder_' + nm: [sg * jx, 0, zs], 'elbow_' + nm: [sg * jx, 0, ze], 'wrist_' + nm: [sg * jx, 0, zw], 'hip_' + nm: [sg * hipx, 0, zh],
                  'knee_' + nm: [sg * kneex, 0, zk], 'ankle_' + nm: [sg * ankx, 0, za], 'scapula_' + nm: [sg * jx, 0, zs], 'forearm_twist_' + nm: [sg * jx, 0, ze]})
    return dict(S=S, G=G, J=J, hipx=hipx, kneex=kneex, ankx=ankx, jx=jx, wsh=wsh, zb=zb, zc=zc, zs=zs, zh=zh, zk=zk, za=za, sex=sex, f=f, m=m)
def part_masks(B):
    """part id -> boolean mask, plus balls (shared voxels at the joints, added to the CHILD part): returns dict name -> (own mask, ball mask)"""
    lab = B['G'].lab; J = B['J']; sec = B['S']['sec']; names = {1: 'chest', 2: 'belly', 3: 'pelvis', 4: 'upper_arm_L', 5: 'upper_arm_R', 6: 'fore_L', 7: 'fore_R', 8: 'hand_L', 9: 'hand_R', 10: 'thigh_L', 11: 'thigh_R', 12: 'shin_L', 13: 'shin_R', 14: 'shoe_L', 15: 'shoe_R'}
    own = {n: lab == i for i, n in names.items()}
    # the shoe wins where it overlaps the shin rows: already (filled later, overwrite). Balls: sphere at the joint, voxels of the PARENT that lie inside
    gx = (np.arange(NX) + X0 + 0.5)[:, None, None]; gy = (np.arange(NY) + Y0 + 0.5)[None, :, None]; gz = -(np.arange(NZ) + 0.5)[None, None, :]
    def sphere(p, r): return (gx - p[0]) ** 2 + (gy - p[1]) ** 2 + (gz - p[2]) ** 2 <= r * r
    rj = lambda a, b: 0.5 * min(sec[a]['b'], sec[a]['d'], sec[b]['b'], sec[b]['d'])
    spec = [('belly', 'pelvis', J['j_belt'], rj('waist', 'waist') * 0.9), ('chest', 'belly', J['j_chest'], rj('rib10', 'rib10') * 0.9)]
    for nm in 'LR':
        spec += [('upper_arm_' + nm, 'chest', J['shoulder_' + nm], rj('deltoid', 'deltoid')), ('fore_' + nm, 'upper_arm_' + nm, J['elbow_' + nm], rj('elbow', 'elbow')),
                 ('hand_' + nm, 'fore_' + nm, J['wrist_' + nm], rj('wrist', 'wrist')), ('thigh_' + nm, 'pelvis', J['hip_' + nm], rj('thigh_high', 'thigh_high')),
                 ('shin_' + nm, 'thigh_' + nm, J['knee_' + nm], rj('knee', 'knee')), ('shoe_' + nm, 'shin_' + nm, J['ankle_' + nm], rj('ankle', 'ankle'))]
    balls = {n: np.zeros_like(own['chest']) for n in own}
    for child, parent, p, r in spec: balls[child] |= sphere(p, r) & own[parent] & ~own[child]
    return own, balls
# ---------------------------------------------------------------- meshes
DIRS = [(0, 1), (0, -1), (1, 1), (1, -1), (2, 1), (2, -1)]
def mesh(vox, colcode):
    """filled cells -> (verts int32 (n,3) in lattice coords, quads (m,4), face colour code (m,)); outward winding. lattice = (ix, iy, iz); iz grows downward"""
    V = {}; Q = []; C = []
    idx = np.argwhere(vox)
    for a, s in DIRS:
        nb = idx.copy(); nb[:, a] += s; inb = (nb[:, a] >= 0) & (nb[:, a] < vox.shape[a])
        ok = np.ones(len(idx), bool); ok[inb] = ~vox[tuple(nb[inb].T)]
        for c in idx[ok]:
            u, v = (a + 1) % 3, (a + 2) % 3; p0 = np.array(c, int); 
            if s > 0: p0[a] += 1
            e1 = np.zeros(3, int); e1[u] = 1; e2 = np.zeros(3, int); e2[v] = 1
            q = [p0, p0 + e1, p0 + e1 + e2, p0 + e2]
            if s < 0: q = q[::-1]
            Q.append([V.setdefault(tuple(x), len(V)) for x in q]); C.append(colcode[tuple(c)])
    verts = np.array(sorted(V, key=V.get), np.int32).reshape(-1, 3)
    return verts, np.array(Q, np.int32).reshape(-1, 4), np.array(C, np.uint8)
def to_world(verts):
    """lattice (ix, iy, iz) -> world (x, y, z): x = ix + X0, y = iy + Y0, z = -iz   (axis cyc orientation of the lattice is left handed in z, so the quads must be flipped: done in the writer)"""
    return np.stack([verts[:, 0] + X0, verts[:, 1] + Y0, -verts[:, 2]], 1).astype(np.float32)
def normal_field(occ, sigma=2.2):
    """gaussian-blurred occupancy of the whole body; the smooth surface normal at a lattice corner = -gradient (as light_render.NormalField, vectorised)"""
    r = int(math.ceil(3 * sigma)); k = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2); k /= k.sum(); A = occ.astype(np.float32)
    for ax in range(3):
        P = np.pad(A, [(r, r) if a == ax else (0, 0) for a in range(3)]); out = np.zeros_like(A); n = A.shape[ax]
        for i, w in enumerate(k): out += w * np.take(P, np.arange(i, i + n), axis=ax)
        A = out
    return np.gradient(A)
def vertex_normals(grad, verts):
    """verts: lattice corners (n,3) -> world normals (n,3) (None-> zeros where the field is flat)"""
    n = np.zeros((len(verts), 3), np.float32)
    for dx in (-1, 0):
        for dy in (-1, 0):
            for dz in (-1, 0):
                i = np.clip(verts + np.array([dx, dy, dz]), 0, np.array([NX, NY, NZ]) - 1)
                for a in range(3): n[:, a] += grad[a][i[:, 0], i[:, 1], i[:, 2]]
    n = -n; n[:, 2] *= -1                     # lattice iz grows downward
    l = np.linalg.norm(n, axis=1, keepdims=True); return np.where(l > 1e-7, n / np.maximum(l, 1e-9), 0).astype(np.float32)
def odd_edges(quads):
    from collections import Counter
    c = Counter()
    for q in quads:
        for i in range(4): a, b = int(q[i]), int(q[(i + 1) % 4]); c[(min(a, b), max(a, b))] += 1
    return sum(1 for v in c.values() if v % 2)
# ---------------------------------------------------------------- finish: skeleton, balance, report, files
def box_of(mask):
    i = np.argwhere(mask)
    if not len(i): return None
    lo, hi = i.min(0), i.max(0) + 1
    return dict(x=[int(lo[0] + X0), int(hi[0] + X0)], y=[int(lo[1] + Y0), int(hi[1] + Y0)], z=[int(-hi[2]), int(-lo[2])])
def dilate(m):
    o = m.copy()
    for a in range(3):
        for s in (-1, 1): o |= np.roll(m, s, axis=a)
    for a, b in ((0, 1), (0, 2), (1, 2)):
        for s in (-1, 1):
            for t in (-1, 1): o |= np.roll(np.roll(m, s, axis=a), t, axis=b)
    return o
def rest_abduction(B, own):
    """smallest arm abduction (deg, 0.5 steps) at which no arm cell below the shoulder cap lies in or touches the body (legs, trunk) -- Round 2 R9"""
    J = B['J']; sec = B['S']['sec']; rest = np.zeros((NX, NY, NZ), bool)
    for n in ('chest', 'belly', 'pelvis', 'thigh_L', 'thigh_R', 'shin_L', 'shin_R', 'shoe_L', 'shoe_R'): rest |= own[n]
    rest = dilate(rest); rcap = 0.5 * sec['deltoid']['b'] + 2
    arm = np.zeros_like(rest)
    for n in ('upper_arm_L', 'fore_L', 'hand_L'): arm |= own[n]
    idx = np.argwhere(arm); pos = np.stack([idx[:, 0] + X0 + 0.5, idx[:, 1] + Y0 + 0.5, -(idx[:, 2] + 0.5)], 1); sh = np.array(J['shoulder_L'], float)
    pos = pos[pos[:, 2] < sh[2] - rcap]
    for a2 in range(0, 91):
        th = math.radians(a2 * 0.5); p = pos - sh; x = p[:, 0] * math.cos(th) + p[:, 2] * math.sin(th); z = -p[:, 0] * math.sin(th) + p[:, 2] * math.cos(th)
        q = np.stack([x + sh[0], p[:, 1] + sh[1], z + sh[2]], 1); ix = np.floor(q[:, 0] - X0).astype(int); iy = np.floor(q[:, 1] - Y0).astype(int); iz = np.floor(-q[:, 2]).astype(int)
        ok = (ix >= 0) & (ix < NX) & (iy >= 0) & (iy < NY) & (iz >= 0) & (iz < NZ)
        if not rest[ix[ok], iy[ok], iz[ok]].any(): return a2 * 0.5
    return 45.0
def finish(B, out_root, write=True):
    """-> report dict. writes <out_root>/<Body>/parts/*.npz, shape_report.json and out/skeletons/<Body>.json"""
    sex, f, m = B['sex'], B['f'], B['m']; body = '%s%d%d' % (sex, f, m); G = B['G']; J = B['J']; sec = B['S']['sec']; st = B['S']['style']
    own, balls = part_masks(B)
    tod = json.load(open(os.path.join(ENG, body + '.json')))          # today's skeleton: only the head part (art) and head_top are taken from it
    head = tod['parts']['head']; htop = tod['landmarks']['head_top']
    vox = {n: int(own[n].sum()) for n in own}; total = sum(vox.values()) + head['voxels']
    cen = {n: np.argwhere(own[n]).mean(0) + np.array([X0 + 0.5, Y0 + 0.5, 0.0]) for n in own if vox[n]}
    com = sum(vox[n] * np.array([cen[n][0], cen[n][1], -(cen[n][2] + 0.5)]) for n in cen)
    hb = head['box']; hc = np.array([sum(hb['x']) / 2, sum(hb['y']) / 2, sum(hb['z']) / 2]); com = (com + head['voxels'] * hc) / total
    ank = np.array([0.0, 0.0, J['ankle_L'][2]]); h = com[2] - ank[2]; fwd0 = -(com[1] - 0.0)           # forward = -Y
    ang0 = math.degrees(math.atan2(fwd0, h)); lean = 3.0 - ang0           # rest lean (deg, forward about the ankle line) that puts the centre of mass 3.0 deg ahead of the ankle
    # stagger of the trunk row centres (rows above the leg tops)
    tr = np.isin(G.lab, (1, 2, 3)); ztop = sec['hips']['Z']; st_rows = []
    for k in range(NZ):
        if rowZ(k) > ztop + 0.5 and rowZ(k) < sec['neck']['Z'] - 1 and tr[:, :, k].any():
            c = np.argwhere(tr[:, :, k]); st_rows.append(c[:, 1].mean() + Y0 + 0.5)
    stagger = float(max(st_rows) - min(st_rows)) if st_rows else 0.0
    allv = G.lab > 0; yy = np.argwhere(allv)[:, 1] + Y0
    rear, front = float(yy.max() + 1), float(yy.min())
    abd = rest_abduction(B, own)
    rep = dict(body=body, generator='pilot/generator/gen_body.py', frame='X right, Y back (face -Y), Z up, px', parts={}, rest_abduction_deg=abd, leg_centre_x_L=-B['hipx'], skeleton_knee_x=-B['kneex'], skeleton_ankle_x=-B['ankx'],
               balance=dict(com=[round(float(x), 2) for x in com], upright_com_angle_deg=round(ang0, 2), rest_lean_deg=round(lean, 2), com_angle_after_lean_deg=3.0, trunk_stagger_px=round(stagger, 2), rear_point_y=rear, front_point_y=front,
                            heel_y=9.0, toe_y=-20.0), toe=[-20.5], total_voxels=int(total))
    meshes = {}; odd = {}; grad = normal_field(G.lab > 0)
    for n in own:
        full = own[n] | balls[n]
        if not full.any(): continue
        v, q, c = mesh(full, G.col); odd[n] = odd_edges(q); meshes[n] = (v, q, c)
        rep['parts'][n] = dict(box=box_of(own[n]), voxels=vox[n], mass_share=round(vox[n] / total, 5), ball_voxels=int(balls[n].sum()), odd_edges=odd[n])
    rep['odd_edges_total'] = int(sum(odd.values())); rep['sex'] = sex; rep['fat'] = f; rep['muscle'] = m
    # skeleton json in today's format
    A = lambda n: np.array(J[n], float); dist = lambda a, b: round(float(np.linalg.norm(A(a) - A(b))), 4)
    sk = dict(id=body, sex=sex, fat=f, muscle=m, cell=[f, m], source='pilot/generator/gen_body.py (data-driven generator; head from the art, taken from engine/skeletons/%s.json)' % body,
              frame='X right (L = -X), Y back (face -Y), Z up, art px; same as engine/skeletons', joints={k: [round(float(x), 4) for x in v] for k, v in J.items()},
              landmarks={'toe_L': [-B['ankx'], -20.5, -141], 'toe_R': [B['ankx'], -20.5, -141], 'fingertip_L': [-B['jx'], 0, round(sec['wrist']['Z'] - 9, 2)], 'fingertip_R': [B['jx'], 0, round(sec['wrist']['Z'] - 9, 2)], 'head_top': htop},
              bones={'spine_belt': dict(frm='pelvis', to='j_belt', length=dist('pelvis', 'j_belt')), 'spine_chest': dict(frm='j_belt', to='j_chest', length=dist('j_belt', 'j_chest')), 'neck': dict(frm='j_chest', to='neck', length=dist('j_chest', 'neck'))},
              parts={}, total_voxels=int(total), com=[round(float(x), 2) for x in com], metrics={}, rules_used={}, flags=[])
    for b_, v_ in list(sk['bones'].items()): v_['from'] = v_.pop('frm')
    sk['bones']['head'] = {'from': 'neck', 'to': 'head_top', 'length': round(abs(htop[2] - J['neck'][2]), 4)}
    for nm, sg in (('L', 1), ('R', 1)):
        for b_, a_, c_ in (('pelvis_half', 'pelvis', 'hip'), ('clavicle', 'j_chest', 'scapula'), ('upper_arm', 'shoulder', 'elbow'), ('forearm', 'elbow', 'wrist'), ('thigh', 'hip', 'knee'), ('shin', 'knee', 'ankle')):
            fa = a_ if a_ in ('pelvis', 'j_chest') else a_ + '_' + nm; sk['bones'][b_ + '_' + nm] = {'from': fa, 'to': c_ + '_' + nm, 'length': dist(fa, c_ + '_' + nm)}
        sk['bones']['hand_' + nm] = {'from': 'wrist_' + nm, 'to': 'fingertip_' + nm, 'length': 9}; sk['bones']['foot_' + nm] = {'from': 'ankle_' + nm, 'to': 'toe_' + nm, 'length': 27}
    sk['joints']['_'] = None; del sk['joints']['_']
    def side(nm, key): return rep['parts'][nm]
    sk['parts']['head'] = dict(box=head['box'], voxels=head['voxels'], voxel_source='today (art head, engine/skeletons)', sides=1)
    for key, nm, sides in (('chest', 'chest', 1), ('belly', 'belly', 1), ('pelvis', 'pelvis', 1), ('upper_arm', 'upper_arm_L', 2), ('forearm', 'fore_L', 2), ('hand', 'hand_L', 2), ('thigh', 'thigh_L', 2), ('shin', 'shin_L', 2), ('shoe', 'shoe_L', 2)):
        r = rep['parts'][nm]; sk['parts'][key] = dict(box=r['box'], voxels=r['voxels'], voxel_source='measured (generated voxels)', sides=sides, mesh_box=r['box'])
    sk['parts']['shoulder_cap'] = dict(box=rep['parts']['upper_arm_L']['box'], voxels=rep['parts']['upper_arm_L']['ball_voxels'], voxel_source='measured (ball)', sides=2, mesh_box=rep['parts']['upper_arm_L']['box'], note='ball shared with upper_arm: not counted in the total')
    sk['metrics'] = dict(height=int(-htop[2] * 0 + (142 + htop[2])), head_px=25, head_w=tod['metrics'].get('head_w', 30), shoulder_joint_width=2 * B['jx'], upper_arm=dist('shoulder_L', 'elbow_L'), forearm=dist('elbow_L', 'wrist_L'), hand=9,
                         hip_to_hip=2 * B['hipx'], thigh=dist('hip_L', 'knee_L'), shin=dist('knee_L', 'ankle_L'), foot=27, arm_reach=round(dist('shoulder_L', 'wrist_L') + 9, 2), arm_to_wrist=dist('shoulder_L', 'wrist_L'),
                         torso_chest_rows=int(round(J['j_chest'][2] - J['neck'][2]) * -1), torso_belly_rows=int(round(J['j_belt'][2] - J['j_chest'][2]) * -1), cut_row=tod['metrics'].get('cut_row'), chest_width=int(round(sec['chest']['b'])))
    sk['rules_used'] = dict(generator='gen_body.py: 18 ANSUR II sections (KB %.2f, KD %.2f, heights %s, fat steps %s), superellipse rows n 2.6, monotone cubic between sections' % (st['KB'], st['KD'], st['heights'], st['fat']), cut_row_torso_local=tod['metrics'].get('cut_row'))
    sk['rest_pose'] = dict(ankle_lean_deg=round(lean, 3), rest_abduction_deg=abd, note='mesh rows are upright; lean = forward rotation about the ankle that puts the centre of mass 3.0 deg ahead of the ankle')
    rep['skeleton_total_voxels'] = sk['total_voxels']
    if write:
        d = os.path.join(out_root, body); os.makedirs(os.path.join(d, 'parts'), exist_ok=True); os.makedirs(os.path.join(out_root, 'skeletons'), exist_ok=True)
        for n, (v, q, c) in meshes.items(): np.savez_compressed(os.path.join(d, 'parts', n + '.npz'), v=to_world(v), q=q[:, ::-1], c=c, n=vertex_normals(grad, v))
        json.dump(rep, open(os.path.join(d, 'shape_report.json'), 'w'), indent=1); json.dump(sk, open(os.path.join(out_root, 'skeletons', body + '.json'), 'w'), indent=1)
        json.dump(dict(joints=sk['joints'], sections={k: v for k, v in sec.items()}), open(os.path.join(d, 'sections.json'), 'w'), indent=1)
    return rep, sk, meshes
if __name__ == '__main__':
    import time
    bodies = sys.argv[1].split(',') if len(sys.argv) > 1 else ['M04']
    t0 = time.time()
    for b in bodies:
        t = time.time(); B = build(b[0], int(b[1]), int(b[2])); rep, sk, _ = finish(B, os.path.join(HERE, 'out'))
        print(b, 'voxels', rep['total_voxels'], 'odd edges', rep['odd_edges_total'], 'abduction', rep['rest_abduction_deg'], 'balance', rep['balance'], '%.1f s' % (time.time() - t))
    print('total %.1f s' % (time.time() - t0))
