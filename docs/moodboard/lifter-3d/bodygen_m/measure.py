"""Report only: how far the untouched MakeHuman shapes are from the ANSUR sections of ../bodygen/model.py. Changes no shape.
C6 style: the mesh cut at each trunk and leg section's height, arms left out: breadth, depth, tape girth. C9 style: mass from volume.
uv run --with numpy --with scipy --with scikit-image python -B measure.py      writes out/checks.json, out/checks.md"""
import json, os
import numpy as np
from scipy.spatial import ConvexHull, cKDTree

import mhm      # puts ../bodygen on sys.path
import model
import check_mesh as C
from build import BODIES, code_of

HERE = os.path.dirname(os.path.abspath(__file__))
SECTIONS = ('calf', 'knee', 'thigh_low', 'thigh_mid', 'thigh_high', 'hips', 'waist', 'rib10', 'chest', 'axilla', 'shoulder', 'neck')


def cut(v, edges, z):
    a, b = v[edges[:, 0]], v[edges[:, 1]]
    hit = (a[:, 2] > z) != (b[:, 2] > z)
    a, b = a[hit], b[hit]
    return a[:, :2] + (b[:, :2] - a[:, :2]) * ((z - a[:, 2]) / (b[:, 2] - a[:, 2]))[:, None]


def one(s, m, f, e):
    code = code_of(s, m, f, e)
    folder = os.path.join(HERE, 'out', code)
    with np.load(os.path.join(folder, 'mesh.npz')) as d:
        v, t = d['v'].astype(float), d['t']
    with np.load(os.path.join(folder, 'parts.npz')) as d:
        pv, arm = d['v'][:mhm.NB].astype(float), d['arm']
    with open(os.path.join(folder, 'body.json'), encoding='utf-8') as fh:
        info = json.load(fh)
    body = model.make(s, 3, m, f, e)
    keep = np.zeros(len(v), bool)
    keep[arm[cKDTree(pv).query(v)[1]] < 0.5] = True      # not arm: by the nearest base-mesh vertex
    edges = np.unique(np.sort(np.stack((t, np.roll(t, -1, 1)), 2).reshape(-1, 2), axis=1), axis=0)
    edges = edges[keep[edges[:, 0]] & keep[edges[:, 1]]]
    rows = {}
    for sec in body['sections']:
        if sec['name'] not in SECTIONS or sec['chain'] not in ('trunk', 'leg'):
            continue
        p = cut(v, edges, sec['z'])
        if sec['chain'] == 'leg':
            p = p[p[:, 0] > 0]
        if len(p) < 4:
            continue
        got = dict(breadth=np.ptp(p[:, 0]), depth=np.ptp(p[:, 1]), girth=ConvexHull(p).area)
        want = dict(breadth=sec['b'], depth=sec['front'] + sec['back'], girth=sec['girth_target'])
        rows[sec['name']] = {k: [round(float(got[k])), round(float(want[k])), round(float(got[k] - want[k])), round(100 * float(got[k] / want[k] - 1), 1)]
                             for k in got if want[k] is not None}
    # across the shoulders: the widest point of the whole body between armpit and shoulder
    L = body['landmarks']
    band = v[(v[:, 2] > L['axilla']) & (v[:, 2] < L['acromion'])]
    deltoid = next(x for x in body['sections'] if x['name'] == 'deltoid')
    want = 2 * deltoid['cx'] + deltoid['b']
    got = float(np.ptp(band[:, 0]))
    rows['across shoulders'] = dict(breadth=[round(got), round(want), round(got - want), round(100 * (got / want - 1), 1)])
    return code, dict(sections=rows, C9=C.c9(body, v, t), tape_bf=info['tape_bf'], bf_target=model.P['steps']['bf'][s][f], arm_deg=info['arm_deg'], sliders=info['sliders'],
                      crossing_faces=info['crossing_faces'])


def main():
    out = dict(one(*b) for b in BODIES)
    with open(os.path.join(HERE, 'out', 'checks.json'), 'w', encoding='utf-8') as fh:
        json.dump(out, fh, indent=1)
    lines = ['# MakeHuman sliders vs the ANSUR sections (report only, nothing fitted)', '',
             '| body | BF target | BF tape (mesh) | mass vs ANSUR | 3 worst misses (mm, got/want) |', '|---|---|---|---|---|']
    for code, r in out.items():
        miss = sorted(((abs(x[3]), '%s %s %+d (%d/%d)' % (n, k, x[2], x[0], x[1])) for n, d in r['sections'].items() for k, x in d.items()), reverse=True)
        lines.append('| %s | %.0f %% | %.0f %% | %+.0f %% | %s |' % (code, 100 * r['bf_target'], 100 * r['tape_bf'], 100 * (r['C9']['ratio'] - 1), '; '.join(t for _, t in miss[:3])))
    lines += ['', '## Every section, % off (breadth / depth / girth)', '', '| section | ' + ' | '.join(c.split('_h3')[0] + (' max' if c.endswith('100') else '') for c in out) + ' |',
              '|---' * (len(out) + 1) + '|']
    names = [n for n in SECTIONS + ('across shoulders',) if any(n in r['sections'] for r in out.values())]
    for n in names:
        lines.append('| %s | ' % n + ' | '.join(' / '.join('%+.0f' % r['sections'][n][k][3] for k in ('breadth', 'depth', 'girth') if k in r['sections'][n])
                                             if n in r['sections'] else '-' for r in out.values()) + ' |')
    with open(os.path.join(HERE, 'out', 'checks.md'), 'w', encoding='utf-8') as fh:
        fh.write('\n'.join(lines) + '\n')
    print('\n'.join(lines))


if __name__ == '__main__':
    main()
