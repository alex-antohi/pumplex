# exp1: (a) the current (failed round) tracks measured with Euler-free step numbers; (b) the .bak solver on today's families.json, 12 and 24 frames, smoothstep and time
import sys; sys.dont_write_bytecode = True
import os, sys, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from planlib import *
import numpy as np
sk = fk.load_skeleton('M04'); IDX = ['flex', 'abd', 'rot', 'elbow', 'twist', 'elev', 'prot']
import solve as cur
print('--- (a) current tracks, M04')
for k in ['press_bar', 'press_db', 'upright_safe', 'upright_ref', 'curl_bar', 'curl_db', 'hammer', 'raise', 'front_raise', 'shrug']:
    tr = json.load(open(os.path.join(ENG, 'tracks', k + '_M04.json'))); qs = [np.array([f['q'][i] for i in IDX]) for f in tr['frames']]; poses = [cur.track_pose(f) for f in tr['frames']]
    print('%-13s' % k, show(metrics(sk, qs, poses)))
bak = load_bak()
jobs = [('press_bar', None), ('press_db', None), ('upright', 'safe'), ('upright', 'ref'), ('curl_bar', None), ('curl_db', None), ('hammer', None), ('raise', None), ('front_raise', None), ('shrug', None)]
for fpr in (12, 24):
    print('--- (b) .bak solver, lifts_flat (the old flat lift files), fpr', fpr)
    for lid, v in jobs:
        t0 = time.time(); tr = bak.solve_lift(sk, os.path.join(ENG, 'lifts_flat', lid + '.json'), v, fpr=fpr); dt = time.time() - t0
        qs = [np.array([f['q'][i] for i in IDX]) for f in tr['frames']]; poses = [bak.track_pose(f) for f in tr['frames']]; m = metrics(sk, qs, poses)
        print('%-13s %5.1fs nfk %5d err %.2f relax %s |' % (lid + ('_' + v if v else ''), dt, tr['nfk'], max(f['fist_err'] for f in tr['frames']), [(r['what'], r['by']) for r in tr['report']]), show(m))
        if lid in ('press_bar', 'upright') and fpr == 24:
            for i, f in enumerate(tr['frames']): print('     %2d u %.3f ' % (i, f['u']), ' '.join('%s %6.1f' % (a, f['q'][a]) for a in IDX), 'fist', [round(x, 1) for x in f['fist']])
