# T1: solve.leg_pose + track_pose reading frame['legs']. 200 random (t -4..4, k 5..15, H -8..8) per body: toe and ankle slide < 1e-6, shoe flat < 1e-6 (toe minus ankle vector unchanged), joints inside joints.json, k = 10 alone: hip drop 0.15 px (0.1..0.3) and hip y move < 0.01.
# Byte-equal tracks: tests/tracks_hash.py (run after this: compare with base0).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import solve, random
random.seed(4); bad = 0; out = {}
for b in BODIES:
    sk = skel(b); fr0 = {'q': {k: 0.0 for k in IDX}, 'neck': 0.0, 'u': 0.0}; R0 = fk.fk(sk, {}, limits='off'); J0 = R0['joints']; flat0 = J0['toe_L'] - J0['ankle_L']
    lim = {'hip': solve.rng('hip', 'flexion_extension'), 'knee': solve.rng('knee', 'flexion'), 'ankle': solve.rng('ankle', 'dorsiflexion_plantarflexion')}
    slide = flat = 0.0; inl = True; worst = {}
    for _ in range(200):
        t, k, H = random.uniform(-4, 4), random.uniform(5, 15), random.uniform(-8, 8); fr = dict(fr0, **solve.leg_pose(sk, t, k, H)); R = fk.fk(sk, solve.track_pose(fr), limits='off'); J = R['joints']
        slide = max(slide, max(float(np.linalg.norm(J[j] - J0[j])) for j in ('toe_L', 'ankle_L', 'toe_R', 'ankle_R'))); flat = max(flat, max(float(np.linalg.norm((J['toe_' + s] - J['ankle_' + s]) - (J0['toe_' + s] - J0['ankle_' + s]))) for s in 'LR'))
        L = fr['legs']; inl = inl and all(lim[n][0] <= L[n] <= lim[n][1] for n in ('hip', 'knee', 'ankle')); worst['hip'] = max(worst.get('hip', -99), L['hip']); worst['ankle'] = max(worst.get('ankle', -99), L['ankle'])
    fr = dict(fr0, **solve.leg_pose(sk, 0.0, 10.0, 0.0)); J = fk.fk(sk, solve.track_pose(fr), limits='off')['joints']; drop = float(J0['pelvis'][2] - J['pelvis'][2]); dy = abs(float(J['pelvis'][1] - J0['pelvis'][1]))
    ok = slide < 1e-6 and flat < 1e-6 and inl and 0.1 <= drop <= 0.3 and dy < 0.01; bad += 0 if ok else 1; out[b] = dict(slide=slide, flat=flat, in_limits=inl, drop=drop, dy=dy)
    print('%s %s | slide %.0e flat %.0e | joints inside %s (hip max %.1f of %s, ankle max %.1f of %s) | k=10 alone: hip drop %.3f px, hip y %.4f px' % ('PASS' if ok else 'FAIL', b, slide, flat, inl, worst['hip'], lim['hip'], worst['ankle'], lim['ankle'], drop, dy), flush=True)
json.dump(out, open(os.path.join(ENG, 'plan', 'runs', 't1.json'), 'w')); print('T1', 'PASS' if bad == 0 else 'FAIL (%d)' % bad)
