# engine/tech_solve.py (G9, round 6 A12 + fix round): solves the 9 lifts on M04 and the lifts x bodies that had posture failures (EXTRA) with the general arm rules and the general standing rules -> tracks_look/tech_<key>_<body>.json
# (frames = 24 x rep length, the mid-foot y of THAT body for the page line, the rep length). Run: tests/runb.sh tech_solve.py (no Blender needed for the numbers). Argument: a body or a lift key limits the run (both optional).
import os, sys, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, 'tests'))
import fk, solve, checks
LIFTS = ['press_bar', 'press_db', 'curl_bar', 'curl_db', 'hammer', 'raise', 'front_raise', 'upright', 'shrug']
EXTRA = {'curl_bar': ('M44', 'F44'), 'front_raise': ('F00', 'M44', 'M00', 'F44'), 'press_bar': ('F00',), 'press_db': ('M00', 'F44')}          # the posture failures of the round 6 listing (now fixed): shown by the BODY switch of technique.html
JOBS = [(l, 'M04') for l in LIFTS] + [(l, b) for l, bs in EXTRA.items() for b in bs]
only = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
os.makedirs(os.path.join(HERE, 'tracks_look'), exist_ok=True)
for lid, body in JOBS:
    if only and lid not in only and body not in only: continue
    sk = fk.load_skeleton(body); mid = checks.foot_y(sk, 0.5); lift = solve.load_lift(os.path.join(solve.LIFTS_DIR, lid + '.json'), None); tr = solve.solve_lift(sk, lift); Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in tr['frames']]
    json.dump({'lift': lid, 'variant': 'tech_' + lid, 'body': body, 'implement': lift['implement']['type'], 'frames': tr['frames'], 'report': tr['report'], 'mid_y': mid, 'load_y': [checks.load_y(R) for R in Rs], 'rep_length': tr['curve']['rep_length'], 'weight': solve.lift_weight(sk, lift)},
              open(os.path.join(HERE, 'tracks_look', 'tech_%s_%s.json' % (lid, body)), 'w'), default=lambda o: o.tolist() if hasattr(o, 'tolist') else float(o))
    print('SOLVED', lid, body, len(tr['frames']), 'frames, rep length %.3f' % tr['curve']['rep_length'], flush=True)
