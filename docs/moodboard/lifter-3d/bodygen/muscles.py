# bodygen/muscles.py: option B. Anatomical muscle primitives (rotated ellipsoids) on the slice trunk. Used by fuse.py --muscles only (params.json "muscle").
# Left side (+x) only; the grid is x >= 0, a primitive is evaluated at x and -x and joined with a plain min (sternum groove, gluteal cleft).
# ellipsoid SDF: q = R^T (p - c), k0 = |q / r|, k1 = |q / r^2|, d = k0 (k0 - 1) / k1.
# core shrink (per primitive, local): tube + shrink * t * clip(1 - |q / (shrink_reach r)|, 0, 1). Placement: the peak of a primitive sits t proud of the shrunk core.
import math
import numpy as np
from scipy.interpolate import RegularGridInterpolator
import model as Mo

PM = Mo.P['muscle']

def smoothstep(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3 - 2 * x)

def rot_y(deg):
    """columns = local x, y, z in world: x tilts up by deg about the y axis"""
    a = math.radians(deg)
    return np.array([[math.cos(a), 0, -math.sin(a)], [0, 1, 0], [math.sin(a), 0, math.cos(a)]])

def frame(ex, ez):
    """rotation with local x = ex, local z = ez (both in the x-z plane), local y = world y"""
    ex = np.asarray(ex, float) / np.linalg.norm(ex); ez = np.asarray(ez, float) / np.linalg.norm(ez)
    return np.column_stack((ex, [0, 1, 0], ez))

def silhouette_radius(R, r, axes):
    """smallest radius of curvature c^2 / a of the projection of the ellipsoid on the plane of two world axes"""
    M = R @ np.diag(np.asarray(r) ** 2) @ R.T
    lam = np.linalg.eigvalsh(M[np.ix_(axes, axes)])
    return float(lam[0] / math.sqrt(lam[1]))

