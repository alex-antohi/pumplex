from .common import Case, body, cubes, row_at

HAIR, VISOR = (2, 2), (0, 18)


class LookParts(Case):
    def test_the_head_has_hair_on_top_and_a_visor_in_front(self):
        for b in self.each():
            head = b['parts']['head']
            c, code = head['cubes'], head['codes']
            self.assertTrue((code[c[:, 2] == c[:, 2].max()] == HAIR).all())
            visor = (code == VISOR).all(1)
            self.assertTrue(visor.any())
            self.assertLess(c[visor, 1].max(), 0)           # the face is -Y

    def test_the_head_is_the_same_at_every_height_and_muscle(self):
        for sex in 'MF':
            with self.subTest(sex=sex):
                heads = []
                for h, m in ((160, 0), (175, 0), (190, 0), (175, 4)):
                    c = body(sex, h, m, 0)['parts']['head']['cubes']
                    heads.append({tuple(v) for v in c - (0, 0, c[:, 2].min())})
                self.assertTrue(all(heads[0] == h for h in heads[1:]))

    def test_the_fists_are_at_least_as_wide_as_the_wrists(self):
        for b in self.each():
            z = b['joints']['wrist_L'][2]
            self.assertGreaterEqual(row_at(cubes(b, 'fist_L'), z)[0], row_at(cubes(b, 'forearm_L'), z)[0])

    def test_the_boots_point_forward_and_do_not_merge(self):
        for b in self.each():
            left, right = cubes(b, 'boot_L'), cubes(b, 'boot_R')
            self.assertLess(left[:, 0].max() + 1, right[:, 0].min() + 1)
            self.assertGreater(-left[:, 1].min(), left[:, 1].max() + 1)        # longer in front of the ankle than behind
