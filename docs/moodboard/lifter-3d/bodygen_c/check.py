"""C6 to C9 (pass / fail) and C11 (report only) of ../bodygen/check_mesh.py on the template bodies.
C6 uses the model's tubes only to know where another part covers a side. C11 gets "which vertex is an arm" from the template's arm vertices.
run: uv run --with numpy --with scipy --with scikit-image python -B check.py      writes out/checks.json, out/checks.md"""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'bodygen'))
sys.dont_write_bytecode = True
import numpy as np
from scipy.spatial import cKDTree

import check_mesh as C
import tubes

CODES = ('M40_h3_e000', 'F44_h3_e000')


def tagged(body, v, parts):
    """c11 asks for vertices per chain: the final mesh's vertices, 'arm' where the nearest template vertex is one"""
    p, arm = parts['v'].astype(float), (parts['w_arm_l'] + parts['w_arm_r']) > 0.5
    used = np.zeros(len(p), bool)
    used[parts['q']] = True
    is_arm = arm[used][cKDTree(p[used]).query(v)[1]]
    T = {c: (np.empty((0, 3)), None) for c in C.CHAINS}
    T['arm_L'] = (v[is_arm], None)
    T['trunk'] = (v[~is_arm], None)
    return T


def main():
    out, bad = {}, []
    for code in CODES:
        folder = os.path.join(HERE, 'out', code)
        with open(os.path.join(folder, 'body.json'), encoding='utf-8') as fh:
            body = json.load(fh)
        with np.load(os.path.join(folder, 'mesh.npz')) as d:
            v, t = d['v'].astype(float), d['t']
        with np.load(os.path.join(folder, 'parts.npz')) as d:
            parts = dict(d)
        row = {}
        row['C6'], row['C6 band (info)'] = C.c6(body, v, t, tubes.tubes(body))
        row.update(C7=C.c7(v, t), C8=C.c8(v), C9=C.c9(body, v, t), C11=C.c11(body, v, tagged(body, v, parts)))
        row['C11']['count'] = len(row['C11'].pop('bad'))
        out[code] = row
        bad += ['%s %s' % (code, c) for c in ('C6', 'C7', 'C8') if row[c]['result'] == 'FAIL']
        for c in ('C6', 'C7', 'C8', 'C9', 'C11'):
            print(code, c, row[c]['result'], row[c]['worst'])
    with open(os.path.join(HERE, 'out', 'checks.json'), 'w', encoding='utf-8') as fh:
        json.dump(out, fh, indent=1)
    with open(os.path.join(HERE, 'out', 'checks.md'), 'w', encoding='utf-8') as fh:
        fh.write('# Checks, template bodies (C11 report only)\n\n| body | check | result | detail |\n|---|---|---|---|\n')
        for code, row in out.items():
            for c in ('C6', 'C7', 'C8', 'C9', 'C11'):
                fh.write('| %s | %s | %s | %s |\n' % (code, c, row[c]['result'], row[c]['worst']))
    print('FAIL: %s' % (', '.join(bad) or 'none'))


if __name__ == '__main__':
    main()
