# engine/tech_solve.py (G9): solves the 10 lift keys on M04 with the general standing rules -> tracks_look/tech_<key>_M04.json (frames + the mid-foot y for the page line). Run: tests/runb.sh tech_solve.py
import os, sys, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, 'tests'))
import fk, solve, checks
JOBS = [('press_bar', None), ('press_db', None), ('curl_bar', None), ('curl_db', None), ('hammer', None), ('raise', None), ('front_raise', None), ('upright', 'safe'), ('upright', 'ref'), ('shrug', None)]
sk = fk.load_skeleton('M04'); mid = checks.foot_y(sk, 0.5); os.makedirs(os.path.join(HERE, 'tracks_look'), exist_ok=True)
for lid, v in JOBS:
    key = lid + ('_' + v if v else ''); lift = solve.load_lift(os.path.join(solve.LIFTS_DIR, lid + '.json'), v); tr = solve.solve_lift(sk, lift); Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in tr['frames']]
    json.dump({'lift': lid, 'variant': 'tech_' + key, 'body': 'M04', 'implement': lift['implement']['type'], 'frames': tr['frames'], 'report': tr['report'], 'mid_y': mid, 'load_y': [checks.load_y(R) for R in Rs]}, open(os.path.join(HERE, 'tracks_look', 'tech_%s_M04.json' % key), 'w'), default=float)
    print('SOLVED', key, len(tr['frames']), 'frames', flush=True)
