from .common import Case, rows


class SquareShoulders(Case):
    def test_the_trunk_is_flat_from_the_shoulder_joint_to_the_neck_joint(self):
        for b in self.each():
            r = rows(b['parts']['trunk']['cubes'])
            top = [r[z][0] for z in r if z + 0.5 > b['joints']['shoulder_L'][2]]
            self.assertEqual(max(r) + 1, b['joints']['neck'][2])
            self.assertEqual(len(set(top)), 1, top)

    def test_the_upper_arm_reaches_the_same_height(self):
        for b in self.each():
            for side in 'LR':
                self.assertEqual(b['parts']['upper_arm_' + side]['cubes'][:, 2].max() + 1, b['joints']['neck'][2])
