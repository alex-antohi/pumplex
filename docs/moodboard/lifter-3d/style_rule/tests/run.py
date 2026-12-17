"""The tests, with the bodies they need built side by side first. From lifter-3d:

    uv run --with numpy --with scipy --with pillow python -B style_rule/tests/run.py [test names] [-v] [--jobs 4] [--log FILE]

A test name is as for unittest, with or without 'style_rule.tests.' (test_legs, test_legs.Legs.test_x).
A body that is not in needed.json yet is built when its test asks for it, and is added to needed.json.

The test files run side by side, each in its own process, the longest first (at most 2 processes, 3 with more than 2 GB free); heights_checks runs one test method
at a time. Each file is reported as soon as it ends, on the screen and in the log (default: cache/last_run.log), so a long run can be read while it runs."""
import argparse
import importlib
import io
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
CACHE = os.path.join(os.path.dirname(TESTS), 'cache')
TIMES = os.path.join(CACHE, 'test_times.json')      # seconds of each piece in the last run: the longest start first
SPLIT = ('heights_checks.Heights',)                 # one process for each test method of these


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


def free_mb():
    if os.name != 'nt':
        return os.sysconf('SC_AVPHYS_PAGES') * os.sysconf('SC_PAGE_SIZE') / 2 ** 20
    import ctypes

    class Status(ctypes.Structure):
        _fields_ = [('length', ctypes.c_ulong), ('load', ctypes.c_ulong)] + [(n, ctypes.c_ulonglong) for n in ('total', 'free', 'a', 'b', 'c', 'd', 'e')]
    st = Status(length=ctypes.sizeof(Status))
    ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(st))
    return st.free / 2 ** 20


def cases(suite):
    for t in suite:
        yield from cases(t) if isinstance(t, unittest.TestSuite) else [t]


def pieces(suite):
    """{piece: the test ids of it}: a test file, or one test method of a split class"""
    out = {}
    for t in cases(suite):
        short = t.id()[len(PREFIX):] if t.id().startswith(PREFIX) else t.id()
        module, rest = short.split('.')[0], short.split('.')[1:]
        key = short if '.'.join([module] + rest[:1]) in SPLIT else module
        out.setdefault(key, []).append(t.id())
    return out


def run_piece(task):
    """one piece, in a worker process of its own"""
    piece, ids, verbose = task
    start, out = time.time(), io.StringIO()
    sys.path[:] = [LIFTER] + [x for x in sys.path if os.path.abspath(x or '.') != TESTS]
    from style_rule.tests import body_cache
    result = unittest.TextTestRunner(stream=out, verbosity=2 if verbose else 1).run(unittest.TestLoader().loadTestsFromNames(ids))
    bad = [(kind, t.id(), text) for kind, rows in (('FAIL', result.failures), ('ERROR', result.errors)) for t, text in rows]
    bad += [('ERROR', t.id(), 'passes, but is marked as a known failure\n') for t in result.unexpectedSuccesses]
    return dict(piece=piece, ran=result.testsRun, bad=bad, known=[t.id() for t, _ in result.expectedFailures], skipped=len(result.skipped),
                output=out.getvalue() if verbose else '', seconds=time.time() - start, peak=peak_mb(), asked=list(body_cache.ASKED))


def read_times():
    try:
        with open(TIMES, encoding='utf-8') as fh:
            return json.load(fh)
    except (FileNotFoundError, ValueError):
        return {}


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
    p.add_argument('--log', default=os.path.join(CACHE, 'last_run.log'))
    args = p.parse_args()
    os.makedirs(os.path.dirname(os.path.abspath(args.log)), exist_ok=True)
    log = open(args.log, 'w', encoding='utf-8', newline='\n')

    def say(text):
        print(text, flush=True)
        log.write(text + '\n')
        log.flush()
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
        say('building %d of %d bodies in %d processes' % (len(tasks), len(seen), jobs))
        for var in ('OMP_NUM_THREADS', 'OPENBLAS_NUM_THREADS', 'MKL_NUM_THREADS'):
            os.environ.setdefault(var, '1')         # one thread each: the processes are the parallel part
        with multiprocessing.get_context('spawn').Pool(jobs) as pool:
            for done, (pid, peak, error) in enumerate(pool.imap_unordered(make, tasks), 1):
                peaks[pid] = max(peak, peaks.get(pid, 0))
                if error:
                    say('not built: ' + error)
                if done % 25 == 0 or done == len(tasks):
                    say('  %d bodies, %.0f s' % (done, time.time() - start))
    building = sum(peaks.values()) + (peak_mb() if peaks else 0)
    built = time.time() - start

    times = read_times()
    work = sorted(pieces(suite).items(), key=lambda x: -times.get(x[0], 1e9))        # a new piece counts as long
    workers = max(1, min(args.jobs, 3 if free_mb() > 2048 else 2, len(work)))
    say('%d tests in %d pieces, %d processes' % (sum(len(i) for _, i in work), len(work), workers))
    for var in ('OMP_NUM_THREADS', 'OPENBLAS_NUM_THREADS', 'MKL_NUM_THREADS'):
        os.environ.setdefault(var, '1')
    ran, skipped, failures, errors, known, asked, done_times, peak = 0, 0, 0, 0, [], set(), {}, 0
    with multiprocessing.get_context('spawn').Pool(workers, maxtasksperchild=1) as pool:
        for r in pool.imap_unordered(run_piece, [(piece, ids, args.verbose) for piece, ids in work]):
            f = sum(1 for k, _, _ in r['bad'] if k == 'FAIL')
            ran, skipped, failures, errors = ran + r['ran'], skipped + r['skipped'], failures + f, errors + len(r['bad']) - f
            known += r['known']
            asked |= {(t, k, tuple(spec)) for t, k, spec in r['asked']}
            done_times[r['piece']] = round(r['seconds'], 1)
            peak = max(peak, r['peak'])
            say('%-4s %5.0f s  %s (%d tests%s)' % ('FAIL' if r['bad'] else 'ok', r['seconds'], r['piece'], r['ran'],
                                                  ', %d bad results' % len(r['bad']) if r['bad'] else ''))
            if r['output']:
                say(r['output'])
            for kind, test, text in r['bad']:
                say('%s\n%s: %s\n%s\n%s' % ('=' * 70, kind, test, '-' * 70, text))
    write_times = dict(times, **done_times)
    with open(TIMES, 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(write_times, fh, indent=1, sort_keys=True)

    new = (asked | body_cache.ASKED) - needed
    if new:
        write_needed(needed | new)
        say('%d entries added to needed.json' % len(new))
    say('slowest: ' + ', '.join('%s %.0f s' % (n, t) for n, t in sorted(done_times.items(), key=lambda x: -x[1])[:5]))
    for test in known:
        say('known failure: ' + test)
    say('Ran %d tests in %.0f s' % (ran, time.time() - start - built))
    counts = [('failures', failures), ('errors', errors), ('skipped', skipped), ('expected failures', len(known))]
    said = ', '.join('%s=%d' % c for c in counts if c[1])
    good = not failures and not errors
    say(('OK' if good else 'FAILED') + (' (%s)' % said if said else ''))
    say('bodies %.0f s, all %.0f s; peak memory: building %.0f MB (sum of all processes), tests %.0f MB (the largest process)' % (built, time.time() - start, building, peak))
    return 0 if good else 1


if __name__ == '__main__':
    sys.exit(main())
