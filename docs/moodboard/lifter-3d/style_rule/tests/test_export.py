import json
import os
import tempfile

import numpy as np

from .common import M00, Case, body
from style_rule import export


class Export(Case):
    def test_the_written_file_holds_the_finished_body(self):
        b = body(*M00)
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, 'body.npz')
            export.save(b, path)
            with np.load(path) as z:
                meta = json.loads(str(z['meta']))
                self.assertEqual(meta['joints'], b['joints'])
                self.assertEqual(meta['rest_abduction_deg'], b['rest_abduction_deg'])
                self.assertEqual({n.split(':')[1] for n in z.files if n != 'meta'}, set(b['parts']))
                for name, part in b['parts'].items():
                    np.testing.assert_array_equal(z['cubes:' + name], part['cubes'])
                    np.testing.assert_array_equal(z['codes:' + name], part['codes'])
