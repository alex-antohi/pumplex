"""PX4: the lifter style rules on the (group, column) picture: inner line, outline on the shadow rim, 2 px bands.
Ink is group 0 column 0, so the body mask is the input group > 0, not the output one.

Every step reads only a pixel and its near neighbours (and repeats as whole passes), so a phone shader can copy it.
Inputs per 12 mm pixel: group, column, arm flag, depth in mm (larger = farther from the camera). Numbers: params.json."""
import numpy as np

import check_px
from check_px import SIDES

ORDER = ('rim', 'dark', 'mid', 'light', 'highlight')        # darkest first


def inner_line(group, col, arm, depth, params):
    """STYLE rule 10: where an arm lies over the body (or the body over the arm), the part BEHIND gets a darker band of
    its own group, width_px wide, also across groups (bare arm on a shirt). Never ink. The arm counts as in front unless it is more than depth_bias_mm farther than the body pixel.
    Where the front part is more than clear_depth_mm nearer (arm across the torso, side view) the band is a clear line:
    the darkest column, one code, round (radius width_px + 0.5), so a slanted line still holds 2x2 blocks and the band merge keeps it."""
    L, T = params['inner_line'], params['tone_to_column']
    columns = {g: [T[n][t] for t in ORDER] for n, g in params['code']['groups'].items()}
    out = col.copy()
    h, w = group.shape
    r = L['width_px']
    disc = [(dx, dy) for dx in range(-r, r + 1) for dy in range(-r, r + 1) if 0 < dx * dx + dy * dy <= (r + 0.5) ** 2]
    for y, x in zip(*np.nonzero(group)):
        g = group[y, x]
        level = columns[g].index(col[y, x])
        new = level
        for dx, dy in SIDES:
            for k in range(1, L['width_px'] + 1):
                qx, qy = x + k * dx, y + k * dy
                if not (0 <= qx < w and 0 <= qy < h) or not group[qy, qx]:
                    break
                if arm[qy, qx] == arm[y, x]:
                    if group[qy, qx] != g:
                        break
                    continue
                a, b = ((y, x), (qy, qx)) if arm[y, x] else ((qy, qx), (y, x))      # arm pixel, body pixel
                arm_behind = depth[a] - depth[b] > L['depth_bias_mm']
                if arm_behind == bool(arm[y, x]):                                    # this pixel is the part behind
                    new = min(new, max(0, min(level, columns[group[qy, qx]].index(col[qy, qx])) - 1))
                break
        for dx, dy in disc:     # clear line: something of the other part is far in front, with no background between
            qx, qy = x + dx, y + dy
            if not (0 <= qx < w and 0 <= qy < h) or not group[qy, qx] or not group[y + int(dy / 2), x + int(dx / 2)]:
                continue
            if arm[qy, qx] != arm[y, x] and depth[y, x] - depth[qy, qx] > L['clear_depth_mm']:
                new = 0
                break
        out[y, x] = columns[g][new]
    return out


def outline(group, col, params):
    """STYLE rule 3, inside the silhouette: ink on the shadow rim, the group's darkest column on the lit rim.
    -> (group, col, edge mask, lit value)"""
    edge, lit = check_px.rim(group > 0, params)
    ink = params['code']['outline']
    shadow = edge & (lit < params['outline']['ink_below_lit'])
    group, col = group.copy(), col.copy()
    for name, g in params['code']['groups'].items():
        col[edge & ~shadow & (group == g)] = params['tone_to_column'][name]['rim']
    group[shadow], col[shadow] = ink['group'], ink['column']
    return group, col, edge, lit


def room(group, col, tone_group, tone_col, edge, lit):
    """A part 3 px wide has 1 interior px between its two rim pixels, so no 2 px band fits. There the rim gives way
    (the lit side first): it takes its own tone again and joins the band."""
    h, w = edge.shape
    opaque = tone_group > 0                                     # ink has group 0: group alone does not say what is body
    band = ~edge & opaque

    def windows(y, x):
        for y0 in (y - 1, y):
            for x0 in (x - 1, x):
                if 0 <= y0 < h - 1 and 0 <= x0 < w - 1:
                    yield (slice(y0, y0 + 2), slice(x0, x0 + 2))

    group, col = group.copy(), col.copy()
    thin = [(y, x) for y, x in zip(*np.nonzero(band)) if not any(band[s].all() for s in windows(y, x))]
    for y, x in thin:
        for usable in (band | (edge & (lit >= 0)), opaque):
            fits = [s for s in windows(y, x) if usable[s].all()]
            if fits:
                s = max(fits, key=lambda s: int(band[s].sum()))
                opened = ~band[s]
                group[s] = np.where(opened, tone_group[s], group[s])
                col[s] = np.where(opened, tone_col[s], col[s])
                band[s] = True
                break
    return group, col


