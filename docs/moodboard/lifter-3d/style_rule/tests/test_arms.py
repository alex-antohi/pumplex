import numpy as np

from .common import Case


class Arms(Case):
    def test_no_notch_under_the_shoulder_cap(self):
        # the outer edge only: on the inner side the arm may run into the trunk
        for b in self.each():
            for side, out in (('L', -1), ('R', 1)):
                c = b['parts']['upper_arm_' + side]['cubes']
                edge = {int(z): int((out * c[c[:, 2] == z, 0]).max()) for z in np.unique(c[:, 2])}
                middle = (max(edge) + min(edge)) // 2
                for z in range(middle + 1, max(edge) + 1 - 8):          # not the round top: the last 8 rows narrow on purpose (rule 9, TOP_ROUND)
                    self.assertGreaterEqual(edge[z], edge[z - 1] - 1, z)

    def test_the_arm_hangs_straight_under_the_shoulder_joint(self):
        """the forearm hangs under the joint, up to 3 cubes out (method 1's own place, rule 11). The upper arm too, but a wide trunk (rule 16) moves it out, up to 3 cubes, never in"""
        for b in self.each():
            for part, out in (('upper_arm_L', 3.0), ('forearm_L', 3.0)):
                x = b['parts'][part]['cubes'][:, 0]
                away = b['joints']['shoulder_L'][0] - (x.min() + x.max() + 1) / 2          # > 0: moved out (left is -X)
                self.assertLessEqual(away, out + 0.5, part)
                self.assertGreaterEqual(away, -1.0 if part == 'forearm_L' else -1.6, part)

    def test_turned_out_by_the_rest_angle_the_arm_does_not_touch_the_body(self):
        for b in self.each():
            deg = b['rest_abduction_deg']
            self.assertTrue(0 <= deg < 45, deg)
            shoulder = np.array(b['joints']['shoulder_L'])
            arm = np.concatenate([b['parts'][n]['cubes'] for n in ('upper_arm_L', 'forearm_L', 'fist_L')]) + 0.5 - shoulder
            arm = arm[arm[:, 2] < -12]
            t = np.radians(deg)
            turned = np.stack((arm[:, 0] * np.cos(t) + arm[:, 2] * np.sin(t), arm[:, 1], -arm[:, 0] * np.sin(t) + arm[:, 2] * np.cos(t)), 1)
            body = {tuple(c) for n in ('trunk', 'thigh_L', 'shin_L', 'boot_L') for c in b['parts'][n]['cubes']}
            self.assertFalse(body & {tuple(c) for c in np.floor(turned + shoulder).astype(int)})
