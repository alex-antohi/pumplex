"""PX3 + PX4: an option M body -> index cell (app pixel codes) and a coloured preview.

    uv run --with numpy --with scipy --with scikit-image --with pillow python pixelize.py [--body M22] [--style tshirt_shorts] [--angles 0,45]

Blender renders four passes at supersample x the cell size (region IDs, light, world normal Z, arm + depth); the light-to-code
step (thresholds + table lookup) and the style rules (style.py) are plain per-pixel and neighbour maths, so a phone shader can copy them. Per angle: out/<body>_<style>_a<angle>_cell.png
(R = group, G = palette column, B = 0, A = 255 inside) and _preview.png. Hands are mittens (PX5, blender_id.mitten).
P-checks are printed; exit code 1 only if no valid cell could be made (P1 or P2 fail)."""
import argparse
import json
import subprocess
import sys
import time
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import label

import check_px
import id_pass
import regions
import style

HERE, OUT, WORK = id_pass.HERE, id_pass.OUT, id_pass.WORK
TONES = ('dark', 'mid', 'light', 'highlight')


def tones(light, up, T):
    """tone index 0..3 per sample"""
    t = (light >= T['mid']).astype(np.uint8) + (light >= T['light'])
    t[(light >= T['highlight']) & (up >= T['highlight_up_min'])] = 3
    return t


def columns(ids, tone, params):
    """palette column per sample: table[group][tone]"""
    table = np.zeros((256, len(TONES)), np.uint8)
    for name, g in params['code']['groups'].items():
        table[g] = [params['tone_to_column'][name][t] for t in TONES]
    return table[ids, tone]


def blocks(a, n):
    h, w = a.shape[0] // n, a.shape[1] // n
    return a.reshape(h, n, w, n).transpose(0, 2, 1, 3).reshape(h, w, n * n)


def downscale(ids, cols, n, params):
    """majority vote per n x n block: inside and group as PX2, then the column with most samples of that group"""
    group = id_pass.vote(ids, n, params['code']['groups'], params['min_cover'])
    mine = (blocks(ids, n) == group[..., None]) & (group[..., None] > 0)
    counts = np.stack([(mine & (blocks(cols, n) == c)).sum(-1) for c in range(8)])
    share = counts.max(0) / np.maximum(mine.sum(-1), 1)
    return group, np.where(group > 0, counts.argmax(0), 0).astype(np.uint8), share


def parts_per_pixel(ids, part, group, n, params):
    """(arm flag, depth in mm) per pixel, from the samples of the pixel's own group"""
    lo, hi = params['inner_line']['depth_range_mm']
    mine = (blocks(ids, n) == group[..., None]) & (group[..., None] > 0)
    count = np.maximum(mine.sum(-1), 1)
    arm = (mine & (blocks(part[..., 0], n) >= 128)).sum(-1) * 2 > count
    depth = lo + (hi - lo) / 255 * np.where(mine, blocks(part[..., 1], n), 0).sum(-1) / count
    return arm, depth


def hand_pixels(ids, part, group, n):
    """0, or the hand (1 left, 2 right) that most samples of the pixel's own group belong to"""
    mine = (blocks(ids, n) == group[..., None]) & (group[..., None] > 0)
    side = blocks(np.rint(part[..., 2] / 127.5).astype(np.uint8), n)
    count = np.stack([(mine & (side == s)).sum(-1) for s in (1, 2)])
    return np.where(count.max(0) * 2 > mine.sum(-1), count.argmax(0) + 1, 0)


def mitten_report(hand, opaque, behind=()):
    """per hand: pieces (4-connected) and 1 px gaps (a pixel outside the hand with the same hand on two opposite sides).
    behind: hands that may show 0 px, because the body hides them (side view: the far hand)"""
    says, ok = [], True
    for s, name in ((1, 'left'), (2, 'right')):
        m = hand == s
        p = np.pad(m, 1)
        gap = ~opaque & ((p[1:-1, :-2] & p[1:-1, 2:]) | (p[:-2, 1:-1] & p[2:, 1:-1]))
        pieces, gaps = label(m)[1], int(gap.sum())
        hidden = s in behind and not m.any()
        ok &= hidden or (pieces == 1 and gaps == 0)
        says.append(f'{name} hidden behind the body' if hidden else f'{name} {int(m.sum())} px, {pieces} piece(s), {gaps} gap px')
    return ok, '; '.join(says)


