"""The app's 2D lifter art on the 3D pixel lifter M22, step by step; writes out/art2d/data.js for check_2d_art.html.

    uv run --with numpy --with scipy --with scikit-image --with pillow python art2d.py

Step 1 (flat shading): per body part and pixel row, 3 tones: light at the left, mid, dark at the right, as the 2D art.
Then the same style rules as the real shading (style.apply: inner line, outline, 2 px bands), so the codes stay valid.
The real-shading cells and the render passes come from pixelize.py (run here if missing)."""
import base64
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt

import check_px
import id_pass
import pixelize
import regions
import style

HERE, WORK, OUT = id_pass.HERE, id_pass.WORK, id_pass.OUT / 'art2d'
ROOT = check_px.ROOT
BODY, STYLE, ANGLES = 'M22', 'tshirt_shorts', (0, 45, 90)
LIMBS = dict(torso=1, neck=2, head=3, arm_l=4, arm_r=5, leg_l=6, leg_r=7)
HANDS = (8, 9)
COLOURS = [(1, 0, 0), (0, 1, 0), (0, 0, 1), (1, 1, 0), (1, 0, 1), (0, 1, 1), (1, 1, 1)]
SHADE = dict(crotch=0.47, chin=0.862, neck_low=0.815, neck_half_width=0.055,   # fractions of body height
             light_to=0.26, dark_from=0.70, smooth_rows=3)                     # fractions of a part's width in one row


def limb_faces(ref, params):
    """part of the body per base face of the shared mesh"""
    tall = ref['c'][:, 2].max() / ref['z'].max()
    x, z = ref['c'][:, 0], ref['z']
    part = np.full(len(z), LIMBS['torso'])
    part[z < SHADE['crotch']] = np.where(x > 0, LIMBS['leg_l'], LIMBS['leg_r'])[z < SHADE['crotch']]
    part[z > SHADE['chin']] = LIMBS['head']
    part[(z > SHADE['neck_low']) & (z <= SHADE['chin']) & (np.abs(x) < SHADE['neck_half_width'] * tall)] = LIMBS['neck']
    arm = ref['arm'] >= params['regions']['arm_weight']
    part[arm] = np.where(x > 0, LIMBS['arm_l'], LIMBS['arm_r'])[arm]
    return part


def limb_render(params, names):
    """samples x samples pictures of the body part per angle: the ID pass with parts as groups"""
    ref = regions.reference()
    np.savez_compressed(WORK / 'labels_limb.npz', limb=limb_faces(ref, params))
    views = [dict(angle=a, png=str(WORK / f'{m}_limb.png')) for a, m in zip(ANGLES, names)]
    for v in views:
        Path(v['png']).unlink(missing_ok=True)
    job = dict(labels=str(WORK / 'labels_limb.npz'), counts=str(WORK / 'counts_limb.json'), groups=LIMBS,
               items=[dict(key='limb', parts=str(id_pass.GRID / BODY / 'parts.npz'), style='limb', views=views)],
               colours=dict(zip(LIMBS, COLOURS)), canvas=params['canvas'], scale_mm_per_px=params['scale_mm_per_px'],
               supersample=params['supersample'])
    (WORK / 'job_limb.json').write_text(json.dumps(job), encoding='utf-8')
    run = subprocess.run([str(id_pass.BLENDER), '-b', '-P', str(HERE / 'blender_id.py'), '--', str(WORK / 'job_limb.json')], capture_output=True, text=True)
    if run.returncode or not all(Path(v['png']).is_file() for v in views):
        sys.exit(run.stdout[-3000:] + run.stderr[-3000:])


def limb_pixels(png, group, hands, n):
    """body part per pixel; pixels the fingers did not cover (mitten hulls) take the nearest part"""
    a = np.array(Image.open(png).convert('RGBA')).astype(int)
    code = np.array([sum(bit << i for i, bit in enumerate(c)) for c in COLOURS])
    lookup = np.zeros(8, np.uint8)
    lookup[code] = list(LIMBS.values())
    bits = sum((a[..., i] > 127).astype(int) << i for i in range(3))
    samples = np.where(a[..., 3] >= 128, lookup[bits], 0)
    part = id_pass.vote(samples, n, LIMBS, 1 / (n * n))
    iy, ix = distance_transform_edt(part == 0, return_distances=False, return_indices=True)
    part = np.where(group > 0, part[iy, ix], 0)
    part[(part == LIMBS['neck']) & (group != 1)] = LIMBS['torso']     # a shirt over the shoulders is torso
    part[hands == 1], part[hands == 2] = HANDS
    return np.where(group > 0, part, 0)


def flat_tones(part, group):
    """tone 0 dark, 1 mid, 2 light: by the place of the pixel across its part in this row; the neck is in shadow"""
    tone = np.ones(part.shape, np.uint8)
    r = SHADE['smooth_rows']
    for p in np.unique(part[part > 0]):
        rows = np.nonzero((part == p).any(1))[0]
        ends = {y: (np.nonzero(part[y] == p)[0][[0, -1]]) for y in rows}
        for y in rows:
            near = np.array([ends[q] for q in range(y - r, y + r + 1) if q in ends])
            lo, hi = np.median(near, 0)
            x = np.nonzero(part[y] == p)[0]
            u = (x + 0.5 - lo) / (hi + 1 - lo)
            tone[y, x] = np.where(u < SHADE['light_to'], 2, np.where(u >= SHADE['dark_from'], 0, 1))
    tone[part == LIMBS['neck']] = 0
    return tone


