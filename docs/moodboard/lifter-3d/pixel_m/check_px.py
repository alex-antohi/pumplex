"""P-checks (P1-P6 of docs/wiki/wiki/analyses/pixel-spec.md) on one index cell PNG.

    uv run --with numpy --with pillow python check_px.py CELL.png --height-mm 1700 [--same-rows OTHER.png]

Index cell: R = group, G = palette column, B = opacity (0 = opaque), A = 0 outside the body.
P1-P5 are PASS / FAIL, P6 is a report. Exit code 1 if any check fails.
"""
import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
SIDES = ((0, -1), (0, 1), (-1, 0), (1, 0))  # (dx, dy), y down


def load_params(path=HERE / 'params.json'):
    return json.loads(Path(path).read_text(encoding='utf-8'))


def load_rgba(path):
    return np.array(Image.open(path).convert('RGBA'))


def light_2d(params):
    """The light in picture coordinates (x right, y down), unit length."""
    x, _, z = params['light']['dir_to_sun']
    v = np.array([x, -z], float)
    return v / np.linalg.norm(v)


def neighbour(a, dx, dy, fill):
    """a shifted so that each pixel holds its neighbour at (x + dx, y + dy)."""
    p = np.pad(a, 1, constant_values=fill)
    return p[1 + dy:1 + dy + a.shape[0], 1 + dx:1 + dx + a.shape[1]]


def rim(opaque, params):
    """(silhouette mask, lit value). Lit value = dot(outward normal, light): > 0 faces the light."""
    nx = np.zeros(opaque.shape)
    ny = np.zeros(opaque.shape)
    edge = np.zeros(opaque.shape, bool)
    for dx, dy in SIDES:
        out = opaque & ~neighbour(opaque, dx, dy, False)
        edge |= out
        nx += dx * out
        ny += dy * out
    n = np.hypot(nx, ny)
    l = light_2d(params)
    lit = np.divide(nx * l[0] + ny * l[1], n, out=np.zeros(opaque.shape), where=n > 0)
    return edge, lit


def masks(cell, params):
    opaque = cell[..., 3] >= 128
    group, col = cell[..., 0].astype(int), cell[..., 1].astype(int)
    code = params['code']
    ink = opaque & (group == code['outline']['group']) & (col == code['outline']['column'])
    valid = ink.copy()
    rim_dark = np.zeros(opaque.shape, bool)
    for name, g in code['groups'].items():
        columns = params['tone_to_column'][name]
        valid |= opaque & (group == g) & np.isin(col, list(columns.values()))
        rim_dark |= opaque & (group == g) & (col == columns['rim'])
    valid &= cell[..., 2] == 0
    return opaque, group, col, ink, valid, rim_dark


def where(mask, n=3):
    ys, xs = np.nonzero(mask)
    return ', '.join(f'({x},{y})' for x, y in list(zip(xs, ys))[:n])


def p1(cell, params):
    opaque, *_, valid, _ = masks(cell, params)
    bad = opaque & ~valid
    half = (cell[..., 3] != 0) & (cell[..., 3] != 255)
    ok = opaque.any() and not bad.any() and not half.any()
    text = f'{int(opaque.sum())} opaque px, {int(bad.sum())} invalid codes, {int(half.sum())} half-transparent'
    if bad.any():
        y, x = np.argwhere(bad)[0]
        text += f'; first ({x},{y}) = R{cell[y, x, 0]} G{cell[y, x, 1]} B{cell[y, x, 2]}'
    return ok, text


