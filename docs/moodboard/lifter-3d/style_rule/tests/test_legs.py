from .common import Case, rows

PLAY = 1        # cubes: a row's width comes from a rounded centre and a smoothed profile


class StraightLegs(Case):
    def test_nothing_below_the_knee_is_wider_than_the_knee(self):
        for b in self.each():
            for side in 'LR':
                thigh, shin = rows(b['parts']['thigh_' + side]['cubes']), rows(b['parts']['shin_' + side]['cubes'])
                knee = thigh[min(thigh)]
                for axis in (0, 1):
                    self.assertLessEqual(max(r[axis] for r in shin.values()), knee[axis] + PLAY)

    def test_the_thigh_gets_thinner_down_to_the_knee_with_no_bulge(self):
        for b in self.each():
            for side in 'LR':
                thigh = rows(b['parts']['thigh_' + side]['cubes'])
                down = [thigh[z] for z in sorted(thigh, reverse=True)]
                for axis in (0, 1):
                    for upper, lower in zip(down, down[1:]):
                        self.assertLessEqual(lower[axis], upper[axis] + PLAY)

    def test_the_legs_are_centred_on_the_joint_line(self):
        for b in self.each():
            c, J = b['parts']['shin_L']['cubes'], b['joints']
            for z in (c[:, 2].min(), c[:, 2].max()):
                r = c[c[:, 2] == z]
                middle = (r[:, 0].min() + r[:, 0].max() + 1) / 2
                self.assertTrue(J['ankle_L'][0] - 1 <= middle <= J['knee_L'][0] + 1 or J['knee_L'][0] - 1 <= middle <= J['ankle_L'][0] + 1,
                                (middle, J['ankle_L'][0], J['knee_L'][0]))
