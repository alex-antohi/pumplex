"""Ticket 13: the skeleton file of the 8 corner bodies. The engine's loader and prepare step read it (numpy only, no Blender);
every joint lies inside its part; the part boxes hold their cubes; voxel counts are cube counts; left and right are mirrored."""
import json
import os
import sys
import tempfile
import unittest

import numpy as np

from .common import LIFTER, CORNERS, body
from .. import skeleton_file as sf

sys.path.insert(0, os.path.join(LIFTER, 'blender', 'engine'))
import fk      # noqa: E402  (the engine's own module: plain numpy)

# the engine part (name in the file) that holds each joint; both neighbours at a joint
HOLDS = dict(pelvis=('pelvis',), j_belt=('pelvis', 'belly'), j_chest=('belly', 'chest'), neck=('head', 'chest'), head=('head',), arms_root=('chest', 'upper_arm'),
             shoulder=('upper_arm',), scapula=('upper_arm',), elbow=('upper_arm', 'forearm'), forearm_twist=('upper_arm', 'forearm'), wrist=('forearm', 'hand'),
             hip=('pelvis', 'thigh'), knee=('thigh', 'shin'), ankle=('shin', 'shoe'))
PELVIS_GAP = 3      # cubes: the pelvis joint is in the gap of the crotch, under the first trunk row (as in test_skeleton.py)


def _load(path):
    with open(path) as f:
        return json.load(f)


def split(name):
    return (name[:-2], name[-2:]) if name[-2:] in ('_L', '_R') else (name, '')


def in_box(p, box, below=0.0):
    lo = np.array([box[a][0] for a in 'xyz']) - [0, 0, below]
    hi = np.array([box[a][1] for a in 'xyz'])
    return bool(((np.array(p) >= lo - 1e-6) & (np.array(p) <= hi + 1e-6)).all())


def sides(box):
    """the box of the R side from the L side"""
    return {'x': [-box['x'][1], -box['x'][0]], 'y': box['y'], 'z': box['z']}


