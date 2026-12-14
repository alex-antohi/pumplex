from .common import BODIES, Case, body, cubes


class CubeSize(Case):
    def test_one_real_size_for_every_body(self):
        for b in self.each():
            self.assertEqual(b['cube_mm'], 12.8)

    def test_the_body_is_as_tall_as_asked(self):
        for b in self.each():
            z = cubes(b, *b['parts'])[:, 2]
            self.assertLessEqual(abs((z.max() + 1 - z.min()) * b['cube_mm'] - b['height_cm'] * 10), b['cube_mm'])

    def test_a_taller_body_has_more_cubes(self):
        count = [len(cubes(body('M', h, 4, 0), *body('M', h, 4, 0)['parts'])) for h in (160, 175, 190)]
        self.assertTrue(count[0] < count[1] < count[2], count)
