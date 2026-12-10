# engine/press_look_solve.py: solves the press look variants on the 5 bodies (current engine, nothing changed) and writes tracks_look/<variant>_<body>.json (frames only).
# variants: bar = press_bar; db_new = press_db as it is; db_old = press_db with the OLD hand spacing (route x of the old waypoints), same code. Run: blender -b -P engine/press_look_solve.py
import os, sys, json, copy
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import fk, solve
OLD_X = [[0, 0.7], [0.35, 0.74], [0.6, 0.66], [0.82, 0.6], [1, 0.54]]
os.makedirs(os.path.join(HERE, 'tracks_look'), exist_ok=True)
for var, lid in (('bar', 'press_bar'), ('db_new', 'press_db'), ('db_old', 'press_db')):
    for b in ['M04', 'F00', 'M44', 'M00', 'F44']:
        sk = fk.load_skeleton(b); lift = solve.load_lift(os.path.join(solve.LIFTS_DIR, lid + '.json'), None)
        if var == 'db_old': lift['route'] = dict(lift['route'], x=OLD_X)
        tr = solve.solve_lift(sk, lift); pull = max(f['pull_px'] for f in tr['frames'])
        json.dump({'lift': lid, 'variant': var, 'body': b, 'implement': lift['implement']['type'], 'frames': tr['frames'], 'report': tr['report']}, open(os.path.join(HERE, 'tracks_look', var + '_' + b + '.json'), 'w'), default=float)
        print('SOLVED', var, b, 'frames', len(tr['frames']), 'goal pulled up to %.2f px' % pull, flush=True)
