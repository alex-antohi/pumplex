"""The outline of a body seen turned (15 to 75 degrees, both ways): rows of one part that stick out over the rows above and below."""
import numpy as np

ANGLES = tuple(s * a for s in (1, -1) for a in (15, 30, 45, 60, 75))
PARTS = ('trunk', 'head', 'thigh_L', 'thigh_R', 'shin_L', 'shin_R')
ROWS = 3        # a bump is 1 to 3 rows high


def edges(cubes, deg):
    """{row: (left edge, right edge)} of the cubes in the picture turned by deg, in cubes (the corners of the cubes count)"""
    t = np.radians(deg)
    u = (cubes[:, 0] + 0.5) * np.cos(t) + (cubes[:, 1] + 0.5) * np.sin(t)
    half = 0.5 * (abs(np.cos(t)) + abs(np.sin(t)))
    order = np.argsort(cubes[:, 2], kind='stable')
    z, u = cubes[order, 2], u[order]
    rows, start = np.unique(z, return_index=True)
    return {int(r): (a - half, b + half) for r, a, b in zip(rows, np.minimum.reduceat(u, start), np.maximum.reduceat(u, start))}


def bumps(cubes, deg, least=2.0):
    """[(row, side, rows high, cubes out)]: a run of 1 to 3 rows that sticks out `least` cubes or more over the row under it and the row over it"""
    e = edges(cubes, deg)
    out = []
    for side, sign in ((0, -1), (1, 1)):
        v = {z: sign * e[z][side] for z in e}
        for z in sorted(v):
            for k in range(1, ROWS + 1):
                run = range(z, z + k)
                if z - 1 not in v or z + k not in v or any(r not in v for r in run):
                    continue
                by = min(v[r] for r in run) - max(v[z - 1], v[z + k])
                if by >= least - 1e-9:
                    out.append((z, side, k, round(float(by), 2)))
    return out
