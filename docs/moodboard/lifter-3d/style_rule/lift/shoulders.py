"""Ticket 14: the shoulders in the moving pictures, all 8 bodies, every frame of the solved track (no Blender).

    uv run --with numpy python -B style_rule/lift/shoulders.py          needs work/<code>.npz (run.py) and tracks/<code>.json

For each side: the top row of the upper arm in the picture is at most 2 rows under the top row of the posed arm without level(), and the line over the shoulder
(trunk and upper arm, seen from the front) has no spike (1 or 2 columns that stand 2 rows or more above both neighbours).
From the neck to the outer shoulder that line has no notch deeper than 1 row (it never goes down and then up again)."""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
RULE = os.path.dirname(HERE)
ENGINE = os.path.join(os.path.dirname(RULE), 'blender', 'engine')
sys.path[:0] = [HERE, ENGINE, os.path.dirname(ENGINE)]
import fk, solve          # noqa: E402
import cubes as C          # noqa: E402


def spike(line):
    """most rows that a bump of 1 or 2 columns stands above the line"""
    most = 0
    for w in (1, 2):
        for i in range(1, len(line) - w):
            most = max(most, int(line[i:i + w].min() - max(line[i - 1], line[i + w])))
    return most


def notch(cubes, trunk, sign):
    """deepest notch, in rows, of the top line from the middle of the body to the outer end of the arm"""
    ax, tx = cubes[:, 0] * sign, trunk[:, 0] * sign
    line = np.array([np.concatenate([cubes[ax == x, 2], trunk[tx == x, 2], [-10 ** 6]]).max() for x in range(0, ax.max() + 1)])
    return int((np.minimum(np.maximum.accumulate(line), np.maximum.accumulate(line[::-1])[::-1]) - line).max())


def check(code):
    sk = fk.load_skeleton(os.path.join(RULE, 'skeletons', code + '.json'))
    with np.load(os.path.join(HERE, 'work', code + '.npz')) as z:
        rest = {n.split(':', 1)[1]: (z[n], z['codes:' + n.split(':', 1)[1]]) for n in z.files if n.startswith('cubes:')}
    with open(os.path.join(HERE, 'tracks', code + '.json')) as f:
        frames = json.load(f)['frames']
    lost, bump, taken, deep, bad = 0, 0, 0, 0, 0
    Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in frames]
    for R, shift in zip(Rs, C.shifts(rest, Rs)):
        seen = {}
        posed = C.posed_parts(rest, R, shift, seen)
        worst = 0
        for side, sign in (('L', -1), ('R', 1)):
            before, trunk = seen[side]
            after = posed['upper_arm_' + side][0]
            lost = max(lost, int(before[:, 2].max() - after[:, 2].max()))
            bump = max(bump, spike(C.shoulder_line(after, trunk, sign)))
            taken = max(taken, len(before) - len(after))
            worst = max(worst, notch(after, trunk, sign))
        deep, bad = max(deep, worst), bad + (worst > 1)
    return len(frames), lost, bump, taken, deep, bad


if __name__ == '__main__':
    bad = 0
    for code in sys.argv[1:] or ['M00', 'M04', 'M40', 'M44', 'F00', 'F04', 'F40', 'F44']:
        n, lost, bump, taken, deep, frames_bad = check(code)
        ok = lost <= 2 and bump < 2 and deep <= 1
        bad += not ok
        print('%s %s frames %d | top row lost %d (<= 2) | biggest spike %d (< 2) | cubes taken, most on one arm %d | deepest notch %d (<= 1), frames with a notch %d' % ('PASS' if ok else 'FAIL', code, n, lost, bump, taken, deep, frames_bad), flush=True)
    sys.exit(bad and 1)
