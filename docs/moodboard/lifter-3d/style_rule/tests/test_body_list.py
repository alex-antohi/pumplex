import json
import os

from .common import LIFTER, Case, body


class BodyList(Case):
    def test_every_listed_body_builds(self):
        with open(os.path.join(LIFTER, 'style_rule', 'bodies.json'), encoding='utf-8') as fh:
            listed = json.load(fh)['bodies']
        self.assertTrue({'M04', 'M00', 'F00', 'F44'} <= {e['code'] for e in listed})
        for e in listed:
            self.assertEqual(e['code'], '%s%d%d' % (e['sex'], e['fat'], e['muscle']))
            self.assertTrue(os.path.isdir(os.path.join(LIFTER, 'blender', 'pilot', 'frames', e['method1'])), e['method1'])
            self.assertTrue(body(e['sex'], e['height_cm'], e['muscle'], e['fat'])['parts'])
