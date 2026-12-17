"""Ticket 10: the 50 bodies at 175 cm that the owner approved (16 December 2026) may not change by one cube. approved_175.json holds a hash of the cubes and
codes of every part (as built, and with the arms turned as in the pictures), the joints and the rest angle.
Write it again only when the owner approves a new look, from lifter-3d:
    uv run --with numpy --with scipy --with pillow python -B -m style_rule.tests.test_fingerprint"""
import hashlib
import json
import os
import unittest

import numpy as np

from .common import body
from style_rule.render import turn

FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'approved_175.json')
BODIES = [(s, 175, m, f) for s in 'MF' for f in range(5) for m in range(5)]


def name(spec):
    return '%s%d%d' % (spec[0], spec[3], spec[2])


def _hash(part):
    a = np.column_stack([part['cubes'], part['codes']]).astype(np.int16)
    return hashlib.sha1(a[np.lexsort(a.T[::-1])].tobytes()).hexdigest()[:12]


def fingerprint(spec):
    b = body(*spec)
    return dict(parts={n: _hash(p) for n, p in b['parts'].items()}, posed={n: _hash(p) for n, p in turn.posed(b)['parts'].items()},
                joints={n: [round(float(v), 4) for v in j] for n, j in b['joints'].items()}, rest=round(float(b['rest_abduction_deg']), 4))


class Approved(unittest.TestCase):
    def test_the_50_approved_bodies_have_not_changed(self):
        with open(FILE, encoding='utf-8') as fh:
            old = json.load(fh)
        for spec in BODIES:
            with self.subTest(body=name(spec)):
                new, was = fingerprint(spec), old[name(spec)]
                for key in ('parts', 'posed', 'joints'):
                    self.assertEqual(sorted(n for n in set(new[key]) | set(was[key]) if new[key].get(n) != was[key].get(n)), [], key)
                self.assertEqual(new['rest'], was['rest'])


if __name__ == '__main__':
    with open(FILE, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write('{\n' + ',\n'.join('%s: %s' % (json.dumps(name(s)), json.dumps(fingerprint(s))) for s in BODIES) + '\n}\n')
    print(FILE)
