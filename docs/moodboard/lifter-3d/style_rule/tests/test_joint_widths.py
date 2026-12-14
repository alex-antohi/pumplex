from .common import Case, body

PAIRS = ('shoulder', 'hip', 'knee', 'ankle')


class JointWidths(Case):
    def test_left_and_right_are_mirrored(self):
        for b in self.each():
            for n in PAIRS + ('elbow', 'wrist'):
                self.assertEqual(b['joints'][n + '_L'][0], -b['joints'][n + '_R'][0])
                self.assertLess(b['joints'][n + '_L'][0], 0)

    def test_muscle_moves_the_shoulders_out_and_fat_moves_the_legs_out(self):
        for sex in 'MF':
            with self.subTest(sex=sex):
                lean, strong, fat = (body(sex, 175, m, f)['joints'] for m, f in ((0, 0), (4, 0), (0, 4)))
                self.assertGreater(-strong['shoulder_L'][0], -lean['shoulder_L'][0] * 1.25)
                for n in ('hip', 'knee', 'ankle'):
                    self.assertGreater(-fat[n + '_L'][0], -lean[n + '_L'][0] * 1.3, n)
