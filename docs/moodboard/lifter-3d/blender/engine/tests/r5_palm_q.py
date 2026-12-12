import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve
sk = skel('M04'); lift = solve.load_lift(lift_path('press_db'), None); fr = solve.solve_lift(sk, lift)['frames']; print('Q implement grip', lift['implement'].get('grip'), 'handle', lift.get('handle'))
for name, i in (('bottom', 0), ('middle', min(range(len(fr)), key=lambda i: abs(fr[i]['u'] - 0.5))), ('lockout', max(range(len(fr)), key=lambda i: fr[i]['u']))):
    R = fk.fk(sk, solve.track_pose(fr[i]), limits='off'); L = R['palm']['L']; Rr = R['palm']['R']; ax = R['grip_axis']['L']; th = R['parts']['hand_L'][:3, :3] @ np.array([0, -1.0, 0]); pm = R['parts']['hand_L'][:3, :3] @ np.array([1.0, 0, 0]); line = R['fist']['R'] - R['fist']['L']; line /= np.linalg.norm(line)
    f = lambda v: '(x %+.2f y %+.2f z %+.2f)' % tuple(v)
    print('Q %-7s u %.2f theta %s | solver palm L %s R %s (forward = y -1) | thumb axis L %s, toward other fist %+.2f | drawn palm %s drawn thumb %s | twist %.0f' % (name, fr[i]['u'], solve.grip_theta(lift['implement'], fr[i]['u']), f(L), f(Rr), f(ax), float(ax @ line), f(pm), f(th), solve.track_pose(fr[i])['forearm_twist_L']['pronation_supination']))
