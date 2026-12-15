import numpy as np

from .common import Case

PARENTS = dict(pelvis=None, j_belt='pelvis', j_chest='j_belt', neck='j_chest', head='neck', shoulder='j_chest', elbow='shoulder',
               wrist='elbow', hip='pelvis', knee='hip', ankle='knee')
MEETS = dict(pelvis=('trunk',), j_belt=('trunk',), j_chest=('trunk',), neck=('head', 'trunk'), head=('head',), shoulder=('upper_arm',),
             elbow=('upper_arm', 'forearm'), wrist=('forearm', 'fist'), hip=('trunk', 'thigh'), knee=('thigh', 'shin'), ankle=('shin', 'boot'))


PELVIS_GAP = 3      # cubes: the pelvis joint may be this far under the first trunk row


def split(name):
    return (name[:-2], name[-2:]) if name[-2:] in ('_L', '_R') else (name, '')


class Skeleton(Case):
    def test_our_17_joints_with_their_parents(self):
        for b in self.each():
            self.assertEqual(len(b['joints']), 17)
            for name in b['joints']:
                base, side = split(name)
                parent = PARENTS[base]
                if parent and split(parent)[0] in ('shoulder', 'elbow', 'hip', 'knee'):
                    parent += side
                self.assertEqual(b['parents'][name], parent, name)

    def test_every_joint_lies_inside_its_body_part(self):
        for b in self.each():
            for name, p in b['joints'].items():
                base, side = split(name)
                inside = False
                for part in MEETS[base]:
                    c = b['parts'][part + (side if part not in ('trunk', 'head') else '')]['cubes']
                    below = PELVIS_GAP if base == 'pelvis' else 0       # the pelvis joint is in the gap of the crotch, as in method 1 (rule 21)
                    inside |= bool(((c <= np.array(p) + 1e-6 + [0, 0, below]) & (np.array(p) - 1e-6 <= c + 1)).all(1).any())
                self.assertTrue(inside, (name, p))
