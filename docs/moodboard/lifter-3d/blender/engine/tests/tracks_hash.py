# tracks_hash.py <tag> [compare_tag]: md5 of the frames of every track (10 lift keys x 5 bodies) -> plan/runs/hash_<tag>.json; with compare_tag: lists the keys that differ. Used by round 4b ("byte-equal to before").
import os, sys, hashlib; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve
a = sys.argv[sys.argv.index('--') + 1:]; tag = a[0]; cmp_ = a[1] if len(a) > 1 else None; only = a[2].split(',') if len(a) > 2 else None; out = {}
for lid, v in JOBS:
    if only and key(lid, v) not in only: continue
    for b in BODIES:
        tr = solve.solve_lift(skel(b), lift_path(lid), v); out[key(lid, v) + '_' + b] = hashlib.md5(json.dumps(tr['frames'], default=float, sort_keys=True).encode()).hexdigest()
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 'hash_%s.json' % tag), 'w'), indent=0)
if cmp_:
    ref = json.load(open(os.path.join(ENG, 'plan', 'runs', 'hash_%s.json' % cmp_))); diff = sorted(k for k in out if ref.get(k) != out[k]); print('DIFFERENT from %s: %d of %d' % (cmp_, len(diff), len(out)), diff)
else: print('HASHED', len(out))
