import json, os, numpy as np
from scipy.spatial import cKDTree
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAIRS = [('M04', 'M04', 'M04', 'M40'), ('M00', 'M00', 'M00_FLAT', 'M00'), ('F00', 'F00', 'F00_FLAT', 'F00'), ('F04', 'F04', 'F04_FLAT', 'F40')]
# heights from landmarks: A ankle K knee H hip B belt C chest S shoulder N chin T top, L=H-A
def heights(m):
    A, K, H, B, C, S, N, T = (m[k] for k in 'AKHBCSNT'); L = H - A
    return [('ankle', A, 'leg'), ('calf', A + .35 * (K - A), 'leg'), ('knee', K, 'leg'), ('thigh_low', K + .25 * (H - K), 'leg'), ('thigh_mid', K + .5 * (H - K), 'leg'),
            ('thigh_high', K + .8 * (H - K), 'leg'), ('crotch', H - .10 * L, 'trunk'), ('buttock', H - .03 * L, 'trunk'), ('hips', H + .25 * (B - H), 'trunk'),
            ('belly', H + .6 * (B - H), 'trunk'), ('waist', B, 'trunk'), ('low_chest', B + .5 * (C - B), 'trunk'), ('chest', C, 'trunk'), ('armpit', B + .8 * (S - B), 'trunk'),
            ('shoulder', S, 'trunk'), ('neck_base', S + .4 * (N - S), 'trunk'), ('neck', S + .8 * (N - S), 'trunk'), ('head', N + .5 * (T - N), 'trunk')]
def cut(v, edges, z):
    a, b = v[edges[:, 0]], v[edges[:, 1]]
    hit = (a[:, 2] > z) != (b[:, 2] > z); a, b = a[hit], b[hit]
    return a[:, :2] + (b[:, :2] - a[:, :2]) * ((z - a[:, 2]) / (b[:, 2] - a[:, 2]))[:, None]
def optM(code):
    f = os.path.join(R, 'bodygen_m', 'out', code + '_h3_e000')
    with np.load(os.path.join(f, 'mesh.npz')) as d: v, t = d['v'].astype(float), d['t']
    with np.load(os.path.join(f, 'parts.npz')) as d: pv, arm = d['v'], d['arm']
    pv = pv[:len(arm)]
    keep = np.zeros(len(v), bool); keep[arm[cKDTree(pv).query(v)[1]] < 0.5] = True
    edges = np.unique(np.sort(np.stack((t, np.roll(t, -1, 1)), 2).reshape(-1, 2), axis=1), axis=0)
    edges = edges[keep[edges[:, 0]] & keep[edges[:, 1]]]
    J = {j['name']: j['z'] for j in json.load(open(os.path.join(f, 'body.json')))['joints']}
    m = dict(A=J['ankle_L'], K=J['knee_L'], H=J['hip_L'], B=J['j_belt'], C=J['j_chest'], S=J['shoulder_L'], N=J['neck'], T=v[:, 2].max())
    L, T = m['H'] - m['A'], m['S'] - m['H']; out = {}
    for name, z, kind in heights(m):
        p = cut(v, edges, z)
        if kind == 'leg': p = p[p[:, 0] > 0]
        n = L if kind == 'leg' else T
        out[name] = (np.ptp(p[:, 0]) / n, np.ptp(p[:, 1]) / n)
    out['_head'] = (m['T'] - m['N']) / T
    return out
