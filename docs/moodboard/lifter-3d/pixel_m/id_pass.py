"""ID pass: every pixel of an option M body gets its group (skin, top, bottom, shoes).

    uv run --with numpy --with scipy --with pillow python id_pass.py [--bodies M22,M00,M44] [--styles a,b] [--angles 0]

Writes per body x style x angle: out/<body>_<style>_a<angle>_id.png (12 mm per px; R = group code, A = 255 inside) and
_view.png (scaled up, one colour per group); the supersampled renders stay in out/work/. Exit code 1 if a check fails:
a pixel without a group, or face counts per region that differ between bodies."""
import argparse
import json
import os
import subprocess
import sys
import time
from pathlib import Path

import numpy as np
from PIL import Image

import regions

HERE = Path(__file__).resolve().parent
OUT, WORK = HERE / 'out', HERE / 'out' / 'work'
GRID = HERE.parent / 'bodygen_m' / 'out' / 'grid'
BLENDER = Path(os.environ['LOCALAPPDATA']) / 'Programs/Blender/blender-5.3.1-windows-x64/blender.exe'
PURE = [(1, 0, 0), (0, 1, 0), (0, 0, 1), (1, 1, 0)]      # render colours of the groups, only to tell them apart


def decode(png, groups):
    """supersampled render -> group code per sample, 0 = background"""
    a = np.array(Image.open(png).convert('RGBA')).astype(int)
    inside = a[..., 3] >= 128
    dist = np.stack([np.abs(a[..., :3] - np.array(c) * 255).sum(-1) for c in PURE[:len(groups)]])
    assert not (inside & (dist.min(0) > 8)).any(), f'{png}: a sample that is no group colour'
    return np.where(inside, np.array(list(groups.values()))[dist.argmin(0)], 0)


def vote(samples, n, groups, min_cover):
    """n x n samples -> one pixel: inside when >= min_cover of them are, then the group with most samples"""
    h, w = samples.shape[0] // n, samples.shape[1] // n
    blocks = samples.reshape(h, n, w, n).transpose(0, 2, 1, 3).reshape(h, w, n * n)
    counts = np.stack([(blocks == g).sum(-1) for g in groups.values()])
    inside = counts.sum(0) >= min_cover * n * n
    return np.where(inside, np.array(list(groups.values()))[counts.argmax(0)], 0).astype(np.uint8)


def view_picture(ids, params):
    """RGB, scaled up, one colour per group"""
    V = params['id_view']
    img = np.full((*ids.shape, 3), V['background'], np.uint8)
    for name, g in params['code']['groups'].items():
        img[ids == g] = V['colours'][name]
    k = V['scale']
    return Image.fromarray(img.repeat(k, 0).repeat(k, 1))


def main():
    t0 = time.time()
    params = json.loads((HERE / 'params.json').read_text(encoding='utf-8'))
    all_styles = [s for s in params['styles'] if s != 'note']
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--bodies', default='M22,M00,M44')
    ap.add_argument('--styles', default=','.join(all_styles))
    ap.add_argument('--angles', default=str(params['view']['angles_deg']['front']))
    args = ap.parse_args()
    bodies, styles = args.bodies.split(','), args.styles.split(',')
    angles = [float(a) for a in args.angles.split(',')]
    groups = params['code']['groups']
    WORK.mkdir(parents=True, exist_ok=True)

    ref = regions.reference()
    labels = {s: regions.face_groups(ref, params['styles'][s], params) for s in styles}
    np.savez_compressed(WORK / 'labels.npz', **labels)
    items, names = [], []
    for body in bodies:
        parts = GRID / body / 'parts.npz'
        assert np.array_equal(np.load(parts)['q'], ref['q']), f'{body}: not the shared mesh'
        for style in styles:
            views = [dict(angle=a, png=str(WORK / f'{body}_{style}_a{int(a):03d}.png'), name=f'{body}_{style}_a{int(a):03d}') for a in angles]
            for v in views:
                Path(v['png']).unlink(missing_ok=True)
            items.append(dict(key=f'{body}/{style}', parts=str(parts), style=style, views=views))
            names += [(v['name'], v['png']) for v in views]
    job = dict(labels=str(WORK / 'labels.npz'), counts=str(WORK / 'counts.json'), items=items, groups=groups,
               colours=dict(zip(groups, PURE)), canvas=params['canvas'], scale_mm_per_px=params['scale_mm_per_px'],
               supersample=params['supersample'])
    (WORK / 'job.json').write_text(json.dumps(job, indent=1), encoding='utf-8')
    run = subprocess.run([str(BLENDER), '-b', '-P', str(HERE / 'blender_id.py'), '--', str(WORK / 'job.json')], capture_output=True, text=True)
    if run.returncode or not all(Path(p).is_file() for _, p in names):
        print(run.stdout[-3000:], run.stderr[-3000:])
        return 1

    failed = False
    for name, png in names:
        ids = vote(decode(png, groups), params['supersample'], groups, params['min_cover'])
        cell = np.zeros((*ids.shape, 4), np.uint8)
        cell[..., 0], cell[..., 3] = ids, np.where(ids > 0, 255, 0)
        Image.fromarray(cell).save(OUT / f'{name}_id.png')
        view_picture(ids, params).save(OUT / f'{name}_view.png')
        cut = ids[0].any() or ids[-1].any() or ids[:, 0].any() or ids[:, -1].any()
        rows = np.nonzero(ids.any(1))[0]
        per = ', '.join(f'{n} {int((ids == g).sum())}' for n, g in groups.items())
        bad = int(((ids > 0) & ~np.isin(ids, list(groups.values()))).sum())
        print(f'{name}: {int((ids > 0).sum())} body px ({per}), {bad} without a group, rows {rows[0]}..{rows[-1]}'
              f'{"  CUT BY THE CANVAS" if cut else ""}')
        failed |= bool(cut or bad)

    for style in styles:        # all bodies of one style side by side
        for a in angles:
            tiles = [Image.open(OUT / f'{b}_{style}_a{int(a):03d}_view.png') for b in bodies]
            sheet = Image.new('RGB', (sum(t.width for t in tiles) + 6 * (len(tiles) - 1), tiles[0].height), 'white')
            for i, t in enumerate(tiles):
                sheet.paste(t, (i * (t.width + 6), 0))
            sheet.save(OUT / f'sheet_{style}_a{int(a):03d}.png')

    counts = json.loads((WORK / 'counts.json').read_text(encoding='utf-8'))
    for style in styles:
        first = counts[f'{bodies[0]}/{style}']
        same = all(counts[f'{b}/{style}'] == first for b in bodies)
        print(f'faces {style} (subdivided): {first}; same on {", ".join(bodies)}: {"yes" if same else "NO"}')
        failed |= not same
    print(f'RUN TIME {time.time() - t0:.1f} s; {"FAIL" if failed else "PASS"}')
    return int(failed)


if __name__ == '__main__':
    sys.exit(main())
