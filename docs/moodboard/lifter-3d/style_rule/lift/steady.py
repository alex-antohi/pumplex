"""Ticket 14: head and trunk stand calm. The front picture of head and trunk alone (colour codes, no light, no bar, no arm) is in every frame the still picture,
moved by whole cubes: one number of rows up or down, and per row one number of cubes to the side. Limit: 100 % of the cells.

From docs/moodboard/lifter-3d/ (after run.py, which writes work/<code>.npz):
    uv run --with numpy python -B style_rule/lift/steady.py [codes]"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
RULE = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(os.path.dirname(RULE), 'blender', 'engine'))
import cubes as C          # noqa: E402
import fk, solve          # noqa: E402,E401

GROUPS = [C.GROUPS['head'], C.GROUPS['trunk']]


def front(parts):
    """[(cubes, code id)] -> {row: {x: code id of the most forward cube}}"""
    cubes, code = np.vstack([p[0] for p in parts]), np.concatenate([p[1] for p in parts])
    out = {}
    for i in np.argsort(-cubes[:, 1], kind='stable').tolist():
        out.setdefault(int(cubes[i, 2]), {})[int(cubes[i, 0])] = int(code[i])
    return out


def same(still, posed):
    """share of the cells that are equal, at the best whole-cube move"""
    cells = lambda pic: sum(map(len, pic.values()))
    row = lambda a, b: max(sum(b.get(x + d) == c for x, c in a.items()) for d in range(-3, 4))
    return max(sum(row(a, posed.get(z + dz, {})) for z, a in still.items()) for dz in range(-3, 4)) / max(cells(still), cells(posed))


def load(code):
    sk = fk.load_skeleton(os.path.join(RULE, 'skeletons', code + '.json'))
    with np.load(os.path.join(HERE, 'work', code + '.npz')) as z:
        rest = {n.split(':', 1)[1]: (z[n], z['codes:' + n.split(':', 1)[1]]) for n in z.files if n.startswith('cubes:')}
    with open(os.path.join(HERE, 'tracks', code + '.json')) as f:
        frames = json.load(f)['frames']
    return rest, [fk.fk(sk, solve.track_pose(f), limits='off') for f in frames]


def pictures(rest, Rs):
    """per frame the front picture of head and trunk as the picture step makes it"""
    for R, shift in zip(Rs, C.shifts(rest, Rs)):
        yield front([C.group_picture(rest, R, [n for n in g if n in rest], shift)[:2] for g in GROUPS])


if __name__ == '__main__':
    bad = []
    for code in sys.argv[1:] or ['M00', 'M04', 'M40', 'M44', 'F00', 'F04', 'F40', 'F44']:
        rest, Rs = load(code)
        still = front([(rest[n][0], rest[n][1][:, 0].astype(int) * 256 + rest[n][1][:, 1]) for g in GROUPS for n in g if n in rest])
        share = [same(still, p) for p in pictures(rest, Rs)]
        if min(share) < 1:
            bad.append(code)
        print('%s %s  frames %d  equal cells lowest %.2f %%  frames not equal %d' % ('PASS' if min(share) == 1 else 'FAIL', code, len(share), 100 * min(share), sum(s < 1 for s in share)), flush=True)
    print('head or trunk not calm on: %s' % (', '.join(bad) or 'none'))
    sys.exit(1 if bad else 0)