def wrist_points(ref, hand, v, angle, params):
    """(x, y) in cell px of both wrists: the middle of the vertices shared by hand and arm faces of this body"""
    W, floor, mm = params['canvas']['width_px'], params['canvas']['floor_px'], params['scale_mm_per_px']
    z0 = v[:regions.mhm.NB, 2].min()
    c, s = np.cos(np.radians(angle)), np.sin(np.radians(angle))
    rest = np.unique(ref['q'][hand == 0])
    out = []
    for side in (1, 2):
        x, y, z = v[np.intersect1d(np.unique(ref['q'][hand == side]), rest)].mean(0)
        out.append((W / 2 + (c * x - s * y) / mm, params['canvas']['height_px'] - floor - (z - z0) / mm))
    return out


def far_hands(v, ref, hand, angle, params):
    """hands (1 left, 2 right) more than depth_bias_mm farther from the camera than the other hand"""
    s, c = np.sin(np.radians(angle)), np.cos(np.radians(angle))
    y = [float((v[np.unique(ref['q'][hand == side])] @ np.array([s, c, 0.0])).mean()) for side in (1, 2)]
    return [side for side in (1, 2) if y[side - 1] - y[2 - side] > params['inner_line']['depth_bias_mm']]


def cleanup(group, col, passes):
    """a pixel whose same-group 4 neighbours (at least 3) all share one other column takes it"""
    for _ in range(passes):
        g, c = np.pad(group, 1), np.pad(col, 1)
        nb = [(g[1 + dy:g.shape[0] - 1 + dy, 1 + dx:g.shape[1] - 1 + dx], c[1 + dy:c.shape[0] - 1 + dy, 1 + dx:c.shape[1] - 1 + dx])
              for dx, dy in check_px.SIDES]
        same = np.stack([(ng == group) & (group > 0) for ng, _ in nb])
        vals = np.stack([nc for _, nc in nb]).astype(int)
        low, high = np.where(same, vals, 99).min(0), np.where(same, vals, -1).max(0)
        take = (same.sum(0) >= 3) & (low == high) & (low != col)
        col = np.where(take, low, col).astype(np.uint8)
    return col


def preview(cell, params):
    """coloured by palette rows alone, as the app does"""
    P, V, groups = params['palette'], params['preview'], params['code']['groups']
    table = check_px.load_rgba(check_px.ROOT / P['file'])
    rows = np.zeros(256, int)
    rows[groups['skin']] = P['skin_rows'][V['skin']]
    for name, r in P['outfit_rows'][V['outfit']].items():
        rows[groups[name]] = r
    img = np.full((*cell.shape[:2], 3), V['background'], np.uint8)
    inside = cell[..., 3] > 0
    img[inside] = table[rows[cell[..., 0]], cell[..., 1], :3][inside]
    k = V['scale']
    return Image.fromarray(img.repeat(k, 0).repeat(k, 1))


def red(png):
    return np.array(Image.open(png).convert('RGBA'))[..., 0] / 255


