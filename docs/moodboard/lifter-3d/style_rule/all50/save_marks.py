"""Save the marks of round 4 of the all-50 page into marks_r4.json. From docs/moodboard/lifter-3d/:

    uv run python -B style_rule/all50/save_marks.py

The same saver as the check page's (../page/save_marks.py, imported, not changed), on its own port and its own file: it cannot change
the check page's marks, nor the mark files of the earlier rounds (marks.json, marks_new.json, marks_r2.json)."""
import importlib.util
import os
from http.server import ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
PORT = 8142

spec = importlib.util.spec_from_file_location('check_saver', os.path.join(os.path.dirname(HERE), 'page', 'save_marks.py'))
saver = importlib.util.module_from_spec(spec)
spec.loader.exec_module(saver)
saver.MARKS = os.path.join(HERE, 'marks_r4.json')

if __name__ == '__main__':
    print('saving marks to %s (port %d)' % (saver.MARKS, PORT), flush=True)
    ThreadingHTTPServer(('127.0.0.1', PORT), saver.Handler).serve_forever()
