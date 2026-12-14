"""The old M04's look on the new muscular lean body (option M: M40 = muscle 4, fat 0). Step 1: shape.

    uv run --with numpy --with scipy --with scikit-image --with pillow python m04.py

Head, forearms, hands and shoes are the old M04's own meshes (m04/old_parts.npz, from ../blender/lifter_base3.blend);
torso, upper arms and legs are the option M body, a little shorter so that the figure stays 142 px tall.
Writes out/m04/<name>_cell.png and _preview.png per angle and out/m04/data.js for check_m04.html."""
import base64
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import check_px
import id_pass
import pixelize
import regions
import style

HERE, WORK, OUT = id_pass.HERE, id_pass.WORK, id_pass.OUT / 'm04'
BODY, STYLE, ANGLES = 'M40', 'tshirt_shorts', (0, 45, 90)
WIDTH_PX = 96                        # wider than params canvas: the old forearms and hands reach further out
HEAD_PX, TALL_PX = 29, 142           # the old head, and the whole figure
FOOT_CUT_MM = 200                    # body faces below this go: the old boot covers them


def place(body, k, mm):
    """the old parts (px, floor -142) on the new body's joints (px, floor 0) -> Blender metres"""
    old = np.load(HERE / 'm04' / 'old_parts.npz')
    joints = {j['name']: np.array([j['x'], j['y'], j['z'] * k]) / mm
              for j in json.loads((body / 'body.json').read_text(encoding='utf-8'))['joints']}
    out = {name: old[name] for name in old.files}
    out['head_v'] = old['head_v'] + [0, joints['neck'][1] - 0.5, 34 + joints['neck'][2]]
    for key, sign in (('a', -1), ('b', 1)):
        side = 'L' if np.sign(joints['elbow_L'][0]) == sign else 'R'
        elbow, wrist = joints['elbow_' + side], joints['wrist_' + side]
        e0, w0 = np.array([35 * sign, 0, -63]), np.array([35.5 * sign, 0, -82])
        u0, u = w0 - e0, wrist - elbow
        n0, n = u0 / np.linalg.norm(u0), u / np.linalg.norm(u)
        c, a = n0 @ n, np.cross(n0, n)
        K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
        R = np.eye(3) + K + K @ K / (1 + c)                                   # turns the old forearm axis onto the new one
        stretch = np.eye(3) + (np.linalg.norm(u) / np.linalg.norm(u0) - 1) * np.outer(n0, n0)
        out[f'fore_{key}_v'] = elbow + (old[f'fore_{key}_v'] - e0) @ (R @ stretch).T
        out[f'hand_{key}_v'] = wrist + (old[f'hand_{key}_v'] - w0) @ R.T
        ankle = joints['ankle_' + side]
        out[f'shoe_{key}_v'] = old[f'shoe_{key}_v'] - [12 * sign, 0, -142] + [ankle[0], ankle[1], 0]
    for name in out:
        if name.endswith('_v'):
            out[name] = (out[name] * mm / 1000).astype(np.float32)
    return out