def b64(a):
    return base64.b64encode(np.ascontiguousarray(a).tobytes()).decode()


def pack(cell):
    """3 bytes per pixel: group, column, inside"""
    return b64(np.dstack([cell[..., 0], cell[..., 1], (cell[..., 3] >= 128).astype(np.uint8)]))


def lifter_2d(name, col=2, row=2, height=64):
    """one cell of a 2D lifter atlas (5 x 10, stored at 2x): body M, muscle 2, fat 2"""
    a = np.array(Image.open(ROOT / f'assets/body/lifter/{name}.png').convert('RGBA'))
    h = height * 2
    return a[row * h:(row + 1) * h:2, col * 104:(col + 1) * 104:2]


def main():
    params = json.loads((HERE / 'params.json').read_text(encoding='utf-8'))
    n = params['supersample']
    names = [f'{BODY}_{STYLE}_a{a:03d}' for a in ANGLES]
    if not all((WORK / f'{m}_part.png').is_file() and (OUT.parent / f'{m}_cell.png').is_file() for m in names):
        subprocess.run([sys.executable, str(HERE / 'pixelize.py'), '--angles', ','.join(map(str, ANGLES))], check=True)
    OUT.mkdir(parents=True, exist_ok=True)
    limb_render(params, names)

    ref = regions.reference()
    body = id_pass.GRID / BODY
    verts = np.load(body / 'parts.npz')['v'].astype(float)
    z = verts[:regions.mhm.NB, 2]
    height_mm = float(z.max() - z.min())
    arm_face = (ref['arm'] >= params['inner_line']['arm_weight']) & (ref['t'] >= params['inner_line']['from_t'])
    hand = (ref['arm'] >= params['regions']['arm_weight']) & (ref['t'] >= params['hand']['from_t'])
    hand = np.where(hand, np.where(ref['c'][:, 0] > 0, 1, 2), 0)
    assert arm_face.any()

    cells, checks, failed = {}, {}, False
    for angle, name in zip(ANGLES, names):
        ids = id_pass.decode(WORK / f'{name}_ids.png', params['code']['groups'])
        group = id_pass.vote(ids, n, params['code']['groups'], params['min_cover'])
        partpass = np.array(Image.open(WORK / f'{name}_part.png').convert('RGBA'))
        arm, depth = pixelize.parts_per_pixel(ids, partpass, group, n, params)
        hands = pixelize.hand_pixels(ids, partpass, group, n)
        opaque = group > 0
        part = limb_pixels(WORK / f'{name}_limb.png', group, hands, n)
        col = pixelize.columns(group, flat_tones(part, group), params)
        g, c = style.apply(group, col, arm, depth, params)
        flat = np.zeros((*group.shape, 4), np.uint8)
        flat[..., 0], flat[..., 1], flat[..., 3] = g, c, np.where(opaque, 255, 0)
        Image.fromarray(flat).save(OUT / f'{name}_flat_cell.png')
        pixelize.preview(flat, params).save(OUT / f'{name}_flat_preview.png')
        real = check_px.load_rgba(OUT.parent / f'{name}_cell.png')
        assert np.array_equal(real[..., 3] > 0, opaque), f'{name}: the passes and the real cell differ, run pixelize.py again'
        for key, cell in (('real', real), ('flat', flat)):
            result = check_px.check(cell, params, height_mm, arm=arm & opaque,
                                    wrists=pixelize.wrist_points(ref, hand, verts, angle, params))
            bad = [k for k, (ok, _) in result.items() if ok is False]
            failed |= bool(bad)
            checks[f'{key}_a{angle:03d}'] = 'FAIL ' + ' '.join(bad) if bad else 'P1-P5 PASS'
            print(f'{name} {key}: {checks[f"{key}_a{angle:03d}"]}' + ''.join(f'\n    {k} {result[k][1]}' for k in bad))
            cells[f'{key}_a{angle:03d}'] = pack(cell)

    palette = check_px.load_rgba(ROOT / params['palette']['file'])
    data = dict(w=params['canvas']['width_px'], h=params['canvas']['height_px'], angles=list(ANGLES),
                palette=dict(w=palette.shape[1], h=palette.shape[0], rgba=b64(palette)),
                skins=params['palette']['skin_rows'], outfits=params['palette']['outfit_rows'],
                cells=cells, checks=checks,
                art2d=dict(w=52, h=64, body=pack(lifter_2d('body')),
                           outfits={o: {p: pack(lifter_2d(f'outfit_{o}_{p}')) for p in ('top', 'bottom', 'shoes')}
                                    for o in params['palette']['outfit_rows']}))
    (OUT / 'data.js').write_text('window.DATA = ' + json.dumps(data) + ';\n', encoding='utf-8')
    print('out/art2d/data.js written')
    return int(failed)


if __name__ == '__main__':
    sys.exit(main())
