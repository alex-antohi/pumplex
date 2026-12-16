"""Finished bodies, kept on disk for the tests (build() does not read this).

cache/bodies/<hash of all code and numbers that can change a body>/<kind>/<spec>.pkl.gz, not in git, safe to delete.
kind 'plain' is build(); any other kind is a variant: a test function that patches a rule and builds (see variant()).
needed.json (written by run.py) lists the bodies each test file asked for, so that run.py can build them side by side first."""
import functools
import glob
import gzip
import hashlib
import inspect
import os
import pickle
import shutil
import sys
import tempfile
import types

import numpy
import scipy

from style_rule import build, entry, grid, makehuman

TESTS = os.path.dirname(os.path.abspath(__file__))
RULE = os.path.dirname(TESTS)
FOLDER = os.path.join(RULE, 'cache', 'bodies')
KEEP = 2                # versions of the code whose bodies are kept: the current one and the one before


def _digest(paths, *more):
    h = hashlib.sha1(repr(more).encode())
    for path in paths:
        with open(path, 'rb') as fh:
            data = fh.read()
        h.update(repr((os.path.relpath(path, RULE), len(data))).encode())
        h.update(data)
    return h.hexdigest()[:20]


def code_hash():
    """every file that can change a body: the rule and its numbers, the outside modules of makehuman's own cache key and the numbers they read"""
    top = os.path.dirname(RULE)
    paths = [os.path.join(RULE, n) for n in ('__init__.py', 'entry.py', 'grid.py', 'makehuman.py')]
    paths += sorted(glob.glob(os.path.join(RULE, 'rules', '*.py')) + glob.glob(os.path.join(RULE, 'rules', '*.json')))
    paths.append(os.path.join(RULE, 'render', 'turn.py'))            # build() takes the arm angle from it
    for d in ('bodygen_m', 'bodygen_c', 'bodygen'):
        paths += sorted(glob.glob(os.path.join(top, d, '*.py')))
    paths += [os.path.join(top, 'bodygen', n) for n in ('params.json', 'fits.json')]
    return _digest(paths, sys.version_info[:2], numpy.__version__, scipy.__version__)


VERSION = code_hash()           # taken when the code was imported
_rule_modules = [entry, grid, makehuman] + [m for n, m in sorted(sys.modules.items()) if n == 'style_rule.rules' or n.startswith('style_rule.rules.')]
_UNPATCHED = [(m, n, v) for m in _rule_modules for n, v in vars(m).items() if not isinstance(v, types.ModuleType)]
VARIANTS = {}           # kind -> (make, its folder name)
ASKED = set()           # (test file, kind, spec): what this process asked for


def clean():
    """the code is as it was at the start: nothing patched now and no file changed, so a body built now may be saved"""
    return all(vars(m).get(n) is v for m, n, v in _UNPATCHED) and code_hash() == VERSION


def path_of(kind, spec):
    folder = VARIANTS[kind][1] if kind else 'plain'
    return os.path.join(FOLDER, VERSION, folder, '_'.join(repr(v).strip("'") for v in spec) + '.pkl.gz')


def _remove_old(path):
    """old code versions, and old forms of this variant"""
    others = [d for d in glob.glob(os.path.join(FOLDER, '*')) if os.path.basename(d) != VERSION]
    for d in sorted(others, key=os.path.getmtime, reverse=True)[KEEP - 1:]:
        shutil.rmtree(d, ignore_errors=True)
    mine = os.path.dirname(path)
    name = os.path.basename(mine)
    if '-' in name:
        for d in glob.glob(os.path.join(os.path.dirname(mine), name.rsplit('-', 1)[0] + '-*')):
            if d != mine:
                shutil.rmtree(d, ignore_errors=True)


@functools.lru_cache(None)
def _load(kind, spec):
    path = path_of(kind, spec)
    try:
        with gzip.open(path, 'rb') as fh:
            return pickle.load(fh)
    except Exception:            # not saved yet, or a broken file: build it
        pass
    b = (VARIANTS[kind][0] if kind else build)(*spec)
    if clean():
        try:
            folder = os.path.dirname(path)
            if not os.path.isdir(folder):
                os.makedirs(folder, exist_ok=True)
                _remove_old(path)
            fd, tmp = tempfile.mkstemp(suffix='.tmp', dir=folder)
            with os.fdopen(fd, 'wb') as raw, gzip.GzipFile(fileobj=raw, mode='wb', compresslevel=1) as fh:
                pickle.dump(b, fh, pickle.HIGHEST_PROTOCOL)
            os.replace(tmp, path)    # whole file or nothing: other processes may read at the same time
        except OSError:
            pass
    return b


def _asking_test():
    """the outermost test file on the stack"""
    frame, found = sys._getframe(), None
    while frame:
        path = frame.f_code.co_filename
        if os.path.basename(path).startswith('test_') and os.path.dirname(os.path.abspath(path)) == TESTS:
            found = os.path.basename(path)[:-3]
        frame = frame.f_back
    return found


def get(kind, spec):
    test = _asking_test()
    if test:
        ASKED.add((test, kind, spec))
    return _load(kind, spec)


def variant(make):
    """decorator for a test function make(*spec) that patches a rule and returns the built body: its bodies are kept too.
    Their folder carries the hash of the test file, so a changed patch never gives an old body"""
    path = os.path.abspath(inspect.getfile(make))
    kind = '%s.%s' % (os.path.basename(path)[:-3], make.__name__)
    VARIANTS[kind] = (make, '%s-%s' % (kind, _digest([path, os.path.join(TESTS, 'common.py')])))
    return functools.wraps(make)(lambda *spec: get(kind, spec))