def m1(sk, dirn):
    J = json.load(open(os.path.join(R, 'blender', 'engine', 'skeletons', sk + '.json')))
    j = lambda k: J['joints'][k][2]
    P = os.path.join(R, 'blender', 'pilot', dirn)
    d = json.load(open(os.path.join(P, 'shape_report.json')))
    m = dict(A=j('ankle_L'), K=j('knee_L'), H=j('hip_L'), B=j('j_belt'), C=j('j_chest'), S=j('shoulder_L'), N=j('neck'), T=J['landmarks']['head_top'][2])
    ta = json.load(open(os.path.join(P, 'torso_art.json')))['front']; a = np.array(ta['a']).reshape(ta['h'], ta['w'])
    sh = json.load(open(os.path.join(P, 'legs_art.json')))['parts']['shorts']; b = np.array(sh['a']).reshape(sh['h'], sh['w'])
    tw = {32 + i: float((a[i] != -1).sum()) for i in range(ta['h'])}
    for q in range(sh['h']): tw[68 + q] = max(tw.get(68 + q, 0), float((b[q] != -1).sum()))
    hb = d['parts']['M04_head']['box']; hw, hd = hb['x'][1] - hb['x'][0], hb['y'][1] - hb['y'][0]
    dr = d['depth_rows']; le = d['leg_extent_L']; tdp = d['depth_rows_thigh_L']; sdp = d['depth_rows_shin_L']
    near = lambda dic, r: str(min((int(k) for k in dic), key=lambda x: abs(x - r)))
    L, T = m['H'] - m['A'], m['S'] - m['H']; out = {}
    for name, z, kind in heights(m):
        r = int(round(-z - 0.5))
        if kind == 'leg':
            use = 'thigh' if r <= 104 else 'shin'; dd = tdp if use == 'thigh' else sdp
            lo, hi = le[use][near(le[use], r)]; k2 = near(dd, r); w, dp, n = hi - lo, dd[k2]['front'] + dd[k2]['back'], L
        elif r < 32: w, dp, n = hw, hd, T
        else: w, dp, n = tw[min(tw, key=lambda x: abs(x - r))], dr[near(dr, r)]['front'] + dr[near(dr, r)]['back'], T
        out[name] = (w / n, dp / n)
    out['_head'] = (m['N'] - m['T']) / T * -1 if False else (m['N'] - m['T']) / T
    out['_head'] = abs(out['_head'])
    return out
names = [n for n, _, _ in heights(dict(A=0, K=1, H=2, B=3, C=4, S=5, N=6, T=7))]
res = {}; head = {}
for lab, sk, dm, cm in PAIRS:
    A, B = m1(sk, dm), optM(cm); head[lab] = (A['_head'], B['_head'])
    for n in names:
        for i, mm in enumerate(('width', 'depth')): res.setdefault((n, mm), {})[lab] = (A[n][i] / B[n][i], A[n][i], B[n][i])
with open(os.path.join(R, 'style_test', 'factors_joints.csv'), 'w') as f:
    f.write('region,measure,body,method1_norm,optionM_norm,factor\n')
    for (n, mm), dct in res.items():
        for lab, (fc, a, b) in dct.items(): f.write('%s,%s,%s,%.4f,%.4f,%.3f\n' % (n, mm, lab, a, b, fc))
    for lab, (a, b) in head.items(): f.write('head_height/trunk,height,%s,%.4f,%.4f,%.3f\n' % (lab, a, b, a / b))
L = ['| region | measure | M04 | M00 | F00 | F04 | mean | spread | pass | men/women gap | lean/muscle gap |', '|---|---|---|---|---|---|---|---|---|---|---|']
ok = 0; ok2 = 0
for (n, mm), dct in res.items():
    x = {l: v[0] for l, v in dct.items()}; a = np.array(list(x.values())); sp = (a.max() - a.min()) / a.mean(); ok += sp <= .15
    mw = abs(np.mean([x['M04'], x['M00']]) - np.mean([x['F00'], x['F04']])) / a.mean()
    # groups: within-group spread
    gm = [x['M04'], x['M00']]; gf = [x['F00'], x['F04']]
    wm = max((max(g) - min(g)) / np.mean(g) for g in (gm, gf))
    ok2 += wm <= .15
    L.append('| %s | %s | %.2f | %.2f | %.2f | %.2f | %.2f | %.0f%% | %s | within-sex spread %.0f%%, between-sex gap %.0f%% | |' % (n, mm, x['M04'], x['M00'], x['F00'], x['F04'], a.mean(), 100 * sp, 'PASS' if sp <= .15 else 'FAIL', 100 * wm, 100 * mw))
txt = '\n'.join(L)
print(txt); print(ok, ok2, len(res)); print(head)
open(os.path.join(R, 'style_test', '_tab_joints.txt'), 'w').write(txt + '\n%d %d %d\n%s\n' % (ok, ok2, len(res), head))
