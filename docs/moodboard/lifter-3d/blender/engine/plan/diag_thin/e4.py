# exp 4: with the right shoulder reading (e3, OUT 90, no allowance): where is the speed jump? per frame u, block turns, their sum, fist step
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thinlib import *
import e3
rep.limit_cost = e3.limit_cost; rep.pick_branch = e3.pick_branch
patch = {'twist_allow': None}
for kv in ARGS[1:]:
    k, v = kv.split('='); patch[k] = float(v) if k not in ('retime_passes', 'samples') else int(v)
for b in (ARGS[0].split(',') if ARGS else BODIES):
    sk, fr, out = run_engine(b, patch); o = measure(sk, fr, b, 99.0); n = len(fr); Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; print(line(b, o))
    T = [[geo(Rs[i]['parts'][k][:3, :3], Rs[(i + 1) % n]['parts'][k][:3, :3]) for k in ('upper_arm_L', 'forearm_L', 'hand_L')] for i in range(n)]; S = [sum(t) for t in T]; pk = max(S)
    print('   u    ', ' '.join('%5.2f' % f['u'] for f in fr)); print('   sum  ', ' '.join('%5.1f' % s for s in S)); print('   max  ', ' '.join('%5.1f' % max(t) for t in T)); print('   hand ', ' '.join('%5.1f' % t[2] for t in T))
    print('   fist ', ' '.join('%5.2f' % float(np.linalg.norm(Rs[(i + 1) % n]['fist']['L'] - Rs[i]['fist']['L'])) for i in range(n))); print('   djump', ' '.join('%5.2f' % (abs(S[(i + 1) % n] - S[i]) / pk) for i in range(n)))
