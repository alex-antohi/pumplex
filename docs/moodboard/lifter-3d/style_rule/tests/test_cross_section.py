import numpy as np

from .common import Case


class SquareCrossSections(Case):
    def test_trunk_rows_fill_more_of_their_box_than_an_ellipse_does(self):
        # an ellipse fills 0.785 of its box, the rule's superellipse 0.85
        for b in self.each():
            c = b['parts']['trunk']['cubes']
            fill = []
            for z in np.unique(c[:, 2]):
                r = c[c[:, 2] == z]
                fill.append(len(r) / ((np.ptp(r[:, 0]) + 1) * (np.ptp(r[:, 1]) + 1)))
            self.assertGreater(np.mean(fill), 0.815)
