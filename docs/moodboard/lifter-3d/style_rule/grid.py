"""Shared tools (not a rule): the cube grid and the mesh samples the rules read.

Grid index (i, j, k): cube x = i + X0, y = j + Y0, height above the floor = k. The finished body has z = k + FLOOR_Z."""
import numpy as np
from scipy.ndimage import gaussian_filter1d

NX, NY, NZ = 176, 96, 176
X0, Y0 = -88, -48
FLOOR_Z = -142
rng_seed = 7


class Grid:
    def __init__(self):
        self.lab = np.zeros((NX, NY, NZ), np.int8)           # part id, 0 = empty
        self.code = np.zeros((NX, NY, NZ, 2), np.uint8)      # palette group, column

    def row(self, k, cx, cy, hw, front, back, n, part, code, overwrite=False):
        """one row of cubes: the cubes whose centre is inside the superellipse of half width hw, front reach (-Y) and back reach (+Y)"""
        if not 0 <= k < NZ:
            return
        xs = np.arange(NX) + X0 + 0.5 - cx
        ys = np.arange(NY) + Y0 + 0.5 - cy
        u = np.where(ys < 0, -ys / max(front, 1e-6), ys / max(back, 1e-6))
        inside = (np.abs(xs / max(hw, 1e-6))[:, None] ** n + np.abs(u)[None, :] ** n) <= 1.0
        self.put(k, inside, part, code, overwrite)

    def put(self, k, mask, part, code, overwrite=True):
        sel = mask if overwrite else mask & (self.lab[:, :, k] == 0)
        self.lab[:, :, k][sel] = part
        self.code[:, :, k][sel] = code

    def parts(self, names):
        """{name: {cubes, codes}} for every part id in names that has cubes"""
        out = {}
        for pid, name in names.items():
            idx = np.argwhere(self.lab == pid)
            if len(idx):
                codes = self.code[idx[:, 0], idx[:, 1], idx[:, 2]]
                out[name] = dict(cubes=idx + (X0, Y0, FLOOR_Z), codes=codes)
        return out


def sample(mesh, mask, n):
    """n points on the mesh triangles of mask, area weighted; the same inputs give the same points"""
    tri = mesh['v'][mesh['t'][mask]]
    a, b, c = tri[:, 0], tri[:, 1], tri[:, 2]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    rng = np.random.default_rng(rng_seed)
    i = rng.choice(len(tri), n, p=area / area.sum())
    u, w = rng.random(n), rng.random(n)
    flip = u + w > 1
    u[flip], w[flip] = 1 - u[flip], 1 - w[flip]
    return a[i] + (b[i] - a[i]) * u[:, None] + (c[i] - a[i]) * w[:, None]


def profile(q, sigma):
    """points q in cubes (x, y, height above floor) -> rows k0..: (ks, half width, depth), empty rows filled in, smoothed along the height"""
    ks = np.arange(int(np.floor(q[:, 2].min())), int(np.ceil(q[:, 2].max())))
    hw, dd = np.full(len(ks), np.nan), np.full(len(ks), np.nan)
    order = np.argsort(q[:, 2])
    s = q[order]
    lo = np.searchsorted(s[:, 2], ks)
    hi = np.searchsorted(s[:, 2], ks + 1)
    for i in range(len(ks)):
        r = s[lo[i]:hi[i]]
        if len(r) >= 8:
            hw[i] = np.ptp(r[:, 0]) / 2
            dd[i] = np.ptp(r[:, 1])
    ok = ~np.isnan(hw)
    hw, dd = (gaussian_filter1d(np.interp(ks, ks[ok], a[ok]), sigma, mode='nearest') for a in (hw, dd))
    return ks, hw, dd


def centre_line(p, zq):
    """own centre line of a part (mm): the middle of the x range and of the y range per 8 mm of height, smoothed with 25 mm"""
    bins = np.arange(p[:, 2].min(), p[:, 2].max() + 8, 8.0)
    idx = np.digitize(p[:, 2], bins)
    zs, cx, cy = [], [], []
    for i in np.unique(idx):
        q = p[idx == i]
        if len(q) >= 8:
            zs.append(q[:, 2].mean())
            cx.append((q[:, 0].min() + q[:, 0].max()) / 2)
            cy.append((q[:, 1].min() + q[:, 1].max()) / 2)
    zs = np.array(zs)
    w = np.exp(-0.5 * ((zq[:, None] - zs[None, :]) / 25.0) ** 2)
    return (w * np.array(cx)).sum(1) / w.sum(1), (w * np.array(cy)).sum(1) / w.sum(1)
