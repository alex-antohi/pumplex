"""Ticket 13: write a finished body (the output of build) as a skeleton file in the full format of the lift engine
(blender/engine/skeletons/<body>.json, made by blender/engine/skeleton.py). The engine reads it unchanged (fk.load_skeleton, fk.prepare).

Units and axes are those of the old files: 1 unit = 1 cube (the old files: 1 px = 1 voxel), X right (L = -X), Y back (the face is -Y), Z up, sole at z = -142.
Only the L side is stored for parts with 2 sides (box, voxels); the engine mirrors it. Nothing here changes the body.

Run from docs/moodboard/lifter-3d:   uv run --with numpy --with scipy --with pillow python -B -m style_rule.skeleton_file
Writes style_rule/skeletons/<code>.json for the 8 corners (the code is sex, fat, muscle: M04 = muscle 4, fat 0).
"""
import json
import math
import os

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'skeletons')
NECK_ROWS = 6           # as in engine/skeleton.py: head_px = the rows of the head part minus 6 (the chin is about 6 rows over the neck joint)
SHOULDER_BALL = 7.0     # engine/joints.json: "upper arm on the shoulder ball (ball r = 7)": the cubes of the upper arm in this ball are the shoulder cap
CORNERS = [(s, 175, m, f) for s in 'MF' for m in (0, 4) for f in (0, 4)]      # (sex, height cm, muscle, fat)
TWO_SIDES = ('shoulder_cap', 'upper_arm', 'forearm', 'hand', 'thigh', 'shin', 'shoe')
# engine part name -> style rule part name (the engine's chest / belly / pelvis are the trunk cut at the heights of j_chest and j_belt)
OF = dict(head='head', upper_arm='upper_arm_L', forearm='forearm_L', hand='fist_L', thigh='thigh_L', shin='shin_L', shoe='boot_L')


def code(body):
    """the body code of GLOSSARY.md: sex, fat, muscle (M04 = muscle 4, fat 0)"""
    return '%s%d%d' % (body['sex'], round(body['fat']), round(body['muscle']))


def _box(c):
    """the box of cubes c (n x 3): a cube (x, y, z) fills x..x+1"""
    lo, hi = c.min(0), c.max(0) + 1
    return {a: [float(lo[i]), float(hi[i])] for i, a in enumerate('xyz')}


def _mirror(v):
    return [-v[0], v[1], v[2]]


def _dist(a, b):
    return math.sqrt(sum((a[i] - b[i]) ** 2 for i in range(3)))


def trunk_parts(body):
    """the trunk cubes cut into the engine's chest (over j_chest), belly (between j_belt and j_chest) and pelvis (under j_belt), by the height of the cube centre"""
    c = body['parts']['trunk']['cubes']
    zc = c[:, 2] + 0.5
    jb, jc = body['joints']['j_belt'][2], body['joints']['j_chest'][2]
    return dict(chest=c[zc >= jc], belly=c[(zc >= jb) & (zc < jc)], pelvis=c[zc < jb])


