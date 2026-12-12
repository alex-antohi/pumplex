# shared helpers of the thin-body diagnosis (scratch; imports the engine, changes nothing in it)
import os, sys, math, json, copy
HERE = os.path.dirname(os.path.abspath(__file__)); ENG = os.path.dirname(os.path.dirname(HERE)); sys.path.insert(0, os.path.join(ENG, 'tests'))
from common import *
import solve, rep, checks, ik
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
def setup(b, patch=None):
    """-> sk, goal_fn, P (family values of press_bar, patched with the dict `patch`)"""
    sk = skel(b); lift = solve.load_lift(lift_path('press_bar'), None); L = solve.landmarks(sk); lift = solve.prepare_lift(sk, L, lift); P = dict(lift['path_solver']); T = lift.get('tempo', [0, 7, 1, 8, 0])
    P = dict(P, frames_up=24 * T[1] / float(sum(T)), fpr=24, tempo=list(T))
    if patch: P.update(patch)
    goal_fn, info = solve.press_route(sk, L, lift, lift['route'], P.get('e_min', 0.0), lift['implement']['width']); return sk, goal_fn, P
def frame_of(sk, i, n, u, r, g, br):
    q = r['q'].copy(); q[:3] = br; R = fk.fk_arm(sk, ik.pose_of(r, g['neck'], br))
    return {'t': i / n, 'u': u, 'q': {k: float(q[c]) for c, k in enumerate(IDX)}, 'neck': g['neck'], 'wrist': [float(r['wrist'][0]), float(r['wrist'][1])], 'fist': [float(v) for v in R['fist']['L']], 'fist_err': float(np.linalg.norm(R['fist']['L'] - g['F'])), 'phi': math.degrees(r['phi']) if 'phi' in r else None}
def measure(sk, fr, b, allow_deg=12.0):
    """the step 5 + step 6 numbers of a track"""
    m = step_metrics(sk, fr, solve.track_pose); poses = [solve.track_pose(f) for f in fr]; Rs = [fk.fk(sk, p, limits='off') for p in poses]; hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); htop = float(hb['z'][1])
    gh, _ = checks.gear_gap(sk, Rs, 'bar', 'head'); gc, _ = checks.gear_gap(sk, Rs, 'bar', 'chest'); top = max(range(len(fr)), key=lambda i: fr[i]['u']); lean = []
    for R, f in zip(Rs, fr):
        if hb['z'][0] - 4 <= f['fist'][2] <= htop + 3.3:
            v = R['joints']['wrist_L'] - R['joints']['elbow_L']; lean.append(abs(math.degrees(math.atan2(v[1], abs(v[2]) + 1e-9))))
    per, worst, items = checks.limit_excess(poses, wrist_lim=((-12, 12), (-30, 30))); ferr = max(f['fist_err'] for f in fr)
    lim = (27.0, 9.5 if b == 'M04' else 10.0, 0.6, 14.0 if b == 'M04' else 24.0)
    out = dict(turn=m['turn_max'], fist=m['fist_step'], jump=m['jump'], lean=round(max(lean or [0.0]), 1), head=gh, chest=gc, el_top=round(fr[top]['q']['elbow'], 1), over=round(fr[top]['fist'][2] - htop, 1), excess=worst, ferr=ferr)
    out['ok'] = out['turn'] <= lim[0] and out['fist'] <= lim[1] and out['jump'] <= lim[2] and out['lean'] <= lim[3] and gh >= 0.9 and gc >= -0.01 and worst <= 2.0 + allow_deg and ferr < 1e-6
    return out
def line(b, o): return '%s %s turn %5.1f fist %5.2f jump %.2f lean %4.1f | head %.2f chest %.2f el_top %.1f over %.1f excess %.1f ferr %.0e' % ('PASS' if o['ok'] else 'FAIL', b, o['turn'], o['fist'], o['jump'], o['lean'], o['head'], o['chest'], o['el_top'], o['over'], o['excess'], o['ferr'])
def run_engine(b, patch=None):
    """the engine's own rep.solve_rep (unchanged) with patched family values -> frames, out"""
    sk, goal_fn, P = setup(b, patch); us = [solve.tempo_u(i / 24.0, P['tempo']) for i in range(24)]; out = rep.solve_rep(sk, goal_fn, us, P); return sk, out['frames'], out
def phis_of(out_frames): return None