def main():
    params = json.loads((HERE / 'params.json').read_text(encoding='utf-8'))
    groups, n, mm = params['code']['groups'], params['supersample'], params['scale_mm_per_px']
    params['canvas'] = dict(params['canvas'], width_px=WIDTH_PX)
    WORK.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    ref = regions.reference()
    body = id_pass.GRID / BODY
    parts = np.load(body / 'parts.npz')
    assert np.array_equal(parts['q'], ref['q']), f'{BODY}: not the shared mesh'
    verts = parts['v'].astype(float)
    z = verts[:regions.mhm.NB, 2]
    height_mm, floor = float(z.max() - z.min()), float(z.min())
    assert abs(floor) < 2, f'floor at {floor} mm'
    neck = next(j for j in json.loads((body / 'body.json').read_text(encoding='utf-8'))['joints'] if j['name'] == 'neck')
    k = (TALL_PX - HEAD_PX) * mm / neck['z']
    np.savez_compressed(WORK / 'parts_m04.npz', **place(body, k, mm))

    centre = verts[ref['q']].mean(1)
    limb = ref['arm'] >= params['regions']['arm_weight']
    cut = (~limb & (centre[:, 2] > neck['z'])) | (limb & (ref['t'] >= 1.0)) | (~limb & (centre[:, 2] < FOOT_CUT_MM))
    arm = (ref['arm'] >= params['inner_line']['arm_weight']) & (ref['t'] >= params['inner_line']['from_t'])
    np.savez_compressed(WORK / 'labels_m04.npz', arm=arm, hand=np.where(cut, 3, 0),
                        **{STYLE: regions.face_groups(ref, params['styles'][STYLE], params)})
    spec = dict(npz=str(WORK / 'parts_m04.npz'), k=k,
                parts=[['head', 'skin', 0, 0], ['fore_a', 'skin', 0, 1], ['fore_b', 'skin', 0, 1],
                       ['hand_a', 'skin', 2, 1], ['hand_b', 'skin', 1, 1], ['shoe_a', 'shoes', 0, 0], ['shoe_b', 'shoes', 0, 0]])
    names = [f'{BODY}_blocky_a{a:03d}' for a in ANGLES]
    views = [dict(angle=a, png=str(WORK / f'{m}_ids.png'), light_png=str(WORK / f'{m}_light.png'),
                  up_png=str(WORK / f'{m}_up.png'), part_png=str(WORK / f'{m}_part.png')) for a, m in zip(ANGLES, names)]
    for v in views:
        for key in ('png', 'light_png', 'up_png', 'part_png'):
            Path(v[key]).unlink(missing_ok=True)
    job = dict(labels=str(WORK / 'labels_m04.npz'), counts=str(WORK / 'counts_m04.json'), groups=groups,
               items=[dict(key='m04', parts=str(body / 'parts.npz'), style=STYLE, views=views, blocky=spec)],
               colours=dict(zip(groups, id_pass.PURE)), canvas=params['canvas'], scale_mm_per_px=mm,
               supersample=n, light=params['light'], depth_range_mm=params['inner_line']['depth_range_mm'])
    (WORK / 'job_m04.json').write_text(json.dumps(job, indent=1), encoding='utf-8')
    run = subprocess.run([str(id_pass.BLENDER), '-b', '-P', str(HERE / 'blender_id.py'), '--', str(WORK / 'job_m04.json')], capture_output=True, text=True)
    if run.returncode or not all(Path(v['part_png']).is_file() for v in views):
        sys.exit(run.stdout[-3000:] + run.stderr[-3000:])

    cells, checks, failed = {}, {}, False
    for angle, name in zip(ANGLES, names):
        ids = id_pass.decode(WORK / f'{name}_ids.png', groups)
        light, up = pixelize.red(WORK / f'{name}_light.png'), pixelize.red(WORK / f'{name}_up.png')
        cols = pixelize.columns(ids, pixelize.tones(light, up, params['tones']), params)
        group, col, _ = pixelize.downscale(ids, cols, n, params)
        col = pixelize.cleanup(group, col, params['cleanup_passes'])
        partpass = np.array(Image.open(WORK / f'{name}_part.png').convert('RGBA'))
        opaque = group > 0
        arm_px, depth = pixelize.parts_per_pixel(ids, partpass, group, n, params)
        group, col = style.apply(group, col, arm_px, depth, params)
        cell = np.zeros((*group.shape, 4), np.uint8)
        cell[..., 0], cell[..., 1], cell[..., 3] = group, col, np.where(opaque, 255, 0)
        Image.fromarray(cell).save(OUT / f'{name}_cell.png')
        pixelize.preview(cell, params).save(OUT / f'{name}_preview.png')
        result = check_px.check(cell, params, height_mm)
        bad = [key for key, (ok, _) in result.items() if ok is False]
        failed |= bool(bad)
        checks[f'a{angle:03d}'] = 'FAIL ' + ' '.join(bad) if bad else 'P1-P5 PASS'
        cut_off = opaque[0].any() or opaque[-1].any() or opaque[:, 0].any() or opaque[:, -1].any()
        print(f'{name}: {checks[f"a{angle:03d}"]}; {result["P5"][1]}' + ('  CUT BY THE CANVAS' if cut_off else '')
              + ''.join(f'\n    {key} {result[key][1]}' for key in bad))
        cells[f'a{angle:03d}'] = base64.b64encode(np.dstack([cell[..., 0], cell[..., 1], opaque.astype(np.uint8)]).tobytes()).decode()

    palette = check_px.load_rgba(check_px.ROOT / params['palette']['file'])
    data = dict(w=params['canvas']['width_px'], h=params['canvas']['height_px'], angles=list(ANGLES),
                palette=dict(w=palette.shape[1], h=palette.shape[0], rgba=base64.b64encode(palette.tobytes()).decode()),
                skins=params['palette']['skin_rows'], outfits=params['palette']['outfit_rows'], cells=cells, checks=checks)
    (OUT / 'data.js').write_text('window.DATA = ' + json.dumps(data) + ';\n', encoding='utf-8')
    return int(failed)


if __name__ == '__main__':
    sys.exit(main())
