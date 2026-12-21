"""Save the marks of the heights page into marks.json. From docs/moodboard/lifter-3d/:

    uv run python -B style_rule/heights/save_marks.py

The same saver as the check page's (../page/save_marks.py, imported, not changed), on its own port and its own file."""
import importlib.util
import os
from http.server import ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
PORT = 8146

spec = importlib.util.spec_from_file_location('check_saver', os.path.join(os.path.dirname(HERE), 'page', 'save_marks.py'))
saver = importlib.util.module_from_spec(spec)
spec.loader.exec_module(saver)
saver.MARKS = os.path.join(HERE, 'marks.json')
saver.ORIGINS += ('http://localhost:8163', 'http://127.0.0.1:8163')          # this page is served from its own folder

if __name__ == '__main__':
    print('saving marks to %s (port %d)' % (saver.MARKS, PORT), flush=True)
    ThreadingHTTPServer(('127.0.0.1', PORT), saver.Handler).serve_forever()
