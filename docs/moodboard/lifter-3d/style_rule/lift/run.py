"""Ticket 14: solve the barbell curl on the 8 corners and run the engine's checks on the new bodies.

From docs/moodboard/lifter-3d/:
    uv run --with numpy --with scipy python -B style_rule/lift/run.py          solve + check all 8 -> results.json
    uv run --with numpy --with scipy python -B style_rule/lift/run.py render   moving pictures of M04, F44, M44 and F00 -> frames/ (needs the solve)

This file builds the bodies (needs scipy) and writes their cubes to work/<code>.npz, then starts one Blender (solve_blender.py or render_blender.py).
The engine, the rules and the skeleton files are only read."""
import json
import os
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
RULE = os.path.dirname(HERE)
LIFTER = os.path.dirname(RULE)
sys.path.insert(0, LIFTER)
from style_rule import build, skeleton_file as SF          # noqa: E402
from style_rule.render import render as R                  # noqa: E402

WORK = os.path.join(HERE, 'work')


def engine_parts(body):
    """the body's cubes under the engine's part names (the same cut as the skeleton file)"""
    P, J = body['parts'], body['joints']
    out = {'head': (P['head']['cubes'], P['head']['codes'])}
    t = P['trunk']
    zc = t['cubes'][:, 2] + 0.5
    jb, jc = J['j_belt'][2], J['j_chest'][2]
    for name, m in (('chest', zc >= jc), ('belly', (zc >= jb) & (zc < jc)), ('pelvis', zc < jb)):
        out[name] = (t['cubes'][m], t['codes'][m])
    for s in 'LR':
        for engine, rule in (('upper_arm', 'upper_arm'), ('forearm', 'forearm'), ('hand', 'fist'), ('thigh', 'thigh'), ('shin', 'shin'), ('shoe', 'boot')):
            p = P['%s_%s' % (rule, s)]
            out['%s_%s' % (engine, s)] = (p['cubes'], p['codes'])
        ua = P['upper_arm_' + s]
        m = np.linalg.norm(ua['cubes'] + 0.5 - np.array(J['shoulder_' + s]), axis=1) <= SF.SHOULDER_BALL
        out['shoulder_cap_' + s] = (ua['cubes'][m], ua['codes'][m])
    return out


def export_bodies():
    os.makedirs(WORK, exist_ok=True)
    for spec in SF.CORNERS:
        body = build(*spec)
        code = SF.code(body)
        with open(os.path.join(RULE, 'skeletons', code + '.json'), encoding='utf-8') as fh:
            stored = json.load(fh)
        fresh = json.loads(json.dumps(SF.skeleton(body)))
        same = all(stored[k] == fresh[k] for k in ('joints', 'parts', 'total_voxels'))
        arrays = {'meta': np.array(json.dumps({'code': code, 'skeleton_file_matches_body': same, 'joints': body['joints']}))}
        for name, (cubes, codes) in engine_parts(body).items():
            arrays['cubes:' + name] = cubes.astype(np.int32)
            arrays['codes:' + name] = codes.astype(np.uint8)
        np.savez_compressed(os.path.join(WORK, code + '.npz'), **arrays)
        print('built', code, 'skeleton file matches' if same else 'SKELETON FILE DIFFERS', flush=True)


def blender(script, args):
    R.wait_for_blender()
    run = subprocess.run([R.blender_exe(), '-b', '--python-exit-code', '1', '-P', os.path.join(HERE, script), '--'] + args)
    if run.returncode:
        sys.exit('%s failed' % script)


if __name__ == '__main__':
    args = sys.argv[1:]
    export_bodies()
    if args[:1] == ['render']:
        blender('render_blender.py', args[1:] or ['M04', 'F44', 'M44', 'F00'])
    else:
        blender('solve_blender.py', args or [SF.code({'sex': s, 'muscle': m, 'fat': f}) for s, _, m, f in SF.CORNERS])