class Rig:
    def __init__(self, body, X, Y, Z, f, log=print):
        self.body, self.X, self.Y, self.Z, self.f, self.log = body, X, Y, Z, f, log
        self.S = {s['name']: s for s in body['sections']}
        self.J = {j['name']: j for j in body['joints']}
        self.L = body['landmarks']
        d = body['derived']; sex = body['inputs']['sex']; St = Mo.P['steps']
        ff, bf = St['ffmi'][sex], St['bf'][sex]
        self.mu = (d['FFMI'] - ff[0]) / (ff[4] - ff[0])
        self.fat = max((d['BF'] - bf[0]) / (bf[4] - bf[0]), 0.0)
        self.tk = (PM['t_base'] + PM['t_mu'] * min(self.mu, 1) + PM['t_mu_over'] * max(self.mu - 1, 0)) * d['H_eff'] / 1700
        self.kk = 1 + PM['k_fat_gain'] * self.fat
        self.sex = sex
        tr = sorted((s for s in body['sections'] if s['chain'] == 'trunk' and s['z'] >= self.S['crotch']['z'] and s['z'] <= self.S['neck']['z']), key=lambda s: s['z'])
        self.tr = tr
        self.lg = sorted((s for s in body['sections'] if s['chain'] == 'leg'), key=lambda s: s['z'])
        self.zg = np.arange(0.0, 1800.0, 1.0)
        self._tables()
        self.interp = {}
        self.prims = []
        self.build()

    # ---- profiles
    def tprof(self, key, z, f=1.0):
        z = np.clip(np.asarray(z, float), self.tr[0]['z'], self.tr[-1]['z'])
        return Mo.pchip([s['z'] for s in self.tr], [s[key] * f for s in self.tr], z)

    def lprof(self, key, z):
        z = np.clip(np.asarray(z, float), self.lg[0]['z'], self.lg[-1]['z'])
        return Mo.pchip([s['z'] for s in self.lg], [s[key] for s in self.lg], z)

    def B(self, z): return self.tprof('b', z, 0.5)

    def _tables(self):
        """1 mm tables: buttock flatten offset (back) and neck-to-acromion collar offset (side), as functions of z"""
        zg, S = self.zg, self.S
        zt, zw = S['thigh_mid']['z'], S['waist']['z']
        env = np.zeros(len(zg))
        m = zg >= self.tr[0]['z']; env[m] = np.maximum(env[m], self.tprof('back', zg[m]))
        m = (zg >= self.lg[0]['z']) & (zg <= S['thigh_top']['z']); env[m] = np.maximum(env[m], self.lprof('back', zg[m]))
        line = S['thigh_mid']['back'] + (zg - zt) / (zw - zt) * (S['waist']['back'] - S['thigh_mid']['back'])
        self.off_back = np.where((zg >= zt) & (zg <= zw), PM['flatten'] * np.maximum(env - line, 0), 0.0)
        self.k_env = np.maximum(env, 1.0)
        zn, za = S['neck']['z'], self.L['acromion']
        bz = self.B(zg); bn, ba = self.B(zn), self.B(za)
        line = bn + (zg - zn) / (za - zn) * (ba - bn)
        self.off_side = np.where((zg >= za) & (zg <= zn), PM['flatten'] * np.maximum(bz - line, 0), 0.0)
        self.b_env = np.maximum(bz, 1.0)

    def flatten(self, chain, x, y, z):
        """additive offset (surface moves in) for trunk and legs, broadcastable arrays"""
        if not (chain == 'trunk' or chain.startswith('leg')): return 0.0
        k = np.interp(z, self.zg, self.k_env)
        a = np.interp(z, self.zg, self.off_back) * smoothstep((np.maximum(y, 0) / k - PM['flatten_w0']) / PM['flatten_w1'])
        if chain == 'trunk':
            b = np.interp(z, self.zg, self.b_env)
            a = a + np.interp(z, self.zg, self.off_side) * smoothstep((np.abs(x) / b - PM['collar_w0']) / PM['collar_w1'])
        return a

    # ---- tube lookup
    def tube(self, chain, pts):
        if chain not in self.interp:
            self.interp[chain] = RegularGridInterpolator((self.X, self.Y, self.Z), self.f[chain], bounds_error=False, fill_value=1000.0)
        p = pts.copy(); p[:, 0] = np.abs(p[:, 0]) if chain == 'trunk' else p[:, 0]
        return self.interp[chain](p)

    # ---- ellipsoids
    def k01(self, p, xs, ys, zs, mirror):
        c, R, r = p['c'], p['R'], p['r']
        dx = (-xs if mirror else xs) - c[0]; dy = ys - c[1]; dz = zs - c[2]
        q = [R[0, j] * dx + R[1, j] * dy + R[2, j] * dz for j in range(3)]
        k0 = np.sqrt(sum((q[j] / r[j]) ** 2 for j in range(3)))
        k1 = np.sqrt(sum((q[j] / r[j] ** 2) ** 2 for j in range(3)))
        return k0, k1

    def shrink_at(self, p, xs, ys, zs, mirror=False):
        k0, _ = self.k01(p, xs, ys, zs, mirror)
        return PM['shrink'] * p['t'] * np.clip(1 - k0 / PM['shrink_reach'], 0, 1)

    def hull(self, p, scale, add):
        """index slices of the grid cells within the bbox of the primitive and its mirror image"""
        e = np.sqrt(((p['R'] * p['r']) ** 2).sum(axis=1)) * scale + add; c = p['c']
        xl, xh = min(c[0] - e[0], -c[0] - e[0]), max(c[0] + e[0], -c[0] + e[0])
        out = []
        for C, lo, hi in ((self.X, xl, xh), (self.Y, c[1] - e[1], c[1] + e[1]), (self.Z, c[2] - e[2], c[2] + e[2])):
            i = np.where((C >= lo) & (C <= hi))[0]
            if not len(i): return None
            out.append(slice(i[0], i[-1] + 1))
        return tuple(out)

    def grids(self, h):
        return self.X[h[0]][:, None, None], self.Y[h[1]][None, :, None], self.Z[h[2]][None, None, :]

    def core(self, chain, pts, me):
        """tube + flatten + shrink of every primitive already placed (and `me`) at points (n x 3)"""
        v = self.tube(chain, pts) + self.flatten(chain, pts[:, 0], pts[:, 1], pts[:, 2])
        for p in self.prims + [me]:
            if 'c' in p and chain in p['shrink']:
                v = v + self.shrink_at(p, pts[:, 0], pts[:, 1], pts[:, 2])
        return v

    def place(self, p, chain, anchor, u):
        """centre so that the peak along u is p['t'] proud of the shrunk core; the ray starts at the anchor inside the tube"""
        u = np.asarray(u, float) / np.linalg.norm(u); anchor = np.asarray(anchor, float)
        s = np.arange(-100.0, PM['ray_max_mm'], 1.0); pts = anchor + s[:, None] * u
        c = anchor.copy()
        for _ in range(8):
            R, r = p['R'], p['r']
            Dr = r * (R.T @ u); off = R @ (r * Dr) / np.linalg.norm(Dr)
            p['c'] = c
            val = self.core(chain, pts, p)
            hit = np.where((val[:-1] < 0) & (val[1:] >= 0))[0]
            if not len(hit): raise RuntimeError('muscle %s: no core surface along the ray (anchor %s)' % (p['name'], anchor))
            i = hit[np.argmin(np.abs(s[hit]))]; s0 = s[i] + (-val[i]) / (val[i + 1] - val[i])
            peak = anchor + (s0 + p['t']) * u
            new = peak - off
            done = np.linalg.norm(new - c) < 0.05
            c = new
            if done: break
        p['c'] = c
        p['peak'] = peak

    def grow(self, p):
        """build-time check: silhouette radius c^2 / a of the projection in the front (x, z) and side (y, z) plane at least min_silhouette_radius_mm;
        a short semi-axis is grown (at most silhouette_grow_max x) until it holds. Returns the list of radii left under the limit."""
        lim = PM['min_silhouette_radius_mm']; r0 = np.array(p['r'], float); r = r0.copy()
        for _ in range(200):
            bad = [(silhouette_radius(p['R'], r, ax), ax) for ax in ([0, 2], [1, 2]) if silhouette_radius(p['R'], r, ax) < lim - 1e-9]
            if not bad: break
            j = int(np.argmin(r)) if bad[0][1] == [0, 2] else int(np.argmin(r))
            if r[j] >= PM['silhouette_grow_max'] * r0[j] - 1e-9: break
            r[j] = min(r[j] * 1.02, PM['silhouette_grow_max'] * r0[j])
        p['r'] = r
        return [round(silhouette_radius(p['R'], r, ax), 1) for ax in ([0, 2], [1, 2]) if silhouette_radius(p['R'], r, ax) < lim - 1e-9]

    def add(self, name, kind, R, r, t0, k0, anchor, u, chain, shrink, smin_to='tl', fixed_c=None):
        p = dict(name=name, kind=kind, R=np.asarray(R, float), r=np.asarray(r, float), t=t0 * self.tk, k=k0 * self.kk, shrink=shrink, smin_to=smin_to, chain=chain)
        under = self.grow(p)
        if fixed_c is not None: p['c'] = np.asarray(fixed_c, float); p['peak'] = p['c']
        else: self.place(p, chain, anchor, u)
        p['under'] = under
        self.prims.append(p)
        return p

    # ---- the primitive list
    def build(self):
        S, L, J, tk, t = self.S, self.L, self.J, self.tk, self.tk
        z_chest, z_rib, z_axl, z_acr, z_hips, z_waist = S['chest']['z'], S['rib10']['z'], S['axilla']['z'], L['acromion'], S['hips']['z'], S['waist']['z']
        # pec
        c = PM['pec']; B = float(self.B(z_chest)); zc = z_chest + c['z_above_chest']
        tt = c['t0'] * tk
        self.add('pec', 'pec', rot_y(c['roll_deg']), (c['rx_of_B'] * B, max(c['ry_of_t'] * tt, c['ry_min']), c['rz_of_span'] * (z_acr - z_rib)), c['t0'], c['k0'],
                 (c['x_of_B'] * B, 0, zc), (0, -1, 0), 'trunk', ['trunk'])
        # breast (F only)
        if self.sex == 'F':
            c = PM['breast']; B = float(self.B(z_chest))
            self.add('breast', 'breast', np.eye(3), (c['rx_of_B'] * B, c['ry_base'] + c['ry_of_f'] * self.fat, c['rz_of_B'] * B), c['t0'], c['k0'],
                     (c['x_of_B'] * B, 0, z_chest - c['z_below_chest']), (0, -1, 0), 'trunk', ['trunk'])
        # delt: on the arm axis (the arm turns out about the shoulder joint)
        c = PM['delt']; sh, el = J['shoulder_L'], J['elbow_L']; a = math.radians(self.body['rest_abduction_deg'])
        Lu = math.dist((sh['x'], sh['z']), (el['x'], el['z'])); ax = np.array([math.sin(a), 0, -math.cos(a)]); lat = np.array([math.cos(a), 0, math.sin(a)])
        dl = S['deltoid']; ctr = np.array([sh['x'], 0, sh['z']]) + c['along_of_upper'] * Lu * ax + (dl['cx'] - sh['x']) * lat
        tt = c['t0'] * tk
        self.add('delt', 'delt', frame(lat, ax * -1), (c['rx_of_deltoid_b'] * dl['b'] + c['rx_add_t'] * tt, c['ry_of_deltoid_d'] * (dl['front'] + dl['back']) + c['ry_add_t'] * tt, c['rz_of_upper'] * Lu),
                 c['t0'], c['k0'], None, None, 'arm_L', ['arm_L', 'arm_R'], smin_to='arm', fixed_c=ctr)
        # trap
        c = PM['trap']; zn, zb = S['neck']['z'], S['neck_base']['z']
        zA = zn - c['a_below_neck'] * (zn - zb); A = np.array([float(self.B(zA)), zA]); Bp = np.array([c['b_of_shoulder_x'] * sh['x'], z_acr])
        ab = Bp - A; Lab = float(np.linalg.norm(ab)); mid = (A + Bp) / 2
        ex = np.array([ab[0], 0, ab[1]]) / Lab; ez = np.array([-ex[2], 0, ex[0]])
        sd = S['shoulder']['front'] + S['shoulder']['back']; tt = c['t0'] * tk
        ym = c['y_of_K'] * float(self.tprof('back', mid[1]))
        self.add('trap', 'trap', frame(ex, ez), (c['r_along_of_ab'] * Lab, c['r_depth_of_shoulder'] * sd, c['r_thick_add'] + c['r_thick_t'] * tt), c['t0'], c['k0'],
                 (mid[0], ym, mid[1]), ez, 'trunk', ['trunk'])
        # lat
        c = PM['lat']; zc = z_rib + c['z_from_rib10'] * (z_axl - z_rib); B = float(self.B(zc)); K = float(self.tprof('back', zc)); tt = c['t0'] * tk
        a = math.radians(c['tilt_deg'])
        self.add('lat', 'lat', frame((math.cos(a), 0, -math.sin(a)), (math.sin(a), 0, math.cos(a))), (c['rx_of_B'] * B + tt, c['ry_of_K'] * K, c['rz_of_span'] * (z_axl - z_waist)),
                 c['t0'], c['k0'], (c['x_of_B'] * B, 0, zc), (0, 1, 0), 'trunk', ['trunk'])
        # glute: centre on the core surface, depth so that the peak reaches the hips back target
        c = PM['glute']; B = float(self.B(z_hips)); zc = z_hips + c['z_above_hips'] * (z_waist - z_hips); k_t = S['hips']['back']
        p = dict(name='glute', kind='glute', R=np.eye(3), r=np.array([c['rx_of_B'] * B, 60.0, c['rz_of_span'] * (z_waist - z_hips)]), t=c['t0'] * tk, k=c['k0'] * self.kk, shrink=['trunk', 'leg_L', 'leg_R'], smin_to='tl', chain='trunk')
        for _ in range(6):
            p['c'] = np.array([c['x_of_B'] * B, 0.0, zc])
            pts = np.array([c['x_of_B'] * B, 0.0, zc]) + np.arange(0.0, PM['ray_max_mm'], 1.0)[:, None] * np.array([0, 1.0, 0])
            val = self.core('trunk', pts, p); i = np.where((val[:-1] < 0) & (val[1:] >= 0))[0][0]
            ys = (-val[i]) / (val[i + 1] - val[i]) + i
            p['c'] = np.array([c['x_of_B'] * B, ys, zc]); p['r'][1] = max(k_t - ys, c['ry_min'])
        p['under'] = self.grow(p); p['peak'] = p['c'] + np.array([0, p['r'][1], 0])
        self.prims.append(p)
        # quad, calf
        c = PM['quad']; b = S['thigh_mid']['b']; zc = S['thigh_mid']['z'] + c['z_above_mid'] * (S['thigh_high']['z'] - S['thigh_mid']['z']); tt = c['t0'] * tk
        cx = float(self.lprof('cx', zc)) + c['x_of_b'] * b
        self.add('quad', 'quad', np.eye(3), (c['rx_of_b'] * b, c['ry_of_t'] * tt, c['rz_of_span'] * (S['thigh_high']['z'] - S['knee']['z'])), c['t0'], c['k0'],
                 (cx, 0, zc), (0, -1, 0), 'leg_L', ['leg_L', 'leg_R'])
        c = PM['calf']; zc = S['calf']['z']; b = S['calf']['b']; tt = c['t0'] * tk
        self.add('calf', 'calf', np.eye(3), (c['rx_of_b'] * b, c['ry_of_t'] * tt, c['rz_of_span'] * (S['knee']['z'] - S['ankle']['z'])), c['t0'], c['k0'],
                 (float(self.lprof('cx', zc)), 0, zc), (0, 1, 0), 'leg_L', ['leg_L', 'leg_R'])
        self.log('muscle scales: mu %.2f, fat %.2f, t x %.3f, k x %.2f' % (self.mu, self.fat, self.tk, self.kk))
        for p in self.prims:
            self.log('  %-6s t %5.1f k %5.1f r %s c %s peak %s%s' % (p['name'], p['t'], p['k'], np.round(p['r'], 1), np.round(p['c'], 1), np.round(p['peak'], 1),
                     ('  silhouette radius still under %d: %s' % (PM['min_silhouette_radius_mm'], p['under'])) if p['under'] else ''))

    # ---- fields on the grid
    def shrink_field(self, chain):
        """sum of the local core shrink of the primitives that belong to this chain (x >= 0 grid; the trunk takes the larger of both sides)"""
        out = np.zeros(self.f['trunk'].shape, np.float32)
        for p in self.prims:
            if chain not in p['shrink']: continue
            h = self.hull(p, PM['shrink_reach'], 2.0)
            if h is None: continue
            xs, ys, zs = self.grids(h)
            a, b = self.shrink_at(p, xs, ys, zs, False), self.shrink_at(p, xs, ys, zs, True)
            out[h] += (np.maximum(a, b) if chain == 'trunk' else (b if chain.endswith('_R') else a)).astype(np.float32)
        return out

    def flatten_field(self, chain):
        xs, ys, zs = self.X[:, None, None], self.Y[None, :, None], self.Z[None, None, :]
        return np.broadcast_to(self.flatten(chain, xs, ys, zs), self.f['trunk'].shape).astype(np.float32) if chain == 'trunk' or chain.startswith('leg') else 0.0

    def smin_prims(self, field, group, smin):
        """join the primitives of one group ('tl' trunk and legs, 'arm') into field with the polynomial smooth min"""
        for p in self.prims:
            if p['smin_to'] != group: continue
            h = self.hull(p, 1.0, p['k'] + 20.0)
            if h is None: continue
            xs, ys, zs = self.grids(h)
            d = []
            for mirror in (False, True):
                k0, k1 = self.k01(p, xs, ys, zs, mirror)
                d.append(k0 * (k0 - 1) / np.maximum(k1, 1e-9))
            field[h] = smin(field[h], np.minimum(d[0], d[1]), p['k']).astype(np.float32)
        return field

def smin(a, b, k):
    k = np.maximum(k, 1e-6)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25
