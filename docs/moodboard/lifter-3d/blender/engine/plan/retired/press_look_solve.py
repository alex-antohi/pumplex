# engine/press_look_solve.py: solves the press look variants on M04 only (the other bodies have no 3D body yet; their old tracks_look stay) with the current engine (balance on) and writes tracks_look/<variant>_M04.json (frames only).
# hips variants (side view only are rendered): *_more_hs = hip_px 1.5, *_more_hm = hip_px 3. variants: bar / db_new = NONE (press_lean 0: step 11 only), *_small = press_lean 4, *_more = press_lean 8. db_old (old hand spacing) is not touched. Run: blender -b -P engine/press_look_solve.py
import os, sys, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import fk, solve
os.makedirs(os.path.join(HERE, 'tracks_look'), exist_ok=True)
for base, lid in (('bar', 'press_bar'), ('db_new', 'press_db')):
    for suffix, L, HIP in (('', 0.0, 0.0), ('_small', 4.0, 0.0), ('_more', 8.0, 0.0), ('_more_hs', 8.0, 1.5), ('_more_hm', 8.0, 3.0)):
        var = base + suffix; sk = fk.load_skeleton('M04'); lift = solve.load_lift(os.path.join(solve.LIFTS_DIR, lid + '.json'), None); lift['press_lean'] = dict(lift['press_lean'], deg=L, hip_px=HIP)
        tr = solve.solve_lift(sk, lift); th = [f['lean']['theta'] for f in tr['frames']]
        json.dump({'lift': lid, 'variant': var, 'body': 'M04', 'implement': lift['implement']['type'], 'frames': tr['frames'], 'report': tr['report']}, open(os.path.join(HERE, 'tracks_look', var + '_M04.json'), 'w'), default=float)
        print('SOLVED', var, 'frames', len(tr['frames']), 'whole-body lean %.1f..%.1f' % (min(th), max(th)), flush=True)
