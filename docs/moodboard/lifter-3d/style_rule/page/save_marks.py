"""Save the check page's marks into marks.json. From docs/moodboard/lifter-3d/:

    uv run python -B style_rule/page/save_marks.py

The page itself is served by the repo server (http://localhost:8139, .claude/serve-repo.js), which only reads.
This one listens on this computer only and takes one mark at a time: POST /marks {group, key, value}.
A write changes only that key, never an older value over a newer one (value['at']), and replaces the file in one step."""
import json
import os
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

MARKS = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'marks.json')
PORT = 8141
ORIGINS = ('http://localhost:8139', 'http://127.0.0.1:8139')
GROUPS = ('marks', 'eye_test')
LOCK = threading.Lock()


def merge(path, group, key, value):
    """put value under data[group][key]; keys of the stored entry that value does not name stay. -> the stored entry.
    A file that cannot be read as JSON raises: it is never written over."""
    if group not in GROUPS or not isinstance(key, str) or not isinstance(value, dict):
        raise ValueError('bad mark')
    with LOCK:
        try:
            with open(path, encoding='utf-8') as fh:
                data = json.load(fh)
        except FileNotFoundError:
            data = {}
        old = data.setdefault(group, {}).get(key, {})
        if str(value.get('at', '')) < str(old.get('at', '')):
            return old
        data[group][key] = {**old, **value}
        tmp = path + '.tmp'
        with open(tmp, 'w', encoding='utf-8', newline='\n') as fh:
            json.dump(data, fh, indent=1, ensure_ascii=False)
        os.replace(tmp, path)
        return data[group][key]


class Handler(BaseHTTPRequestHandler):
    def reply(self, status, body=b''):
        self.send_response(status)
        if self.headers.get('Origin') in ORIGINS:
            self.send_header('Access-Control-Allow-Origin', self.headers['Origin'])
            self.send_header('Access-Control-Allow-Methods', 'POST, OPTIONS')
            self.send_header('Access-Control-Allow-Headers', 'Content-Type')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_OPTIONS(self):
        self.reply(204)

    def do_POST(self):
        # another web site must not write marks: only the repo server's pages, with a JSON body
        if self.path != '/marks' or self.headers.get('Origin') not in ORIGINS or self.headers.get('Content-Type') != 'application/json':
            return self.reply(403)
        try:
            m = json.loads(self.rfile.read(min(int(self.headers['Content-Length']), 100_000)))
            stored = merge(MARKS, m['group'], m['key'], m['value'])
        except (ValueError, KeyError, TypeError) as e:
            return self.reply(400, str(e).encode())
        self.reply(200, json.dumps(stored).encode())


if __name__ == '__main__':
    port = int(sys.argv[1]) if len(sys.argv) > 1 else PORT
    print('saving marks to %s (port %d). Page: http://localhost:8139/docs/moodboard/lifter-3d/style_rule/page/index.html' % (MARKS, port), flush=True)
    ThreadingHTTPServer(('127.0.0.1', port), Handler).serve_forever()
