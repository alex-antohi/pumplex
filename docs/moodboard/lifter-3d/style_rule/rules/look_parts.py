"""Rule: look parts. Head with hair and visor, fists and boots, one set for each sex (STYLE-RULE.md, rule 11).
These are first, plain shapes: the head rule (ticket 05) and the method 1 parts (ticket 09) replace them."""
import numpy as np

from .. import grid
from . import colours, cross_section, cubes

# head half width and half depth (cubes), and the neck under it
HEAD = {'M': dict(hw=13, d=11.5, neck_hw=6, neck_d=6), 'F': dict(hw=11, d=10, neck_hw=5, neck_d=5)}
NECK_ROWS = 5               # rows of bare neck above the neck joint
HAIR_ROWS = 7               # rows of hair at the top
VISOR = (13, 17)            # the visor rows, counted down from the top of the head
CHIN_ROUND = 4              # the rows over which the head closes at the chin and at the crown
FIST_ROWS = (1, 9)          # rows above and below the wrist joint
FIST_EXTRA = 2.0            # cubes wider than the wrist, each side
BOOT_TOP = 3                # rows above the ankle joint
BOOT_LENGTH = 1.5           # boot length against the MakeHuman foot length
BOOT_EXTRA = 3.0            # cubes wider than the ankle, each side
SOLE_ROWS = 2


def head(ctx):
    h = HEAD[ctx.sex]
    for k in range(ctx.neck_row, ctx.neck_row + NECK_ROWS):
        ctx.grid.row(k, 0, 0, h['neck_hw'], h['neck_d'], h['neck_d'], cross_section.N, colours.HEAD, colours.SKIN)
    first = ctx.neck_row + NECK_ROWS
    for k in range(first, ctx.top):
        edge = min(k - first, ctx.top - 1 - k)
        shrink = 1.0 - 0.3 * max(0.0, 1 - edge / CHIN_ROUND) ** 2
        down = ctx.top - 1 - k
        code = colours.HAIR if down < HAIR_ROWS else colours.SKIN
        ctx.grid.row(k, 0, 0, h['hw'] * shrink, h['d'] * shrink, h['d'] * shrink, cross_section.N, colours.HEAD, code, overwrite=True)
        layer = ctx.grid.lab[:, :, k] == colours.HEAD
        ys = np.broadcast_to(np.arange(grid.NY) + grid.Y0 + 0.5, layer.shape)
        if VISOR[0] <= down < VISOR[1]:
            ctx.grid.put(k, layer & (ys < -h['d'] * 0.45), colours.HEAD, colours.VISOR)
        elif HAIR_ROWS <= down < VISOR[1] + 2:
            ctx.grid.put(k, layer & (ys > h['d'] * 0.35), colours.HEAD, colours.HAIR)          # hair at the back of the head


def fists(ctx):
    wrist = int(round(ctx.lm['wrist']))
    for side, sign, part in (('L', -1, colours.FIST_L), ('R', 1, colours.FIST_R)):
        hw, dd = ctx.fore_end[side]
        hw, d = hw + FIST_EXTRA, max(dd / 2 + FIST_EXTRA / 2, 2)
        for k in range(wrist - FIST_ROWS[1], wrist + FIST_ROWS[0]):
            s = 0.8 if k == wrist - FIST_ROWS[1] else 1.0
            ctx.grid.row(k, sign * int(round(ctx.jx['shoulder'])), 0, hw * s, d * s, d * s, cross_section.N, part, colours.SKIN, overwrite=True)


def boots(ctx):
    mesh, mm = ctx.mesh, ctx.mm
    foot = mesh['v'][(mesh['v'][:, 2] < mm['ankle']) & (mesh['arm'] < 0.5) & (mesh['v'][:, 0] > 0)]
    length = max(np.ptp(foot[:, 1]) / cubes.CUBE_MM * BOOT_LENGTH, 8)
    top = int(np.floor(ctx.lm['ankle'])) + BOOT_TOP
    ankle_row = int(np.floor(ctx.lm['ankle']))
    for sign, shin, part in ((-1, colours.SHIN_L, colours.BOOT_L), (1, colours.SHIN_R, colours.BOOT_R)):
        x = sign * int(round(ctx.jx['ankle']))
        layer = np.argwhere(ctx.grid.lab[:, :, ankle_row] == shin)
        half_w = (np.ptp(layer[:, 0]) + 1) / 2
        half_d = (np.ptp(layer[:, 1]) + 1) / 2
        ctx.grid.lab[:, :, :top][ctx.grid.lab[:, :, :top] == shin] = 0             # the boot takes the whole lower shin
        for k in range(0, top):
            t = k / max(top - 1, 1)
            s = min(max((t - 0.38) / 0.62, 0), 1)
            s = s * s * (3 - 2 * s)                                     # the upper boot closes in on the ankle
            back = (half_d + 3) * (1 - s) + (half_d + 1) * s
            front = (length - half_d - 3) * (1 - s) + (half_d + 1) * s
            hwx = (half_w + BOOT_EXTRA) * (1 - s) + (half_w + 0.5) * s
            hwx = min(hwx, abs(x) - 0.5)                                # the two boots do not merge
            yc = (back - front) / 2
            half = (back + front) / 2
            ctx.grid.row(k, x, yc, hwx, half, half, cross_section.N + 1, part, colours.SOLE if k < SOLE_ROWS else colours.BOOT, overwrite=True)


def apply(ctx):
    head(ctx)
    fists(ctx)
    boots(ctx)
