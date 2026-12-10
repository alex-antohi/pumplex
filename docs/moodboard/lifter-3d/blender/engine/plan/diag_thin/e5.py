# exp 5: ONE solve, then frames read from a CONTINUOUS path: the DP's swivel staircase (5 deg notches) is smoothed, the frames sit at eased steps of the motion of that smooth path and each frame is the closed-form arm
# at its own u and swivel (no second / third DP pass, so the timing cannot move the path). With the right shoulder reading of e3 (OUT 90), no allowance.  args: bodies  key=value ...
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thinlib import *
import e3
ORIG = (rep.limit_cost, rep.pick_branch); rep.limit_cost = e3.limit_cost; rep.pick_branch = e3.pick_branch
BL = ('upper_arm_L', 'forearm_L', 'hand_L')
def smooth_arr(x, passes):
    x = np.array(x, float)
    for _ in range(passes): x[1:-1] = 0.25 * x[:-2] + 0.5 * x[1:-1] + 0.25 * x[2:]
    return x
def trap_lin(x, e=0.25):
    """trapezoid with straight ramps (constant acceleration): the smallest frame-to-frame speed change for a given ramp length"""
    x = min(1.0, max(0.0, x)); v = 1.0 / (1.0 - e)
    if x < e: return v * x * x / (2 * e)
    if x <= 1 - e: return v * (e / 2 + (x - e))
    return 1.0 - trap_lin(1.0 - x, e)
def frame_s(fpr, tempo, e, fn):
    rest, up, hold, down, tail = (list(tempo) + [0] * 5)[:5]; S = float(rest + up + hold + down + tail); a, b, c, d = rest / S, (rest + up) / S, (rest + up + hold) / S, (S - tail) / S; out = []
    for i in range(fpr):
        t = i / float(fpr); out.append(0.0 if (t <= a or t >= d) else fn((t - a) / (b - a), e) if t < b else 1.0 if t <= c else 1.0 - fn((t - c) / (d - c), e))
    return out
def solve2(b, patch, sm=3, ramp='sine', sub=4):
    sk, goal_fn, P = setup(b, patch); N = P.get('samples', 41); even = [round(i / (N - 1.0), 6) for i in range(N)]; res, goals, notes, cost = rep._path_on(sk, goal_fn, even, P, None)
    phi = smooth_arr(np.unwrap([r['phi'] for r in res]), sm); hang = smooth_arr([r['hang'] for r in res], sm); ue = np.array(even)
    def arm(u):
        g = goal_fn(float(u)); r = ik.arm_ik(sk, g['F'], g['a'], float(np.interp(u, ue, phi)), g['elev'], g['prot'], hang=float(np.interp(u, ue, hang)), e_min=P.get('e_min', 0.0)); r['phi'] = float(np.interp(u, ue, phi)); return r, g
    uf = np.linspace(0.0, 1.0, (N - 1) * sub + 1); fine = [arm(u) for u in uf]; prev = None; Rf = []
    for r, g in fine:
        br = rep.pick_branch(r, tuple(P['rot_lim']), prev); q = r['q'].copy(); q[:3] = br; prev = q; R = fk.fk(sk, ik.pose_of(r, g['neck'], br), limits='off'); Rf.append(R)
    turn = np.array([max(geo(Rf[i]['parts'][k][:3, :3], Rf[i + 1]['parts'][k][:3, :3]) for k in BL) for i in range(len(uf) - 1)]); fist = np.array([float(np.linalg.norm(Rf[i + 1]['fist']['L'] - Rf[i]['fist']['L'])) for i in range(len(uf) - 1)])
    m = np.maximum(turn / P.get('retime_turn', 18.0), fist / P.get('retime_fist', 8.0)); cum = np.concatenate([[0.0], np.cumsum(m)]); sfr = frame_s(P['fpr'], P['tempo'], P.get('ease', 0.25), rep.trap if ramp == 'sine' else trap_lin)
    us = [float(np.interp(s * cum[-1], cum, uf)) for s in sfr]; frames = []; prev = None
    for i, u in enumerate(us):
        r, g = arm(u); br = rep.pick_branch(r, tuple(P['rot_lim']), prev); q = r['q'].copy(); q[:3] = br; prev = q; frames.append(frame_of(sk, i, len(us), u, r, g, br))
    return sk, frames, {'tot': float(cum[-1]), 'phi': phi, 'even': even, 'short': any(r['short'] for r, g in fine)}
if __name__ == '__main__':
    patch = {"twist_allow": None}; kw = {}
    if "old=1" in ARGS: ARGS.remove("old=1"); rep.limit_cost = ORIG[0]; rep.pick_branch = ORIG[1]; patch = {}
    for kv in ARGS[1:]:
        k, v = kv.split('=')
        if k in ('sm', 'sub'): kw[k] = int(v)
        elif k == 'ramp': kw[k] = v
        elif k == 'out': e3.OUT[0] = float(v)
        elif k == 'allow': patch['twist_allow'] = {'deg': float(v), 'u_from': 0.28, 'u_to': 0.58}
        else: patch[k] = int(v) if k in ('samples', 'nphi') else float(v)
    print('==', patch, kw, 'OUT', e3.OUT[0], flush=True)
    for b in (ARGS[0].split(',') if ARGS and ARGS[0] != 'all' else BODIES):
        t0 = time.time(); sk, fr, info = solve2(b, patch, **kw); dt = time.time() - t0; o = measure(sk, fr, b, 99.0); w, wsh = e3.new_excess(fr)
        print(line(b, o), '| new excess %.1f | motion %.2f | %.1fs | phi' % (w, info['tot'], dt), ' '.join('%.0f' % math.degrees(info['phi'][i]) for i in range(0, len(info['phi']), 4)), flush=True)