def p2(cell, params):
    """Colour the cell with every skin x outfit by palette row alone (invalid pixels are P1's)."""
    opaque, group, col, _, valid, _ = masks(cell, params)
    pal = params['palette']
    table = load_rgba(ROOT / pal['file'])
    groups = params['code']['groups']
    use = valid & (col < table.shape[1])
    pictures, missing = {}, 0
    for skin, skin_row in pal['skin_rows'].items():
        for outfit, rows in pal['outfit_rows'].items():
            row = np.zeros(opaque.shape, int)  # outline: row 0
            row[group == groups['skin']] = skin_row
            for name, r in rows.items():
                row[group == groups[name]] = r
            out = np.zeros(cell.shape, np.uint8)
            out[use] = table[row[use], col[use]]
            missing += int((use & (out[..., 3] != 255)).sum())
            pictures[skin, outfit] = out
    skins, outfits = list(pal['skin_rows']), list(pal['outfit_rows'])
    leaked = 0
    for (skin, outfit), out in pictures.items():
        other = (out != pictures[skins[0], outfit]).any(-1)  # only the skin changed
        leaked += int((other & (group != groups['skin'])).sum())
        other = (out != pictures[skin, outfits[0]]).any(-1)  # only the outfit changed
        leaked += int((other & ~np.isin(group, [g for n, g in groups.items() if n != 'skin'])).sum())
    ok = missing == 0 and leaked == 0
    return ok, f'{len(pictures)} colourings ({len(skins)} skins x {len(outfits)} outfits), {missing} px without a palette colour, {leaked} px changed by the wrong swap'


def band_masks(cell, params):
    """(narrow px, px of a 2x2 block of one code, outline px)"""
    opaque, group, col, ink, _, rim_dark = masks(cell, params)
    edge, _ = rim(opaque, params)
    outline = ink | (rim_dark & edge)
    code = np.where(opaque & ~outline, group * 256 + col, -1)
    covered = np.zeros(code.shape, bool)
    a = code[:-1, :-1]
    block = (a >= 0) & (a == code[:-1, 1:]) & (a == code[1:, :-1]) & (a == code[1:, 1:])
    for dy in (0, 1):
        for dx in (0, 1):
            covered[dy:dy + block.shape[0], dx:dx + block.shape[1]] |= block
    narrow = (code >= 0) & ~covered
    if params['checks']['p3_allow_tips']:  # a 1 px step sticking out of a wide band is part of it
        for dx, dy in SIDES:
            narrow &= ~((neighbour(code, dx, dy, -1) == code) & neighbour(covered, dx, dy, False))
    return narrow, covered, outline


def narrow_pixels(cell, params):
    return band_masks(cell, params)[0]


def p3(cell, params):
    narrow = narrow_pixels(cell, params)
    n = int(narrow.sum())
    return n == 0, f'{n} px in bands under 2 px' + (f'; at {where(narrow)}' if n else '')


def p4(cell, params):
    opaque, _, _, ink, _, rim_dark = masks(cell, params)
    edge, lit = rim(opaque, params)
    tol = params['checks']['p4_lit_tolerance']
    inside = ink & ~edge
    on_lit = ink & edge & (lit > tol)
    bare_shadow = edge & (lit < -tol) & ~ink
    plain_lit = edge & (lit > tol) & ~rim_dark & ~ink
    text = (f'{int(ink.sum())} outline px, {int(on_lit.sum())} on the lit side, {int(inside.sum())} inside the figure'
            f' (info: {int(bare_shadow.sum())} shadow rim px without outline, {int(plain_lit.sum())} lit rim px not darkest)')
    bad = on_lit | inside
    if bad.any():
        text += f'; at {where(bad)}'
    return not bad.any(), text


def rows_of(cell):
    ys = np.nonzero((cell[..., 3] >= 128).any(1))[0]
    return (int(ys[0]), int(ys[-1])) if len(ys) else (0, -1)


def p5(cell, params, height_mm, same_rows=None):
    head, feet = rows_of(cell)
    have, want = feet - head + 1, height_mm / params['scale_mm_per_px']
    ok = abs(have - want) <= params['checks']['p5_height_tolerance_px']
    text = f'{have} px tall, expected {want:.1f} ({height_mm:g} mm), head row {head}, feet row {feet}'
    if same_rows is not None:
        h2, f2 = rows_of(same_rows)
        tol = params['checks']['p5_row_tolerance_px']
        ok = ok and abs(head - h2) <= tol and abs(feet - f2) <= tol
        text += f'; other cell head {h2}, feet {f2}'
    return ok, text


