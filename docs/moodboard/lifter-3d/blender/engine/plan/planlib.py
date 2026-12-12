# engine/plan/planlib.py: helpers for the read-only planning experiments (no engine file is changed). Run scripts with blender -b -P.
import os, sys, json, math, time, importlib.machinery
sys.dont_write_bytecode = True
import numpy as np
PLAN = os.path.dirname(os.path.abspath(__file__)); ENG = os.path.dirname(PLAN)
if ENG not in sys.path: sys.path.insert(0, ENG)
import fk
def load_bak():
    """the last good solver, loaded read-only from the .bak file under another module name"""
    return importlib.machinery.SourceFileLoader('solve_bak', os.path.join(ENG, 'solve_before_clearance.py.bak')).load_module()
def sh_R(q): return fk.ry(math.radians(q[1])) @ fk.rx(-math.radians(q[0])) @ fk.rz(math.radians(q[2]))
def geo(Ra, Rb): return math.degrees(math.acos(max(-1.0, min(1.0, (np.trace(Ra.T @ Rb) - 1) / 2))))
def rows(q, wr=0.0): return (-q[0], q[1], q[2], -q[3], wr, q[5])
def metrics(sk, qs, poses):
    """qs: list of q arrays (IDX order) per frame (loop), poses: fk poses. -> dict of step numbers"""
    n = len(qs); A = [rows(q) for q in qs]
    sp = [sum(abs(A[(i + 1) % n][c] - A[i][c]) for c in range(6)) for i in range(n)]; pk = max(sp) or 1.0
    jump = max(abs(sp[(i + 1) % n] - sp[i]) for i in range(n)) / pk
    eul = max(abs(A[(i + 1) % n][c] - A[i][c]) for i in range(n) for c in range(5))
    Rs = [fk.fk(sk, p, limits='off') for p in poses]
    g_sh = [geo(sh_R(qs[i]), sh_R(qs[(i + 1) % n])) for i in range(n)]
    d_el = [abs(qs[(i + 1) % n][3] - qs[i][3]) for i in range(n)]; d_tw = [abs(qs[(i + 1) % n][4] - qs[i][4]) for i in range(n)]
    def part_step(name): return [geo(Rs[i]['parts'][name][:3, :3], Rs[(i + 1) % n]['parts'][name][:3, :3]) for i in range(n)]
    ua, fa, ha = part_step('upper_arm_L'), part_step('forearm_L'), part_step('hand_L')
    fist = [float(np.linalg.norm(Rs[(i + 1) % n]['fist']['L'] - Rs[i]['fist']['L'])) for i in range(n)]
    # physical speed jump: the same rule as speed_jump_ratio but on the world turn of the three arm blocks (no Euler angles)
    ps = [ua[i] + fa[i] + ha[i] for i in range(n)]; ppk = max(ps) or 1.0; pjump = max(abs(ps[(i + 1) % n] - ps[i]) for i in range(n)) / ppk
    return {'euler_jump': round(jump, 2), 'euler_step': round(eul, 1), 'sh_geo': round(max(g_sh), 1), 'd_elbow': round(max(d_el), 1), 'd_twist': round(max(d_tw), 1),
            'upper_turn': round(max(ua), 1), 'fore_turn': round(max(fa), 1), 'hand_turn': round(max(ha), 1), 'fist_step': round(max(fist), 2), 'phys_jump': round(pjump, 2), 'Rs': Rs}
def show(m): return ' '.join('%s %s' % (k, v) for k, v in m.items() if k != 'Rs')
