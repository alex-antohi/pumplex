# Round 5: press lockout face free with the forearm as a BOX (checks today) and as the ELLIPSE inscribed in the box (rotation does not add corners), old forearm twist vs the new default. Also at twist 0 for reference (the same pose with the twist removed).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, checks, grip_modes
for lid in ('press_bar', 'press_db'):
    for b in BODIES:
        sk = skel(b); row = []
        for mode in ('today', 'fore'):
            grip_modes.apply(mode); lift = solve.load_lift(lift_path(lid), None); tr = solve.solve_lift(sk, lift); plate = 10.5 if lid == 'press_bar' else None; fr = tr['frames']; top = [i for i, f in enumerate(fr) if f['u'] >= 0.97]
            Rs = [fk.fk(sk, solve.track_pose(fr[i]), limits='off') for i in top]; tw = [solve.track_pose(fr[i])['forearm_twist_L']['pronation_supination'] for i in top]
            row.append((min(checks.face_free(sk, R, plate) for R in Rs), min(checks.face_free(sk, R, plate, forearm='ellipse') for R in Rs), tw[0]))
        grip_modes.apply('fore'); print('%-10s %s | forearm twist at lockout %.0f deg | BOX old %.3f new %.3f | ELLIPSE old %.3f new %.3f' % (lid, b, row[1][2], row[0][0], row[1][0], row[0][1], row[1][1]), flush=True)
print('R5FACE2 done')