class SkeletonFile(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.dir = tempfile.TemporaryDirectory()
        cls.files = {}
        for spec in CORNERS:
            b = body(*spec)
            cls.files[spec] = (b, sf.write(b, cls.dir.name))

    @classmethod
    def tearDownClass(cls):
        cls.dir.cleanup()

    def each(self):
        for self.spec, (b, path) in self.files.items():
            yield b, path, _load(path)

    def test_eight_files_with_their_codes(self):
        self.assertEqual(sorted(os.path.basename(p) for _, p in self.files.values()), sorted(c + '.json' for c in ('M00', 'M04', 'M40', 'M44', 'F00', 'F04', 'F40', 'F44')))

    def test_the_engine_loads_and_prepares_the_file(self):
        for b, path, raw in self.each():
            sk = fk.load_skeleton(path)
            self.assertEqual(sk['id'], os.path.basename(path)[:-5])
            for k in ('J', 'LM', 'part_centre', 'part_weight', 'com_rest_parts'):
                self.assertIn(k, sk)
            r = fk.fk(sk, {})                          # the rest pose: no joint limit is hit, the parts keep their place, the centre of mass is the rest one
            self.assertEqual(r['violations'], [], self.spec)
            self.assertLess(np.abs(r['com'] - sk['com_rest_parts']).max(), 1e-6, self.spec)
            self.assertLess(np.abs(r['com'] - np.array(sk['com'])).max(), 1.5, self.spec)    # the box centres give nearly the cube centre of mass
            for k, v in sk['J'].items():
                if k in r['joints']:
                    self.assertLess(np.abs(r['joints'][k] - v).max(), 1e-9, k)

    def test_the_file_has_every_field_of_an_old_one(self):
        with open(os.path.join(LIFTER, 'blender', 'engine', 'skeletons', 'M04.json')) as f:
            old = json.load(f)
        for b, path, raw in self.each():
            self.assertEqual(set(raw) - {'height_cm', 'rest_abduction_deg'}, set(old) - {'_rule_joints'} - {'flags'} | {'flags'})
            self.assertTrue(set(old['joints']) <= set(raw['joints']))
            self.assertEqual(set(raw['landmarks']), set(old['landmarks']))
            self.assertEqual(set(raw['bones']), set(old['bones']))
            self.assertEqual(set(raw['parts']), set(old['parts']))
            self.assertEqual(set(raw['metrics']), set(old['metrics']))
            for k, p in raw['parts'].items():
                self.assertEqual(p['sides'], old['parts'][k]['sides'], k)

    def test_every_joint_lies_inside_its_body_part(self):
        for b, path, raw in self.each():
            for name, p in raw['joints'].items():
                base, side = split(name)
                ok = False
                for part in HOLDS[base]:
                    below = PELVIS_GAP if (base in ('pelvis', 'hip') and part == 'pelvis') else 0
                    box = raw['parts'][part]['box']
                    if side == '_R' and raw['parts'][part]['sides'] == 2:
                        box = sides(box)
                    ok |= in_box(p, box, below)
                self.assertTrue(ok, (name, p))

    def test_the_part_boxes_hold_their_cubes(self):
        for b, path, raw in self.each():
            cubes = dict(sf.trunk_parts(b))
            for k, v in sf.OF.items():
                cubes[k] = b['parts'][v]['cubes']
            ua = cubes['upper_arm']
            for k, p in raw['parts'].items():
                c = cubes.get(k)
                if c is None:                                          # the shoulder cap: cubes of the upper arm
                    c = ua[np.linalg.norm(ua + 0.5 - np.array(raw['joints']['shoulder_L']), axis=1) <= sf.SHOULDER_BALL]
                lo, hi = c.min(0), c.max(0) + 1
                box = p['box']
                for i, a in enumerate('xyz'):
                    self.assertEqual((box[a][0], box[a][1]), (lo[i], hi[i]), (k, a))      # holds every cube, and no more room than that

    def test_voxel_counts_are_cube_counts(self):
        for b, path, raw in self.each():
            P = raw['parts']
            t = sf.trunk_parts(b)
            for k in ('chest', 'belly', 'pelvis'):
                self.assertEqual(P[k]['voxels'], len(t[k]), k)
            self.assertEqual(sum(len(t[k]) for k in t), len(b['parts']['trunk']['cubes']))            # the cut loses no cube
            for k, v in sf.OF.items():
                self.assertEqual(P[k]['voxels'], len(b['parts'][v]['cubes']), k)
            self.assertEqual(raw['total_voxels'], sum(len(p['cubes']) for p in b['parts'].values()))
            self.assertEqual(raw['total_voxels'], sum(P[k]['voxels'] * P[k]['sides'] for k in P if k != 'shoulder_cap') + sum(
                len(b['parts'][n + '_R']['cubes']) - len(b['parts'][n + '_L']['cubes']) for n in ('upper_arm', 'forearm', 'fist', 'thigh', 'shin', 'boot')))

    def test_left_and_right_are_mirrored(self):
        for b, path, raw in self.each():
            for src in ('joints', 'landmarks'):
                for k, v in raw[src].items():
                    if k.endswith('_L'):
                        r = raw[src][k[:-2] + '_R']
                        for a, c in zip([-v[0], v[1], v[2]], r):       # the body itself has y of knee_L and knee_R 0.0003 apart (rule 12): the tolerance is 0.01 cube
                            self.assertAlmostEqual(a, c, delta=0.01, msg=k)
            for k, v in raw['bones'].items():
                if k.endswith('_L'):
                    self.assertAlmostEqual(v['length'], raw['bones'][k[:-2] + '_R']['length'], delta=0.01, msg=k)
            for n in ('upper_arm', 'forearm', 'fist', 'thigh', 'shin', 'boot'):       # the cubes of the body itself: the R part is the L part turned over x
                L, R = b['parts'][n + '_L']['cubes'], b['parts'][n + '_R']['cubes']
                self.assertEqual(sf._box(R), sides(sf._box(L)), n)

    def test_the_bones_and_landmarks_follow_the_joints(self):
        for b, path, raw in self.each():
            J, LM = raw['joints'], raw['landmarks']
            for k, v in raw['bones'].items():
                a = J.get(v['from'], LM.get(v['from']))
                c = J.get(v['to'], LM.get(v['to']))
                self.assertAlmostEqual(v['length'], float(np.linalg.norm(np.array(a) - c)), 3, k)
                self.assertGreater(v['length'], 0, k)
            self.assertEqual(LM['toe_L'][2], -141.0)                    # sole at -142, the toe landmark is one cube above, as in the old files
            self.assertEqual(LM['head_top'][2], float(b['parts']['head']['cubes'][:, 2].max() + 1))
            self.assertEqual(raw['metrics']['height'], LM['head_top'][2] - LM['toe_L'][2])


if __name__ == '__main__':
    unittest.main()
