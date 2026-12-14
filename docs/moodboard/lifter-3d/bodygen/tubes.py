# bodygen/tubes.py: spec 4.6 step 1. body.json -> one closed tube per chain, all quads, mm, normals outward.
# run: uv run --with numpy --with scipy python tubes.py <code> [<code> ...]   or   --all
# writes out/<code>/tubes.npz: <chain>_v (n x 3), <chain>_q (m x 4, 0-based into its own _v); chains trunk, leg_L/R, arm_L/R, foot_L/R
# L = +x. Prints the four T3 checks over the bodies it built; exit 1 on a FAIL.
import glob, json, math, os, sys
import numpy as np
from scipy import ndimage
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import model as Mo

T = Mo.P['tubes']
N = Mo.M['ring_points']
OUT = os.path.join(Mo.A.HERE, 'out')

def dome(end, prev, cap):
    """4 extra rings beyond the end ring: scale sqrt(1 - t^2), shift t x height along the chain; height 0.5 x the smaller ring extent, at most cap (mm, or None)"""
    c = end.mean(axis=0); axis = c - prev.mean(axis=0); axis /= np.linalg.norm(axis)
    p = end - c
    plane = np.linalg.svd(p, full_matrices=False)[2][:2]
    h = T['dome_of_min'] * np.ptp(p @ plane.T, axis=0).min()
    if cap is not None: h = min(h, cap)
    return np.array([c + p * math.sqrt(1 - t * t) + axis * (t * h) for t in T['dome_t']])