def runs(line):
    """[(start, end exclusive)] of True in a 1-D mask."""
    d = np.diff(np.concatenate(([0], line.astype(int), [0])))
    return list(zip(np.nonzero(d == 1)[0], np.nonzero(d == -1)[0]))


def p6(cell, params, arm=None, wrists=None):
    """Ankle: from the silhouette, rows picked by height fraction. With the body's arm mask and wrist points (pixelize.py):
    wrist = narrowest arm run within 1 row of the wrist joint, gap = background between arm and body pixels, per row.
    A saved cell alone has no arm mask, so there both are rough (outer runs where the background shows)."""
    opaque = cell[..., 3] >= 128
    head, feet = rows_of(cell)
    tall = feet - head + 1
    checks = params['checks']

    def band(key):
        lo, hi = checks[key]
        return [runs(opaque[y]) for y in range(head, feet + 1) if lo <= (feet + 0.5 - y) / tall <= hi]

    wrist = [b - a for r in band('p6_wrist_band') if len(r) >= 3 for a, b in (r[0], r[-1])]
    ankle = [b - a for r in band('p6_ankle_band') for a, b in r]
    gaps = [r for r in band('p6_gap_band') if len(r) >= 3]
    gap = [g for r in gaps for g in (r[1][0] - r[0][1], r[-1][0] - r[-2][1])]
    say = lambda v: f'{min(v)} px' if v else 'n/a'
    rows = len(band('p6_gap_band'))
    if arm is None:
        return None, f'thinnest wrist {say(wrist)}, ankle {say(ankle)}, arm-torso gap {say(gap)} (arms free in {len(gaps)} of {rows} rows) [rough]'
    wrist = []
    for x, y in wrists:
        near = []
        for row in range(int(y) - 1, int(y) + 2):
            found = runs(arm[row])
            if found:
                a, b = min(found, key=lambda r: max(r[0] - x, x - r[1], 0))
                near.append(b - a)
        wrist.append(min(near) if near else None)
    lo, hi = checks['p6_gap_band']
    gap, free = [], 0
    for y in range(head, feet + 1):
        if not lo <= (feet + 0.5 - y) / tall <= hi:
            continue
        r = runs(opaque[y])
        here = [s - e for (a, e), (s, b) in zip(r, r[1:]) if arm[y, e - 1] != arm[y, s]]     # arm on one side only
        gap += here
        free += bool(here)
    w = ' / '.join('n/a' if v is None else f'{v} px' for v in wrist)
    return None, f'wrist left / right {w}, thinnest ankle {say(ankle)}, arm-torso gap {say(gap)} (background between arm and body in {free} of {rows} rows)'


def check(cell, params, height_mm, same_rows=None, arm=None, wrists=None):
    """{'P1': (ok, text), ...}; ok is None for the P6 report."""
    return {
        'P1': p1(cell, params),
        'P2': p2(cell, params),
        'P3': p3(cell, params),
        'P4': p4(cell, params),
        'P5': p5(cell, params, height_mm, same_rows),
        'P6': p6(cell, params, arm, wrists),
    }


NAMES = {'P1': 'valid codes', 'P2': 'recolour by row swap', 'P3': 'bands 2 px', 'P4': 'outline on shadow rim', 'P5': 'height', 'P6': 'thin parts'}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('cell')
    ap.add_argument('--height-mm', type=float, required=True, help='expected body height in mm')
    ap.add_argument('--same-rows', help='another cell of the same height: head and feet rows must match')
    ap.add_argument('--params', default=HERE / 'params.json')
    args = ap.parse_args(argv)
    other = load_rgba(args.same_rows) if args.same_rows else None
    result = check(load_rgba(args.cell), load_params(args.params), args.height_mm, other)
    print(args.cell)
    for key, (ok, text) in result.items():
        print(f"  {key} {NAMES[key]:22} {'INFO' if ok is None else 'PASS' if ok else 'FAIL'}  {text}")
    failed = [k for k, (ok, _) in result.items() if ok is False]
    print('  ' + ('FAIL: ' + ', '.join(failed) if failed else 'PASS'))
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
