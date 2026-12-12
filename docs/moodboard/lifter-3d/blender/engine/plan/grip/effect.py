# plan/grip/effect.py: what the two drawing fixes do to the press numbers (step 5/6). NO engine file is edited: the fixes are patched in memory.
#   base  = the engine as it is
#   fore  = forearm block twists WITH the hand (sign fix: fk.fk + ik.arm_ik_batch Rfb)
#   both  = fore + the hand MESH turned +90 deg about the forearm axis at the wrist (L; mirror on R) in fk 'parts' (centre of mass re-done)
# python effect.py [press_bar|press_db ...]   -> plan/grip/effect.json
import sys, os, json, math, time
G = os.path.dirname(os.path.abspath(__file__)); E = os.path.dirname(os.path.dirname(G)); sys.dont_write_bytecode = True; sys.path.insert(0, E); sys.path.insert(0, os.path.join(E, 'tests'))
import numpy as np
import fk, ik, solve, checks, rep
from common import BODIES, skel, step_metrics, lift_path
_fk, _share, _batch = fk.fk, fk.forearm_twist_share, ik.arm_ik_batch
def batch_fixed(sk, F, a, phis, *ar, **kw):
    B = _batch(sk, F, a, phis, *ar, **kw); v = sk['J']['wrist_L'] - sk['J']['elbow_L']; bone = v / np.linalg.norm(v); ang = +np.radians(B['q'][:, 4]) / 2.0
    Kx = np.array([[0, -bone[2], bone[1]], [bone[2], 0, -bone[0]], [-bone[1], bone[0], 0]]); Rax = np.eye(3) + np.sin(ang)[:, None, None] * Kx + (1 - np.cos(ang))[:, None, None] * (Kx @ Kx); B['Rfb'] = B['Rf'] @ Rax; return B
def fk_turned(sk, pose, limits='clamp', carrying='skeleton'):
    R = _fk(sk, pose, limits, carrying); C = fk.rz(math.radians(90.0))
    for s in 'LR': R['parts']['hand_' + s] = R['parts']['hand_' + s] @ fk.piv(C if s == 'L' else fk.S @ C @ fk.S, sk['J']['wrist_' + s])
    wt = sk['part_weight']; cen = sk['part_centre']; R['com'] = sum(wt[k] * (R['parts'][k] @ np.append(cen[k], 1))[:3] for k in wt) / sum(wt.values()); return R
def mode(m):
    fk.fk = _fk; fk.forearm_twist_share = _share; ik.arm_ik_batch = _batch
    if m in ('fore', 'both'): fk.forearm_twist_share = lambda t: (-t / 2.0, -t / 2.0); ik.arm_ik_batch = batch_fixed
    if m == 'both': fk.fk = fk_turned
lifts = [a for a in sys.argv[1:]] or ['press_bar', 'press_db']; out = {}
for LIFT in lifts:
    GT = 'bar' if LIFT == 'press_bar' else 'dumbbell'
    for b in BODIES:
        sk = skel(b); base = None
        for m in ('base', 'fore', 'both'):
            mode(m); t0 = time.time(); tr = solve.solve_lift(sk, lift_path(LIFT), None); dt = time.time() - t0; fr = tr['frames']; mt = step_metrics(sk, fr, solve.track_pose); poses = [solve.track_pose(f) for f in fr]; us = [f['u'] for f in fr]
            Rs = [fk.fk(sk, p, limits='off') for p in poses]; Rf = [fk.fk(sk, p, limits='off') for p in tr.get('fine', [])]; hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); htop = float(hb['z'][1])
            gh, _ = checks.gear_gap(sk, Rs, GT, 'head'); gh_f = checks.gear_gap(sk, Rf, GT, 'head')[0] if Rf else float('nan'); gc, _ = checks.gear_gap(sk, Rs, GT, 'chest')
            top = max(range(len(fr)), key=lambda i: fr[i]['u']); lean = [abs(math.degrees(math.atan2(v[1], abs(v[2]) + 1e-9))) for R, f in zip(Rs, fr) if hb['z'][0] - 4 <= f['fist'][2] <= htop + 3.3 for v in [R['joints']['wrist_L'] - R['joints']['elbow_L']]]
            per, worst, items = checks.limit_excess(poses, wrist_lim=((-12, 12), (-30, 30))); face = checks.face_checks(sk, Rs, us, plate=10.5 if GT == 'bar' else None)
            q = np.array([[f['q'][k] for k in solve.IDX] + list(f.get('wrist', (0, 0))) for f in fr]); body_lean = max(abs(f.get('lean', {}).get('theta', 0.0)) for f in fr)
            dq = 0.0 if base is None else float(np.abs(q - base['q']).max()); dfist = 0.0 if base is None else max(float(np.linalg.norm(R['fist']['L'] - R0['fist']['L'])) for R, R0 in zip(Rs, base['Rs']))
            if base is None: base = {'q': q, 'Rs': Rs}
            out['%s_%s_%s' % (LIFT, b, m)] = dict(mt, head_gap=gh, head_gap_fine=gh_f, chest_gap=gc, elbow_top=fr[top]['q']['elbow'], side_lean=max(lean or [0.0]), excess=worst, face_lockout=face['face_free_lockout_min'], face_low=face['face_free_low_half_min'], body_lean=body_lean, dq_vs_base=dq, dfist_vs_base=dfist, seconds=dt)
            print('%-9s %s %-4s turn %5.1f fist %5.2f jump %.2f | head gap %.2f fine %.2f chest %.2f | elbow top %4.1f side lean %2.0f excess %.1f | face %s / %s | body lean %.2f | vs base: joint angles %.2f deg, fist %.1e px | %.1fs' % (
                  LIFT, b, m, mt['turn_max'], mt['fist_step'], mt['jump'], gh, gh_f, gc, fr[top]['q']['elbow'], max(lean or [0.0]), worst, face['face_free_lockout_min'], face['face_free_low_half_min'], body_lean, dq, dfist, dt), flush=True)
mode('base'); json.dump(out, open(os.path.join(G, 'effect.json'), 'w'), default=float, indent=1)
