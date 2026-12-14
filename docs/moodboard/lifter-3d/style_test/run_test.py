import json, os, numpy as np
from scipy.spatial import cKDTree
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAIRS = [('M04', 'M04', 'M40'), ('M00', 'M00_FLAT', 'M00'), ('F00', 'F00_FLAT', 'F00'), ('F04', 'F04_FLAT', 'F40')]
REG = [('ankle', .045, 'leg'), ('calf', .17, 'leg'), ('knee', .28, 'leg'), ('thigh_low', .32, 'leg'), ('thigh_mid', .38, 'leg'), ('thigh_high', .43, 'leg'),
       ('crotch', .47, 'trunk'), ('buttock', .50, 'trunk'), ('hips', .52, 'trunk'), ('belly', .57, 'trunk'), ('waist', .61, 'trunk'), ('low_chest', .66, 'trunk'),
       ('chest', .71, 'trunk'), ('armpit', .745, 'trunk'), ('shoulder', .81, 'trunk'), ('neck_base', .83, 'trunk'), ('neck', .87, 'trunk'), ('head', .93, 'trunk')]

def cut(v, edges, z):
    a, b = v[edges[:, 0]], v[edges[:, 1]]
    hit = (a[:, 2] > z) != (b[:, 2] > z); a, b = a[hit], b[hit]
    return a[:, :2] + (b[:, :2] - a[:, :2]) * ((z - a[:, 2]) / (b[:, 2] - a[:, 2]))[:, None]

def optM(code):
    f = os.path.join(R, 'bodygen_m', 'out', code + '_h3_e000')
    with np.load(os.path.join(f, 'mesh.npz')) as d: v, t = d['v'].astype(float), d['t']
    with np.load(os.path.join(f, 'parts.npz')) as d: pv, arm = d['v'][:len(d['arm'])].astype(float) if False else d['v'], d['arm']
    n = len(arm); pv = pv[:n]
    keep = np.zeros(len(v), bool); keep[arm[cKDTree(pv).query(v)[1]] < 0.5] = True
    edges = np.unique(np.sort(np.stack((t, np.roll(t, -1, 1)), 2).reshape(-1, 2), axis=1), axis=0)
    edges = edges[keep[edges[:, 0]] & keep[edges[:, 1]]]
    z0, z1 = v[:, 2].min(), v[:, 2].max(); S = z1 - z0; out = {}
    for name, fr, kind in REG:
        p = cut(v, edges, z0 + fr * S)
        if kind == 'leg': p = p[p[:, 0] > 0]
        out[name] = (np.ptp(p[:, 0]) / S, np.ptp(p[:, 1]) / S)
    return out, S

def m1(dirn):
    P = os.path.join(R, 'blender', 'pilot', dirn)
    d = json.load(open(os.path.join(P, 'shape_report.json')))
    fl, ht = d['parts']['shoe_L']['box']['z'][0], d['parts']['M04_head']['box']['z'][1]
    S = ht - fl
    ta = json.load(open(os.path.join(P, 'torso_art.json')))['front']; a = np.array(ta['a']).reshape(ta['h'], ta['w'])
    sh = json.load(open(os.path.join(P, 'legs_art.json')))['parts']['shorts']; b = np.array(sh['a']).reshape(sh['h'], sh['w'])
    tw = {32 + i: float((a[i] != -1).sum()) for i in range(ta['h'])}
    for j in range(sh['h']): tw[68 + j] = max(tw.get(68 + j, 0), float((b[j] != -1).sum()))
    hb = d['parts']['M04_head']['box']; hw, hd = hb['x'][1] - hb['x'][0], hb['y'][1] - hb['y'][0]
    dr = d['depth_rows']; le = d['leg_extent_L']; tdp = d['depth_rows_thigh_L']; sdp = d['depth_rows_shin_L']
    def near(dic, r):
        ks = sorted(int(k) for k in dic); k = min(ks, key=lambda x: abs(x - r)); return str(k)
    out = {}
    for name, fr, kind in REG:
        r = int(round(-fl - fr * S - 0.5 + 0))  # row index from z: height = -fl... z=-(r+.5)
        r = int(round(-(fl + fr * S) - 0.5))
        if kind == 'leg':
            use = 'thigh' if r <= 104 else 'shin'; dd = tdp if use == 'thigh' else sdp
            k = near(le[use], r); lo, hi = le[use][k]; k2 = near(dd, r)
            out[name] = ((hi - lo) / S, (dd[k2]['front'] + dd[k2]['back']) / S)
        elif r < 32: out[name] = (hw / S, hd / S)
        else:
            k = near(dr, r); out[name] = (tw[min(tw, key=lambda x: abs(x - r))] / S, (dr[k]['front'] + dr[k]['back']) / S)
    return out, S

rows, fac = [], {}
for lab, dm, cm in PAIRS:
    A, SA = m1(dm); B, SB = optM(cm)
    for name, _, kind in REG:
        for i, m in enumerate(('width', 'depth')):
            fac.setdefault((name, m), {})[lab] = (A[name][i] / B[name][i], A[name][i], B[name][i])
with open(os.path.join(R, 'style_test', 'factors.csv'), 'w') as f:
    f.write('region,measure,body,method1_over_stature,optionM_over_stature,factor\n')
    for (n, m), dct in fac.items():
        for lab, (fc, a, b) in dct.items(): f.write('%s,%s,%s,%.4f,%.4f,%.3f\n' % (n, m, lab, a, b, fc))
res = []
for (n, m), dct in fac.items():
    x = np.array([v[0] for v in dct.values()]); sp = (x.max() - x.min()) / x.mean()
    res.append((n, m, dct, x.mean(), sp))
json.dump([(n, m, mean, sp) for n, m, _, mean, sp in res], open(os.path.join(R, 'style_test', 'spread.json'), 'w'))
L = ['| region | measure | M04 | M00 | F00 | F04 | mean | spread | pass |', '|---|---|---|---|---|---|---|---|---|']
for n, m, dct, mean, sp in res:
    L.append('| %s | %s | %s | %.2f | %.0f%% | %s |' % (n, m, ' | '.join('%.2f' % dct[l][0] for l in ('M04', 'M00', 'F00', 'F04')), mean, 100 * sp, 'PASS' if sp <= .15 else 'FAIL'))
npass = sum(sp <= .15 for *_, sp in res); print('\n'.join(L)); print(npass, len(res))
open(os.path.join(R, 'style_test', 'table.md'), 'w').write('\n'.join(L) + '\n%d of %d region-measures pass\n' % (npass, len(res)))
