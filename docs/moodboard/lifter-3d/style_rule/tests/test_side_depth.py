from .common import Case, body, cubes, row_at


class SideDepth(Case):
    def test_fat_makes_the_belly_and_the_chest_deeper(self):
        for sex in 'MF':
            with self.subTest(sex=sex):
                lean, fat = body(sex, 175, 0, 0), body(sex, 175, 0, 4)
                for joint in ('j_belt', 'j_chest'):
                    deep = [row_at(cubes(b, 'trunk'), b['joints'][joint][2])[1] for b in (lean, fat)]
                    self.assertGreater(deep[1], deep[0] * 1.3, joint)
