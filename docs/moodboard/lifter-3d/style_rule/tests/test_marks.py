import json
import os
import tempfile

from .common import Case
from style_rule.page.save_marks import merge


class Marks(Case):
    def test_a_save_changes_one_key_and_never_puts_an_older_mark_over_a_newer_one(self):
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, 'marks.json')
            merge(path, 'eye_test', 'M04_175', dict(recorded='close'))
            merge(path, 'marks', 'M04_175', dict(mark='FAIL', note='thin', at='2026-12-14T10:00'))
            merge(path, 'marks', 'F44_175', dict(mark='PASS', note='', at='2026-12-14T10:00'))
            merge(path, 'marks', 'M04_175', dict(mark='PASS', at='2026-12-13T09:00'))
            merge(path, 'eye_test', 'M04_175', dict(mark='PASS', at='2026-12-14T11:00'))
            with open(path, encoding='utf-8') as fh:
                data = json.load(fh)
        self.assertEqual(data['marks']['M04_175'], dict(mark='FAIL', note='thin', at='2026-12-14T10:00'))
        self.assertEqual(data['marks']['F44_175']['mark'], 'PASS')
        self.assertEqual(data['eye_test']['M04_175'], dict(recorded='close', mark='PASS', at='2026-12-14T11:00'))

    def test_a_broken_file_is_not_written_over(self):
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, 'marks.json')
            with open(path, 'w') as fh:
                fh.write('{"marks": ')
            with self.assertRaises(ValueError):
                merge(path, 'marks', 'M00_175', dict(mark='PASS'))
            with open(path) as fh:
                self.assertEqual(fh.read(), '{"marks": ')
