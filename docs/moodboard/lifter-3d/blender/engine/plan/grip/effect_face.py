# plan/grip/effect_face.py: the SAME solved frames (engine as it is), measured twice: fk as it is / fk with the forearm block sign fixed (+ hand mesh turned). Splits "the drawing changed" from "the path changed".
import sys, os, json, math
G = os.path.dirname(os.path.abspath(__file__)); E = os.path.dirname(os.path.dirname(G)); sys.dont_write_bytecode = True; sys.path.insert(0, E); sys.path.insert(0, os.path.join(E, 'tests'))
import numpy as np
import fk, solve, checks
from common import BODIES, skel, step_metrics, lift_path
_fk, _share = fk.fk, fk.forearm_twist_share
def fk_turned(sk, pose, limits='clamp', carrying='skeleton'):
    R = _fk(sk, pose, limits, carrying); C = fk.rz(math.radians(90.0))
    for s in 'LR': R['parts']['hand_' + s] = R['parts']['hand_' + s] @ fk.piv(C if s == 'L' else fk.S @ C @ fk.S, sk['J']['wrist_' + s])
    return R
for LIFT in ('press_bar', 'press_db'):
    GT = 'bar' if LIFT == 'press_bar' else 'dumbbell'
    for b in BODIES:
        sk = skel(b); fk.fk = _fk; fk.forearm_twist_share = _share; tr = solve.solve_lift(sk, lift_path(LIFT), None); fr = tr['frames']; us = [f['u'] for f in fr]; row = []
        for m in ('as is', 'hand turned', 'forearm fixed', 'both'):
            fk.forearm_twist_share = (lambda t: (-t / 2.0, -t / 2.0)) if m in ('forearm fixed', 'both') else _share; fk.fk = fk_turned if m in ('hand turned', 'both') else _fk
            Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; face = checks.face_checks(sk, Rs, us, plate=10.5 if GT == 'bar' else None); mt = step_metrics(sk, fr, solve.track_pose)
            row.append('%s: turn %.1f jump %.2f face %s / %s (<40%%: %d)' % (m, mt['turn_max'], mt['jump'], face['face_free_lockout_min'], face['face_free_low_half_min'], face['frames_under_40pct']))
        print(LIFT, b, ' | '.join(row), flush=True)