def merge_bands(group, col, opaque, params):
    """bands under 2 px go into a neighbour band (the pixels check_px calls narrow). Per pass, on one colour of a
    checkerboard: take the code of a wide 4-neighbour; if there is none, the most common code of the 8 around.
    The same group comes first, then the closest column."""
    group, col = group.copy(), col.copy()
    h, w = group.shape
    for i in range(params['bands']['passes']):
        cell = np.zeros((h, w, 4), np.uint8)
        cell[..., 0], cell[..., 1], cell[..., 3] = group, col, np.where(opaque, 255, 0)
        narrow, wide, outline_px = check_px.band_masks(cell, params)
        if not narrow.any():
            break
        new_group, new_col = group.copy(), col.copy()
        for y, x in zip(*np.nonzero(narrow)):
            if (x + y) % 2 != i % 2:
                continue
            near = [(y + dy, x + dx) for dx, dy in SIDES if wide[y + dy, x + dx]]
            if not near:
                near = [(y + dy, x + dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1)
                        if (dx or dy) and opaque[y + dy, x + dx] and not outline_px[y + dy, x + dx]]
            codes = [(int(group[p]), int(col[p])) for p in near]
            codes = [c for c in codes if c != (group[y, x], col[y, x])]
            if codes:
                g, c = max(codes, key=lambda c: (c[0] == group[y, x], codes.count(c), -abs(c[1] - int(col[y, x]))))
                new_group[y, x], new_col[y, x] = g, c
        group, col = new_group, new_col
    return fill_blocks(group, col, opaque, params)


def fill_blocks(group, col, opaque, params):
    """what the passes cannot settle (1 px stripes that only swap codes): make one 2x2 block of it, with the code most
    of the four already have. One pixel at a time; in a shader this would be a pass per 2x2 grid offset."""
    group, col = group.copy(), col.copy()
    h, w = group.shape
    for _ in range(params['bands']['passes']):
        cell = np.zeros((h, w, 4), np.uint8)
        cell[..., 0], cell[..., 1], cell[..., 3] = group, col, np.where(opaque, 255, 0)
        narrow, _, outline_px = check_px.band_masks(cell, params)
        if not narrow.any():
            break
        y, x = np.argwhere(narrow)[0]
        best = None
        for y0 in (y - 1, y):
            for x0 in (x - 1, x):
                s = (slice(y0, y0 + 2), slice(x0, x0 + 2))
                if not (opaque[s] & ~outline_px[s]).all():
                    continue
                codes = list(zip(group[s].ravel().tolist(), col[s].ravel().tolist()))
                code = max(codes, key=lambda c: (codes.count(c), c == (group[y, x], col[y, x])))
                if best is None or codes.count(code) > best[0]:
                    best = (codes.count(code), s, code)
        if best is None:
            break
        _, s, (group[s], col[s]) = best
    return group, col


def reink(group, col, opaque, params):
    """room() and the band merge can take the ink off thin spots. Put it back where no band gets under 2 px by it."""
    group, col = group.copy(), col.copy()
    ink = params['code']['outline']
    edge, lit = check_px.rim(opaque, params)

    def narrow():
        cell = np.zeros((*group.shape, 4), np.uint8)
        cell[..., 0], cell[..., 1], cell[..., 3] = group, col, np.where(opaque, 255, 0)
        return int(check_px.narrow_pixels(cell, params).sum())

    before = narrow()
    for y, x in zip(*np.nonzero(edge & (lit < params['outline']['ink_below_lit']) & (group != ink['group']))):
        was = group[y, x], col[y, x]
        group[y, x], col[y, x] = ink['group'], ink['column']
        if narrow() > before:
            group[y, x], col[y, x] = was
    return group, col


def apply(group, col, arm, depth, params):
    col = inner_line(group, col, arm, depth, params)
    tone_group, tone_col, opaque = group, col, group > 0
    group, col, edge, lit = outline(group, col, params)
    group, col = room(group, col, tone_group, tone_col, edge, lit)
    return reink(*merge_bands(group, col, opaque, params), opaque, params)
