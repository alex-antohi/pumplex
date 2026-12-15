"""Render the check page's bodies. From docs/moodboard/lifter-3d/:

    uv run --with numpy --with scipy python -B style_rule/render/render.py [KEY ...]

KEY = <code>_<height_cm>, such as M04_175; no KEY = every body in ../bodies.json.
Builds each body with the module, writes it to work/, waits while any Blender runs, renders with one Blender process into frames/<KEY>/,
and writes the frame dates to frames.json. It never touches the marks (../page/marks.json)."""
import datetime
import glob
import hashlib
import json
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
RULE = os.path.dirname(HERE)
LIFTER = os.path.dirname(RULE)
sys.path.insert(0, LIFTER)
from style_rule import build, export      # noqa: E402
from style_rule.render import turn      # noqa: E402

VIEWS = ('stand_000.png', 'stand_090.png')
DATES = os.path.join(HERE, 'frames.json')
WAIT_S = 20


def blender_exe():
    found = sorted(glob.glob(os.path.join(os.environ['LOCALAPPDATA'], 'Programs', 'Blender', '*', 'blender.exe')))
    if not found:
        sys.exit('Blender is not in %LOCALAPPDATA%/Programs/Blender')
    return found[-1]


def blender_runs():
    out = subprocess.run(['tasklist', '/FO', 'CSV', '/NH'], capture_output=True, text=True, errors='replace', check=True).stdout.lower()
    return any(line.startswith('"blender') for line in out.splitlines())


def wait_for_blender(runs=blender_runs, sleep=time.sleep):
    waited = 0
    while runs():
        if waited % 300 == 0:
            print('another Blender runs, waiting (%d s so far)' % waited, flush=True)
        sleep(WAIT_S)
        waited += WAIT_S


def stamp(path, old):
    """{'sha', 'date'} of a frame: the date stays while the picture is the same (a git checkout changes file times)"""
    if not os.path.exists(path):
        return None
    with open(path, 'rb') as fh:
        sha = hashlib.sha1(fh.read()).hexdigest()
    if old and old.get('sha') == sha:
        return old
    return dict(sha=sha, date=datetime.datetime.fromtimestamp(os.path.getmtime(path)).strftime('%Y-%m-%d %H:%M'))


def write_dates(entries):
    try:
        with open(DATES, encoding='utf-8') as fh:
            dates = json.load(fh)
    except FileNotFoundError:
        dates = {}
    for key, e in entries.items():
        for group, folder in (('new', os.path.join(HERE, 'frames', key)), ('method1', os.path.join(LIFTER, 'blender', 'pilot', 'frames', e['method1']))):
            for view in VIEWS:
                slot = dates.setdefault(key, {}).setdefault(group, {})
                slot[view] = stamp(os.path.join(folder, view), slot.get(view))
    with open(DATES, 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(dates, fh, indent=1, sort_keys=True)


def main(want):
    with open(os.path.join(RULE, 'bodies.json'), encoding='utf-8') as fh:
        entries = {'%s_%d' % (e['code'], e['height_cm']): e for e in json.load(fh)['bodies']}
    unknown = [k for k in want if k not in entries]
    if unknown:
        sys.exit('not in bodies.json: %s (known: %s)' % (', '.join(unknown), ', '.join(entries)))
    keys = want or list(entries)
    work = os.path.join(HERE, 'work')
    os.makedirs(work, exist_ok=True)
    for key in keys:
        e = entries[key]
        export.save(turn.posed(build(e['sex'], e['height_cm'], e['muscle'], e['fat'])), os.path.join(work, key + '.npz'))
        print('built', key, flush=True)
    wait_for_blender()
    started = time.time()
    run = subprocess.run([blender_exe(), '-b', '--python-exit-code', '1', '-P', os.path.join(HERE, 'blender_render.py'), '--'] + keys,
                         capture_output=True, text=True, errors='replace')
    bad = [k for k in keys for v in VIEWS
           if not os.path.exists(os.path.join(HERE, 'frames', k, v)) or os.path.getmtime(os.path.join(HERE, 'frames', k, v)) < started - 2]
    if run.returncode or bad:
        print(run.stdout[-3000:], run.stderr[-3000:], sep='\n')
        sys.exit('render failed: %s' % ', '.join(sorted(set(bad))))
    write_dates({k: entries[k] for k in keys})
    print('rendered', ', '.join(keys))


if __name__ == '__main__':
    main(sys.argv[1:])