def main():
    t0 = time.time()
    params = json.loads((HERE / 'params.json').read_text(encoding='utf-8'))
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--body', default='M22')
    ap.add_argument('--style', default='tshirt_shorts')
    ap.add_argument('--angles', default=str(params['view']['angles_deg']['front']))
    args = ap.parse_args()
    angles = [float(a) for a in args.angles.split(',')]
    groups, n = params['code']['groups'], params['supersample']
    WORK.mkdir(parents=True, exist_ok=True)

    ref = regions.reference()
    body = id_pass.GRID / args.body
    assert np.array_equal(np.load(body / 'parts.npz')['q'], ref['q']), f'{args.body}: not the shared mesh'
    arm = (ref['arm'] >= params['inner_line']['arm_weight']) & (ref['t'] >= params['inner_line']['from_t'])
    hand = (ref['arm'] >= params['regions']['arm_weight']) & (ref['t'] >= params['hand']['from_t'])
    hand = np.where(hand, np.where(ref['c'][:, 0] > 0, 1, 2), 0)
    np.savez_compressed(WORK / 'labels_px.npz', arm=arm, hand=hand, **{args.style: regions.face_groups(ref, params['styles'][args.style], params)})
    names = [f'{args.body}_{args.style}_a{int(a):03d}' for a in angles]
    views = [dict(angle=a, png=str(WORK / f'{m}_ids.png'), light_png=str(WORK / f'{m}_light.png'), up_png=str(WORK / f'{m}_up.png'), part_png=str(WORK / f'{m}_part.png'))
             for a, m in zip(angles, names)]
    for v in views:
        for key in ('png', 'light_png', 'up_png', 'part_png'):
            Path(v[key]).unlink(missing_ok=True)
    job = dict(labels=str(WORK / 'labels_px.npz'), counts=str(WORK / 'counts_px.json'), groups=groups,
               items=[dict(key=f'{args.body}/{args.style}', parts=str(body / 'parts.npz'), style=args.style, views=views)],
               colours=dict(zip(groups, id_pass.PURE)), canvas=params['canvas'], scale_mm_per_px=params['scale_mm_per_px'],
               supersample=n, light=params['light'], depth_range_mm=params['inner_line']['depth_range_mm'])
    (WORK / 'job_px.json').write_text(json.dumps(job, indent=1), encoding='utf-8')
    run = subprocess.run([str(id_pass.BLENDER), '-b', '-P', str(HERE / 'blender_id.py'), '--', str(WORK / 'job_px.json')], capture_output=True, text=True)
    if run.returncode or not all(Path(v['part_png']).is_file() for v in views):
        print(run.stdout[-3000:], run.stderr[-3000:])
        return 1
    t_blender = time.time() - t0

    # body height: from the mesh itself (option M bodies are saved in mm, floor = lowest vertex)
    verts = np.load(body / 'parts.npz')['v'].astype(float)
    z = verts[:regions.mhm.NB, 2]
    height_mm = float(z.max() - z.min())
    failed = False
    for name, v in zip(names, views):
        ids = id_pass.decode(v['png'], groups)
        cols = columns(ids, tones(red(v['light_png']), red(v['up_png']), params['tones']), params)
        group, col, share = downscale(ids, cols, n, params)
        col = cleanup(group, col, params['cleanup_passes'])
        part = np.array(Image.open(v['part_png']).convert('RGBA'))
        opaque = group > 0
        arm_px, depth = parts_per_pixel(ids, part, group, n, params)
        hands = hand_pixels(ids, part, group, n)
        group, col = style.apply(group, col, arm_px, depth, params)
        cell = np.zeros((*group.shape, 4), np.uint8)
        cell[..., 0], cell[..., 1], cell[..., 3] = group, col, np.where(opaque, 255, 0)
        result = check_px.check(cell, params, height_mm, arm=arm_px & opaque, wrists=wrist_points(ref, hand, verts, v['angle'], params))
        if not (result['P1'][0] and result['P2'][0]):
            print(f'{name}: NOT WRITTEN: {result["P1"][1]}; {result["P2"][1]}')
            failed = True
            continue
        Image.fromarray(cell).save(OUT / f'{name}_cell.png')
        preview(cell, params).save(OUT / f'{name}_preview.png')
        print(f'{name}_cell.png: {int(((share < 0.6) & opaque).sum())} of {int(opaque.sum())} px decided by under 60 % of samples')
        for key, (ok, text) in result.items():
            print(f"  {key} {check_px.NAMES[key]:22} {'INFO' if ok is None else 'PASS' if ok else 'FAIL'}  {text}")
        ok, text = mitten_report(hands, opaque, far_hands(verts, ref, hand, v['angle'], params))
        print(f"  {'M':2} {'mitten hands':22} {'PASS' if ok else 'FAIL'}  {text}")
    print(f'RUN TIME {time.time() - t0:.1f} s (Blender {t_blender:.1f} s), {len(angles)} view(s)')
    return int(failed)


if __name__ == '__main__':
    sys.exit(main())
