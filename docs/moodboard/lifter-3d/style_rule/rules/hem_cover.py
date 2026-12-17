"""Rule: the cloth lies over the leg (17 December 2026; owner: "slight butt spike on f44", and the same on male 44). Seen turned from behind, at 15 to 75 degrees on
both sides, no row of a thigh is further out than the last row of the shorts on the trunk: the corners at the back of the thigh that are, are taken away, down to the
row where the thigh is thin enough by itself (so the thigh goes on evenly under the hem, with no new step). A cube goes only where the front picture and both side
pictures keep a cube at its place, and only when the thigh stays in one piece; the cube behind it takes its colour, so those pictures keep outline and colours."""
import numpy as np
from scipy.ndimage import label

from .corners_turned import VIEWS

DIRS = [(np.cos(np.radians(a)), np.sin(np.radians(a))) for a in range(15, 180, 15) if a != 90]      # sin > 0: further out is further back, on one side or the other
SPARE = 0.05                # cubes: the same reach


def apply(parts):
    """takes the cubes out of thigh_L and thigh_R in place"""
    if 'trunk' not in parts:
        return
    trunk = parts['trunk']['cubes']
    hem = trunk[trunk[:, 2] == trunk[:, 2].min()]
    limit = [((hem[:, 0] + 0.5) * dx + (hem[:, 1] + 0.5) * dy).max() + SPARE for dx, dy in DIRS]
    for name in ('thigh_L', 'thigh_R'):
        if name not in parts:
            continue
        c, code = parts[name]['cubes'], parts[name]['codes'].copy()
        far = np.zeros(len(c))
        for (dx, dy), most in zip(DIRS, limit):
            far = np.maximum(far, (c[:, 0] + 0.5) * dx + (c[:, 1] + 0.5) * dy - most)
        far[c[:, 1] < 0] = 0                                    # only the back half of the leg
        alive = np.ones(len(c), bool)
        lines = [{}, {}]                                        # lines[across][(across place, row)] = the cubes of that line of sight
        for across in (0, 1):
            for i, key in enumerate(zip(c[:, across].tolist(), c[:, 2].tolist())):
                lines[across].setdefault(key, []).append(i)
        at = tuple((c - c.min(0)).astype(int).T)
        solid = np.zeros([a.max() + 1 for a in at], bool)
        solid[at] = True

        def on(axis, across, i):
            return [j for j in lines[across][int(c[i, across]), int(c[i, 2])] if alive[j]]

        for i in np.argsort(-far, kind='stable'):              # the furthest first
            if far[i] <= 0:
                break
            if any(len(on(axis, across, i)) < 2 for axis, _, across in VIEWS):
                continue
            here = tuple(a[i] for a in at)
            solid[here] = False
            if label(solid)[1] != 1:                            # other cubes need this one to stay joined
                solid[here] = True
                continue
            was = [v for v in VIEWS if max(on(v[0], v[2], i), key=lambda j: c[j, v[0]] * v[1]) == i]
            alive[i] = False
            for axis, sign, across in was:
                j = max(on(axis, across, i), key=lambda j: c[j, axis] * sign)
                front = min(on(VIEWS[0][0], VIEWS[0][2], j), key=lambda k: c[k, 1])
                if axis == 1 or front != j:                     # a side colour never changes a cube that the front picture shows
                    code[j] = code[i]
        parts[name] = dict(parts[name], cubes=c[alive], codes=code[alive])