def loft(rings, cap_lo=None, cap_hi=None):
    """rings (count x N x 3) -> closed quad tube with a dome of 4 extra rings at each end (cap_lo, cap_hi: highest dome in mm, None = free);
    the last ring is closed by a quad strip across it"""
    rings = np.concatenate((dome(rings[0], rings[1], cap_lo)[::-1], rings, dome(rings[-1], rings[-2], cap_hi)))
    k = len(rings)
    q = [[r * N + i, r * N + (i + 1) % N, (r + 1) * N + (i + 1) % N, (r + 1) * N + i] for r in range(k - 1) for i in range(N)]
    cap = [[i, i + 1, N - 2 - i, N - 1 - i] for i in range(N // 2 - 1)]
    q += [f[::-1] for f in cap] + [[(k - 1) * N + i for i in f] for f in cap]
    v = rings.reshape(-1, 3).copy()
    q = np.array(q, np.int32)
    if volume(v, q) < 0: q = q[:, ::-1]
    return v, q

def volume(v, q):
    """signed volume; positive = normals outward"""
    p = v[q]
    return sum(np.einsum('ij,ij->i', p[:, a], np.cross(p[:, b], p[:, c])).sum() for a, b, c in ((0, 1, 2), (0, 2, 3))) / 6

def stations(sections, pos, fine=None):
    """sections sorted along the chain + ring positions: one exactly on every section, and in between every ring_step_mm or less
    (ring_step_neck_mm inside the span fine = (lo, hi))"""
    S = sorted(sections, key=pos)
    x = [pos(s) for s in S]
    xq = [x[0]]
    for a, b in zip(x[:-1], x[1:]):
        step = T['ring_step_neck_mm'] if fine and fine[0] <= a and b <= fine[1] else T['ring_step_mm']
        k = math.ceil((b - a) / step - 1e-9)
        xq += [a + (b - a) * i / k for i in range(1, k)] + [b]
    return S, x, np.array(xq)

SHAVE = {}   # round 3: chain -> list of (section name, key, mm) filled by limit_convex, printed by main

def envelope(body):
    """round 3: on a 1 mm z grid the outer envelope of trunk and leg in back, front and (axilla to neck_base) half breadth, each rolled under by a ball of
    tubes.limit_convex_mm (grey opening with the structure sqrt(R^2 - t^2) - R, edges padded with the nearest value); returns (z grid, {key: (env, opened)})"""
    S = body['sections']; named = {s['name']: s for s in S}
    Tr = sorted((s for s in S if s['chain'] == 'trunk'), key=lambda s: s['z']); Lg = sorted((s for s in S if s['chain'] == 'leg'), key=lambda s: s['z'])
    z0, z1 = named['thigh_mid']['z'], named['neck_base']['z']
    zg = np.arange(math.ceil(z0), math.floor(z1) + 1.0)
    def prof(Sx, key, lo, hi, f=1.0):
        a = np.zeros(len(zg)); m = (zg >= lo) & (zg <= hi)
        if m.any(): a[m] = Mo.pchip([s['z'] for s in Sx], [s[key] * f for s in Sx], zg[m])
        return a
    R = T['limit_convex_mm']; t = np.arange(-R, R + 1.0); st = np.sqrt(R * R - t * t) - R
    out = {}
    for key in ('back', 'front'):
        env = np.maximum(prof(Tr, key, named['crotch']['z'], z1), prof(Lg, key, z0, named['thigh_top']['z']))
        out[key] = (env, ndimage.grey_opening(env, structure=st, mode='nearest'))
    env = prof(Tr, 'b', named['axilla']['z'], z1, 0.5)
    up = zg >= named['axilla']['z']   # the breadth is only rolled from the axilla up (nothing below it is in the profile)
    opened = np.empty_like(env); opened[up] = ndimage.grey_opening(env[up], structure=st, mode='nearest'); opened[~up] = opened[up][0]
    out['b'] = (env, opened)
    return zg, out

def limit_convex(body, chain, at):
    """round 3: no section value of trunk (crotch to neck_base: back, front, and breadth from the axilla) or leg (above thigh_mid: back, front) sticks out of the
    envelope rolled with a ball of limit_convex_mm: value = min(own, opened). Records the shave at every section"""
    named = {s['name']: s for s in body['sections']}
    zg, env = envelope(body)
    z = at['z']
    if chain == 'trunk': rows = (z >= named['crotch']['z'] - 1e-9) & (z <= named['neck_base']['z'] + 1e-9); keys = ('back', 'front', 'b')
    else: rows = z >= named['thigh_mid']['z'] - 1e-9; keys = ('back', 'front')
    for key in keys:
        o = np.interp(z, zg, env[key][1])
        m = rows & (z >= zg[0]) & (z <= zg[-1])
        if key == 'b': m &= z >= named['axilla']['z'] - 1e-9; new = np.minimum(at['b'], 2 * o)
        else: new = np.minimum(at[key], o)
        for s in body['sections']:
            if s['chain'] == chain and s['z'] >= zg[0] and s['z'] <= zg[-1] and s['name'] in ('crotch', 'hips', 'waist', 'rib10', 'chest', 'axilla', 'shoulder', 'neck_base', 'thigh_mid', 'thigh_high', 'thigh_top'):
                i = int(np.argmin(np.abs(z - s['z'])))
                if m[i]: SHAVE.setdefault(chain, []).append((s['name'], key, float(at[key][i] - new[i])))
        at[key] = np.where(m, new, at[key])
    return at

def chain_rings(body, chain):
    sec = [s for s in body['sections'] if s['chain'] == chain]
    joint = {j['name']: j for j in body['joints']}
    named = {s['name']: s for s in body['sections']}
    foot = chain == 'foot'
    fine = (named['neck_base']['z'], named['jaw']['z']) if chain == 'trunk' else None
    S, x, xq = stations(sec, (lambda s: -s['cy']) if foot else (lambda s: s['z']), fine)
    at = {k: Mo.pchip(x, [s[k] for s in S], xq) for k in ('z', 'cx', 'cy', 'b', 'front', 'back', 'n')}
    at['cy' if foot else 'z'] = -xq if foot else xq
    if chain == 'leg':
        gap = body['leg_gap_mm']; tan = math.tan(math.radians(body['leg_spread_deg'])); hip = joint['hip_L']
        axis_x = lambda zz: hip['x'] + tan * np.maximum(hip['z'] - zz, 0.0)
        # the flesh continues above thigh_top into the pelvis, each ring clamped inside the trunk ring at its height, the last 40 % domed
        z_top = at['z'][-1]; z_end = named['hips']['z'] + 0.5 * (named['waist']['z'] - named['hips']['z'])
        if z_end > z_top:
            k = math.ceil((z_end - z_top) / T['ring_step_mm'])
            ze = z_top + (z_end - z_top) * np.arange(1, k + 1) / k
            T_ = sorted((s for s in body['sections'] if s['chain'] == 'trunk'), key=lambda s: s['z']); tz = [s['z'] for s in T_]
            cl = T['leg_extend_clear_mm']
            ext = {key: np.full(k, at[key][-1]) for key in ('b', 'front', 'back', 'n')}
            ext['front'] = np.minimum(ext['front'], Mo.pchip(tz, [s['front'] for s in T_], ze) - cl)
            ext['back'] = np.minimum(ext['back'], Mo.pchip(tz, [s['back'] for s in T_], ze) - cl)
            limit = Mo.pchip(tz, [s['b'] / 2 for s in T_], ze) - cl
            ext['b'] = np.minimum(ext['b'], np.minimum(2 * (limit - axis_x(ze)), limit - gap))
            at = {key: np.concatenate((at[key], ext[key])) if key in ext else np.concatenate((at[key], np.full(k, at[key][-1]))) for key in at}
            at['z'][-k:] = ze
            # centre from the clamped breadth, then the dome of the last 40 %: scale about that centre
            at['cx'] = np.maximum(axis_x(at['z']), at['b'] / 2 + gap)
            u = np.clip(((ze - z_top) / (z_end - z_top) - (1 - T['leg_extend_dome_share'])) / T['leg_extend_dome_share'], 0, 1)
            for key in ('b', 'front', 'back'): at[key][-k:] *= np.sqrt(1 - (0.8 * u) ** 2)
        else:
            at['cx'] = np.maximum(axis_x(at['z']), at['b'] / 2 + gap)
        # straight down into the foot, so the remesh unites the two
        at = {k_: np.concatenate(([v[0]], v)) for k_, v in at.items()}
        at['z'][0] -= T['leg_into_foot_mm']
        at['cx'][0] = max(axis_x(at['z'][0]), at['b'][0] / 2 + gap)
    if chain in ('trunk', 'leg'): at = limit_convex(body, chain, at)
    rings = np.empty((len(at['z']), N, 3))
    for r in range(len(rings)):
        p = Mo.ring(at['b'][r], at['front'][r], at['back'][r], at['n'][r])
        rings[r, :, 0] = at['cx'][r] + p[:, 0]
        if foot:  # ring in x-z: front = reach up
            rings[r, :, 1] = at['cy'][r]
            rings[r, :, 2] = at['z'][r] - p[:, 1]
        else:
            rings[r, :, 1] = at['cy'][r] + p[:, 1]
            rings[r, :, 2] = at['z'][r]
    if chain == 'arm':  # round 2: the whole chain turns out as one rigid piece about the shoulder joint, in the x-z plane
        sh = joint['shoulder_L']
        a = math.radians(body['rest_abduction_deg'])
        dx = rings[..., 0] - sh['x']; dz = rings[..., 2] - sh['z']
        rings[..., 0] = sh['x'] + dx * np.cos(a) - dz * np.sin(a)
        rings[..., 2] = sh['z'] + dx * np.sin(a) + dz * np.cos(a)
    return rings

def tubes(body):
    # visible ends (crown, finger tips, foot ends) have a limited dome so that height and length stay; the crown dome ends at the body height
    SHAVE.clear()
    crown = next(s['z'] for s in body['sections'] if s['name'] == 'crown')
    out = {'trunk': loft(chain_rings(body, 'trunk'), T['crotch_dome_mm'], body['derived']['H'] - crown)}
    named = {s['name']: s for s in body['sections']}
    caps = {'leg': (None, None), 'arm': (T['arm_dome_of_cap_b'] * named['cap']['b'], None), 'foot': (T['dome_visible_max_mm'],) * 2}
    for chain in ('leg', 'arm', 'foot'):
        v, q = loft(chain_rings(body, chain), *caps[chain])
        out[chain + '_L'] = (v, q)
        out[chain + '_R'] = (v * (-1, 1, 1), q[:, ::-1].copy())
    return out

def open_edges(q):
    """edges not shared by exactly 2 faces that run them in opposite directions"""
    e = np.stack((q, np.roll(q, -1, axis=1)), axis=2).reshape(-1, 2)
    _, inv, count = np.unique(np.sort(e, axis=1), axis=0, return_inverse=True, return_counts=True)
    way = np.bincount(inv.ravel(), weights=np.where(e[:, 0] < e[:, 1], 1, -1))
    return int(((count != 2) | (way != 0)).sum())

def mirror_gap(a, b):
    """largest distance from a vertex of a, mirrored in x, to the nearest vertex of b"""
    return float(max(np.linalg.norm(b - p, axis=1).min() for p in a * (-1, 1, 1)))

def check(t):
    every = np.vstack([v for v, q in t.values()])
    return dict(open=sum(open_edges(q) for v, q in t.values()),
                mirror=max(mirror_gap(t[c + '_L'][0], t[c + '_R'][0]) for c in ('leg', 'arm', 'foot')),
                trunk=mirror_gap(t['trunk'][0], t['trunk'][0]),
                low=float(every[:, 2].min()), high=float(every[:, 2].max()), leg_x=float(t['leg_L'][0][:, 0].min()))

def main():
    args = sys.argv[1:]
    codes = sorted(os.path.basename(os.path.dirname(f)) for f in glob.glob(os.path.join(OUT, '*', 'body.json'))) if args == ['--all'] else args
    if not codes: sys.exit('usage: tubes.py <code> [<code> ...] | --all')
    got = {}
    for code in codes:
        with open(os.path.join(OUT, code, 'body.json'), encoding='utf-8') as fh: body = json.load(fh)
        t = tubes(body)
        np.savez_compressed(os.path.join(OUT, code, 'tubes.npz'), **{'%s_%s' % (c, k): a for c, vq in t.items() for k, a in zip('vq', vq)})
        got[code] = r = check(t)
        K = Mo.P['mesh_check']; named = {s['name']: s for s in body['sections']}
        sh = [(c, n, k, mm, T['limit_share_of_c6'] * max(K['tol_mm'], K['tol_share'] * named[n][k])) for c, rows in SHAVE.items() for n, k, mm in rows]
        r['shave_max'] = max(mm for c, n, k, mm, lim in sh); r['shave_bad'] = [x for x in sh if x[3] > x[4] + 1e-9]
        print('  shave > 0.05 mm: ' + (', '.join('%s %s %.1f' % (n, k, mm) for c, n, k, mm, lim in sh if mm > 0.05) or 'none') + '; max %.1f mm' % r['shave_max'])
        print('%s: open edges %d, mirror %.1e, z %.3f .. %.3f, left leg min x %.3f' % (code, r['open'], max(r['mirror'], r['trunk']), r['low'], r['high'], r['leg_x']))
    R = got.values()
    lines = [('closed', all(r['open'] == 0 for r in R), 'open edges %d' % sum(r['open'] for r in R)),
             ('mirror', all(max(r['mirror'], r['trunk']) <= 1e-6 for r in R), 'max difference %.1e mm' % max(max(r['mirror'], r['trunk']) for r in R)),
             ('height', all(abs(r['low']) <= 1 and abs(r['high'] - 1700) <= 2 for r in R),
              'lowest %.3f .. %.3f, highest %.3f .. %.3f' % (min(r['low'] for r in R), max(r['low'] for r in R), min(r['high'] for r in R), max(r['high'] for r in R))),
             ('left leg', all(r['leg_x'] >= 0 for r in R), 'min x %.3f mm' % min(r['leg_x'] for r in R)),
             ('shave', all(not r['shave_bad'] for r in R), 'max %.1f mm; over 0.8 x the C6 limit: %s' % (max(r['shave_max'] for r in R), ', '.join('%s %s %.1f > %.1f' % (n, k, mm, lim) for r in R for c, n, k, mm, lim in r['shave_bad']) or 'none'))]
    for i, (name, ok, text) in enumerate(lines, 1):
        print('%d %s %s: %s (%d bodies)' % (i, 'PASS' if ok else 'FAIL', name, text, len(got)))
    sys.exit(0 if all(ok for _, ok, _ in lines) else 1)

if __name__ == '__main__': main()