def skeleton(body):
    """the skeleton of one finished body, as a dict (the content of the json file)"""
    P, J0 = body['parts'], body['joints']
    # ---- joints: the 17 of the style rule, plus the 5 the engine reads (arms_root, scapula, forearm twist) ----
    j = {k: list(v) for k, v in J0.items() if k != 'head'}
    j['arms_root'] = [0.0, J0['shoulder_L'][1], J0['shoulder_L'][2]]
    for s in 'LR':
        j['scapula_' + s] = list(J0['shoulder_' + s])
        j['forearm_twist_' + s] = list(J0['elbow_' + s])
    j['head'] = list(J0['head'])
    # ---- landmarks: toe (sole + 1, 0.5 in front of the boot, as in the old files), fingertip (bottom of the fist, under the wrist), head top ----
    lm = {}
    boot, fist, head = P['boot_L']['cubes'], P['fist_L']['cubes'], P['head']['cubes']
    front = boot[boot[:, 1] == boot[:, 1].min()]
    lm['toe_L'] = [float(front[:, 0].mean() + 0.5), float(boot[:, 1].min() - 0.5), float(boot[:, 2].min() + 1)]
    lm['fingertip_L'] = [J0['wrist_L'][0], J0['wrist_L'][1], float(fist[:, 2].min())]
    top = head[head[:, 2] == head[:, 2].max()]
    lm['head_top'] = [0.0, float((top[:, 1].min() + top[:, 1].max() + 1) / 2), float(head[:, 2].max() + 1)]
    lm['toe_R'] = _mirror(lm['toe_L'])
    lm['fingertip_R'] = _mirror(lm['fingertip_L'])
    # ---- bones ----
    bones = {}
    for n, a, b in [('spine_belt', 'pelvis', 'j_belt'), ('spine_chest', 'j_belt', 'j_chest'), ('neck', 'j_chest', 'neck')]:
        bones[n] = [a, b, _dist(j[a], j[b])]
    bones['head'] = ['neck', 'head_top', _dist(j['neck'], lm['head_top'])]
    for s in 'LR':
        for n, a, b in [('pelvis_half', 'pelvis', 'hip_' + s), ('clavicle', 'j_chest', 'scapula_' + s), ('upper_arm', 'shoulder_' + s, 'elbow_' + s), ('forearm', 'elbow_' + s, 'wrist_' + s),
                        ('thigh', 'hip_' + s, 'knee_' + s), ('shin', 'knee_' + s, 'ankle_' + s)]:
            bones[n + '_' + s] = [a, b, _dist(j[a], j[b])]
        bones['hand_' + s] = ['wrist_' + s, 'fingertip_' + s, _dist(j['wrist_' + s], lm['fingertip_' + s])]
        bones['foot_' + s] = ['ankle_' + s, 'toe_' + s, _dist(j['ankle_' + s], lm['toe_' + s])]
    # ---- parts: box (cubes) and voxels (the number of cubes) ----
    cubes = {k: P[v]['cubes'] for k, v in OF.items()}
    cubes.update(trunk_parts(body))
    ua = cubes['upper_arm']
    ball = np.array(j['shoulder_L'])
    cubes['shoulder_cap'] = ua[np.linalg.norm(ua + 0.5 - ball, axis=1) <= SHOULDER_BALL]
    order = ['head', 'chest', 'belly', 'pelvis', 'shoulder_cap', 'upper_arm', 'forearm', 'hand', 'thigh', 'shin', 'shoe']
    parts = {}
    for k in order:
        c = cubes[k]
        parts[k] = {'box': _box(c), 'voxels': int(len(c)), 'voxel_source': 'cube count of the style rule body', 'sides': 2 if k in TWO_SIDES else 1}
    parts['shoulder_cap']['note'] = 'ball shared with upper_arm: not counted in the total'
    # ---- centre of mass and total: from every cube of the body (cube centres) ----
    allc = np.concatenate([p['cubes'] for p in P.values()]) + 0.5
    com = allc.mean(0)
    total = int(len(allc))
    # ---- metrics: the same fields as the old files ----
    ch, be = cubes['chest'], cubes['belly']
    chest_rows, belly_rows = len(np.unique(ch[:, 2])), len(np.unique(be[:, 2]))
    metrics = {'height': round(lm['head_top'][2] - lm['toe_L'][2], 2), 'head_px': int(np.ptp(head[:, 2]) + 1 - NECK_ROWS), 'head_w': int(np.ptp(head[:, 0]) + 1),
               'shoulder_joint_width': round(j['shoulder_R'][0] - j['shoulder_L'][0], 2), 'upper_arm': round(bones['upper_arm_L'][2], 2), 'forearm': round(bones['forearm_L'][2], 2),
               'hand': round(bones['hand_L'][2], 2), 'hip_to_hip': round(j['hip_R'][0] - j['hip_L'][0], 2), 'thigh': round(bones['thigh_L'][2], 2), 'shin': round(bones['shin_L'][2], 2),
               'foot': round(bones['foot_L'][2], 2), 'arm_reach': round(_dist(j['shoulder_L'], lm['fingertip_L']), 2),
               'arm_to_wrist': round(bones['upper_arm_L'][2] + bones['forearm_L'][2], 2), 'torso_chest_rows': chest_rows, 'torso_belly_rows': belly_rows,
               'cut_row': chest_rows - 1, 'chest_width': int(np.ptp(ch[:, 0]) + 1)}
    fat, muscle = round(body['fat']), round(body['muscle'])
    return {'id': code(body), 'sex': body['sex'], 'fat': fat, 'muscle': muscle, 'cell': [fat, muscle], 'height_cm': body['height_cm'],
            'source': 'style_rule.skeleton_file from build(%r, %s, %s, %s)' % (body['sex'], body['height_cm'], body['muscle'], body['fat']),
            'frame': 'X right (L = -X), Y back (face -Y), Z up, 1 unit = 1 cube; sole at z = -142',
            'joints': {k: [round(c, 4) for c in v] for k, v in j.items()}, 'landmarks': {k: [round(c, 4) for c in v] for k, v in lm.items()},
            'bones': {k: {'from': v[0], 'to': v[1], 'length': round(v[2], 4)} for k, v in bones.items()},
            'parts': parts, 'total_voxels': total, 'com': [round(float(c), 2) for c in com], 'metrics': metrics,
            'rules_used': {'trunk_cut': 'chest = trunk cubes with centre over j_chest, belly = between j_belt and j_chest, pelvis = under j_belt',
                           'shoulder_cap': 'upper arm cubes within %g of the shoulder joint' % SHOULDER_BALL, 'hand': 'the fist part', 'shoe': 'the boot part',
                           'head_px': 'head rows - %d' % NECK_ROWS, 'sides': 'L side stored; R = mirror (x -> -x)'},
            'flags': [], 'rest_abduction_deg': round(float(body['rest_abduction_deg']), 4)}


def write(body, folder=OUT):
    """write the skeleton of one body to <folder>/<code>.json; returns the path"""
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, code(body) + '.json')
    with open(path, 'w') as f:
        json.dump(skeleton(body), f, indent=1)
    return path


def write_corners(folder=OUT):
    from . import build
    return [write(build(*spec), folder) for spec in CORNERS]


if __name__ == '__main__':
    for p in write_corners():
        print(p)
