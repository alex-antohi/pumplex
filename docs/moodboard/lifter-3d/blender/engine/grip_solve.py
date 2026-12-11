# engine/grip_solve.py (round 5 G5): tracks of the grip look page, M04. press_bar, curl_bar, hammer, raise.
#   gl_today_<k> and gl_hand_<k> = the tech_<k> track (the hand turn does not move any joint: byte-equal); gl_fore_<k> = solved again with the G3 forearm sign fix (grip_modes 'fore').
import os, sys, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, 'tests'))
import fk, solve, checks, grip_modes
KEYS = ['press_bar', 'curl_bar', 'hammer', 'raise']
sk = fk.load_skeleton('M04'); mid = checks.foot_y(sk, 0.5); TL = os.path.join(HERE, 'tracks_look')
for k in KEYS:
    t = json.load(open(os.path.join(TL, 'tech_%s_M04.json' % k)))
    for m in ('today', 'hand'): t2 = dict(t, variant='gl_%s_%s' % (m, k)); json.dump(t2, open(os.path.join(TL, 'gl_%s_%s_M04.json' % (m, k)), 'w'), default=float)
    grip_modes.apply('fore'); lift = solve.load_lift(os.path.join(solve.LIFTS_DIR, t['lift'] + '.json'), None); tr = solve.solve_lift(sk, lift); Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in tr['frames']]
    json.dump({'lift': t['lift'], 'variant': 'gl_fore_' + k, 'body': 'M04', 'implement': lift['implement']['type'], 'frames': tr['frames'], 'report': tr['report'], 'mid_y': mid, 'load_y': [checks.load_y(R) for R in Rs]}, open(os.path.join(TL, 'gl_fore_%s_M04.json' % k), 'w'), default=float)
    a = [f['angles'] if 'angles' in f else None for f in tr['frames']][:1]; print('SOLVED fore', k, len(tr['frames']), 'frames', flush=True); grip_modes.apply('today')
