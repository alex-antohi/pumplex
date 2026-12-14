from .common import Case, body, cubes, row_at


class StyleFactors(Case):
    def test_muscle_widens_the_chest_and_the_legs(self):
        for sex in 'MF':
            with self.subTest(sex=sex):
                lean, strong = body(sex, 175, 0, 0), body(sex, 175, 4, 0)
                for part, joint in (('trunk', 'j_chest'), ('thigh_L', 'knee_L')):
                    wide = [row_at(cubes(b, part), b['joints'][joint][2])[0] for b in (lean, strong)]
                    self.assertGreater(wide[1], wide[0] * 1.15, part)

    def test_the_muscle_man_is_much_wider_at_the_thigh_than_the_lean_man(self):
        wide = {}
        for m in (0, 4):
            b = body('M', 175, m, 0)
            wide[m] = row_at(cubes(b, 'thigh_L'), (b['joints']['knee_L'][2] + b['joints']['hip_L'][2]) / 2)[0]
        self.assertGreater(wide[4], wide[0])
