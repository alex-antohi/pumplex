from .common import Case, rows


class SquareShoulders(Case):
    def test_the_trunk_top_goes_in_toward_the_neck_by_2_cubes_per_end_per_row_at_most(self):
        """from the shoulder joint to the neck joint the trunk is never wider than the row under it, and its outer ends go in by at most 2 cubes per row at each end (1 for the slope, 1 more where the trunk is filled up to the arm, rule 9)
        (15 December 2026, rule 9: the shoulder line, no upper corner); the top row is under the neck joint"""
        for b in self.each():
            r = rows(b['parts']['trunk']['cubes'])
            top = [z for z in sorted(r) if z + 0.5 > b['joints']['shoulder_L'][2]]
            self.assertEqual(max(r) + 1, b['joints']['neck'][2])
            for z0, z1 in zip(top, top[1:]):
                self.assertLessEqual(r[z1][0], r[z0][0], (z1, r[z1], r[z0]))
                self.assertLessEqual(r[z0][0] - r[z1][0], 4, (z1, r[z1], r[z0]))          # 2 cubes at each of the two ends

    def test_the_upper_arm_reaches_the_same_height(self):
        """both arms end at the same row, 2 rows under the neck joint (15 December 2026, rule 9: the shirt shows above the arm in the side view)"""
        for b in self.each():
            for side in 'LR':
                self.assertEqual(b['parts']['upper_arm_' + side]['cubes'][:, 2].max() + 1, b['joints']['neck'][2] - 2)
