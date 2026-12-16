"""The tests, with the bodies they need built side by side first. From lifter-3d:

    uv run --with numpy --with scipy --with pillow python -B style_rule/tests/run.py [test names] [-v] [--jobs 4]

A test name is as for unittest, with or without 'style_rule.tests.' (test_legs, test_legs.Legs.test_x).
A body that is not in needed.json yet is built when its test asks for it, and is added to needed.json."""
import argparse
import importlib
import json
import multiprocessing
import os
import sys
import time
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
LIFTER = os.path.dirname(os.path.dirname(TESTS))
NEEDED = os.path.join(TESTS, 'needed.json')
PREFIX = 'style_rule.tests.'


def peak_mb():
    """the largest memory this process has held"""
    if os.name != 'nt':
        import resource
        return resource.getrusage(resource.RUSAGE_SELF).ru_maxrss / 1024
    import ctypes
    from ctypes import wintypes

    class Counters(ctypes.Structure):
        _fields_ = [('cb', wintypes.DWORD), ('faults', wintypes.DWORD)] + [(n, ctypes.c_size_t) for n in (
            'PeakWorkingSetSize', 'WorkingSetSize', 'a', 'b', 'c', 'd', 'e', 'f')]
    c = Counters(cb=ctypes.sizeof(Counters))
    kernel, psapi = ctypes.WinDLL('kernel32'), ctypes.WinDLL('psapi')
    kernel.GetCurrentProcess.restype = wintypes.HANDLE
    psapi.GetProcessMemoryInfo.argtypes = [wintypes.HANDLE, ctypes.c_void_p, wintypes.DWORD]
    psapi.GetProcessMemoryInfo(kernel.GetCurrentProcess(), ctypes.byref(c), c.cb)
    return c.PeakWorkingSetSize / 2 ** 20


def make(task):
    """one body, in a worker process -> (process id, its peak memory, the error if the build failed)"""
    kind, spec = task
    error = None
    try:
        from style_rule.tests import body_cache
        if kind:
            importlib.import_module(PREFIX + kind.split('.')[0])
        body_cache.get(kind, spec)
    except Exception as e:          # the test that needs this body will show the error
        error = '%s %s: %r' % (kind, spec, e)
    return os.getpid(), peak_mb(), error


def read_needed():
    try:
        with open(NEEDED, encoding='utf-8') as fh:
            return {(test, kind, tuple(spec)) for test, rows in json.load(fh).items() for kind, *spec in rows}
    except FileNotFoundError:
        return set()


def write_needed(needed):
    tests = sorted({t for t, _, _ in needed})
    lines = ['%s: [\n  %s]' % (json.dumps(t), ',\n  '.join(json.dumps([k, *s]) for k, s in sorted(((k, s) for u, k, s in needed if u == t), key=repr)))
             for t in tests]
    with open(NEEDED, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write('{\n' + ',\n'.join(lines) + '\n}\n')


def main():
    p = argparse.ArgumentParser()
    p.add_argument('names', nargs='*')
    p.add_argument('-v', '--verbose', action='store_true')
    p.add_argument('--jobs', type=int, default=min(4, os.cpu_count() or 1))
    args = p.parse_args()
    start = time.time()
    sys.path[:] = [LIFTER] + [x for x in sys.path if os.path.abspath(x or '.') != TESTS]
    from style_rule.tests import body_cache

    names = [n if n.startswith('style_rule') else PREFIX + n for n in args.names]
    loader = unittest.TestLoader()
    suite = loader.loadTestsFromNames(names) if names else loader.discover(TESTS, top_level_dir=LIFTER)
    wanted = {n.split('.')[2] for n in names if n.count('.') >= 2}
    needed = read_needed()
    tasks, seen = [], set()
    for test, kind, spec in sorted(needed, key=repr):
        if (wanted and test not in wanted) or (kind, spec) in seen:
            continue
        seen.add((kind, spec))
        if kind:
            try:
                importlib.import_module(PREFIX + kind.split('.')[0])
            except ImportError:
                continue
            if kind not in body_cache.VARIANTS:
                continue
        if not os.path.exists(body_cache.path_of(kind, spec)):
            tasks.append((kind, spec))

    jobs = max(1, min(args.jobs, len(tasks)))
    peaks = {}
    if tasks:
        print('building %d of %d bodies in %d processes' % (len(tasks), len(seen), jobs), flush=True)
        for var in ('OMP_NUM_THREADS', 'OPENBLAS_NUM_THREADS', 'MKL_NUM_THREADS'):
            os.environ.setdefault(var, '1')         # one thread each: the processes are the parallel part
        with multiprocessing.get_context('spawn').Pool(jobs) as pool:
            for done, (pid, peak, error) in enumerate(pool.imap_unordered(make, tasks), 1):
                peaks[pid] = max(peak, peaks.get(pid, 0))
                if error:
                    print('not built:', error, flush=True)
                if done % 25 == 0 or done == len(tasks):
                    print('  %d bodies, %.0f s' % (done, time.time() - start), flush=True)
    building = sum(peaks.values()) + (peak_mb() if peaks else 0)
    built = time.time() - start

    result = unittest.TextTestRunner(verbosity=2 if args.verbose else 1).run(suite)

    new = body_cache.ASKED - needed
    if new:
        write_needed(needed | new)
        print('%d entries added to needed.json' % len(new))
    print('bodies %.0f s, all %.0f s; peak memory: building %.0f MB (sum of all processes), tests %.0f MB' % (built, time.time() - start, building, peak_mb()))
    return 0 if result.wasSuccessful() else 1


if __name__ == '__main__':
    sys.exit(main())
