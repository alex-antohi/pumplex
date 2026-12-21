from .common import BODIES, Case, body, cubes

ORDER = ['ankle_L', 'knee_L', 'hip_L', 'j_belt', 'j_chest', 'shoulder_L', 'neck', 'head']
HEAD_ROWS = {'M': 30, 'F': 28}


class Proportions(Case):
    def test_the_sole_is_on_the_floor(self):
        for b in self.each():
            self.assertEqual(cubes(b, *b['parts'])[:, 2].min(), -142)

    def test_the_neck_joint_is_one_head_under_the_top(self):
        for b in self.each():
            if b['height_cm'] < 175:      # under 175 cm: the 175 cm body made smaller (test_overlay.py)
                continue
            top = cubes(b, 'head')[:, 2].max() + 1
            self.assertEqual(top - b['joints']['neck'][2], HEAD_ROWS[b['sex']])

    def test_the_joints_are_in_order_from_the_floor(self):
        for b in self.each():
            z = [b['joints'][n][2] for n in ORDER]
            self.assertEqual(z, sorted(z))

    def test_hips_and_knees_sit_at_method_1_shares_of_the_neck_height(self):
        for b in self.each():
            floor, neck = -142, b['joints']['neck'][2]
            for name, share in (('hip_L', 56.5 / 107.5), ('knee_L', 37.5 / 107.5), ('elbow_L', 79 / 107.5)):
                self.assertAlmostEqual((b['joints'][name][2] - floor) / (neck - floor), share, delta=0.01, msg=name)
