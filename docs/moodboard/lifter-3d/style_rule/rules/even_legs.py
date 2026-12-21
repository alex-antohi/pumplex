"""Rule: the two legs have the same box (ticket 10). Each leg is sampled from its own half of the mesh, so one leg can reach one cube further than the other one
turned over x. The cubes that are outside the box that both legs share go. At 175 cm the boxes are equal already, so nothing moves there."""
import numpy as np


def apply(parts):
    for name in ('thigh', 'shin'):
        sides = [parts.get(name + '_L'), parts.get(name + '_R')]
        if None in sides or not all(len(p['cubes']) for p in sides):
            continue
        turned = [p['cubes'] * (s, 1, 1) - ((s < 0), 0, 0) for p, s in zip(sides, (1, -1))]       # the right leg turned over x: cube x -> -1 - x
        lo = np.maximum(*(c.min(0) for c in turned))
        hi = np.minimum(*(c.max(0) for c in turned))
        for side, p, c in zip('LR', sides, turned):
            keep = ((c >= lo) & (c <= hi)).all(1)
            parts[name + '_' + side] = dict(p, cubes=p['cubes'][keep], codes=p['codes'][keep])
