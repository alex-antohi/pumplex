# exp2: where the solve time goes (current solve.py, read-only: nothing is written). One process, nothing else running.
import sys; sys.dont_write_bytecode = True
import os, time, cProfile, pstats, io
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from planlib import *
import solve as cur
sk = fk.load_skeleton('M04')
q = np.array([40.0, 20, -26, 123, -47, 0, 0.5, 0, 0, 0]); lift = cur.load_lift(os.path.join(ENG, 'lifts', 'press_bar.json')); L = cur.landmarks(sk); lift = cur.prepare_lift(sk, L, lift); fs = cur.FrameSolver(sk, L, lift); g = cur.make_goal(sk, L, lift, 0.6)
t0 = time.time()
for _ in range(300): R = fs.run(q)
t_fk = (time.time() - t0) / 300
t0 = time.time()
for _ in range(300): fs.clearance(R, g)
t_cl = (time.time() - t0) / 300
t0 = time.time()
for _ in range(300): fs.resid(q, g, q)
t_rs = (time.time() - t0) / 300
print('ms per call: fk %.2f  clearance %.2f  resid %.2f' % (t_fk * 1e3, t_cl * 1e3, t_rs * 1e3))
pr = cProfile.Profile(); pr.enable(); t0 = time.time(); tr = cur.solve_lift(sk, os.path.join(ENG, 'lifts', 'press_bar.json')); dt = time.time() - t0; pr.disable()
print('press_bar current solver alone: %.1f s, nfk %d, unique u %d' % (dt, tr['nfk'], len(set(f['u'] for f in tr['frames']))))
s = io.StringIO(); pstats.Stats(pr, stream=s).sort_stats('cumulative').print_stats(14); print(s.getvalue()[:3500])
