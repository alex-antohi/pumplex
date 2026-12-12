# gen_moves.py: writes moves.json (the lift animations as JOINT ANGLES, degrees, the same for every body) from a short design list. Round 3: applies MOVES-RESEARCH.md.
# Run: blender -b -P gen_moves.py     It opens the BASE blend (read only) only to solve the poses where a fist has to be at a place (presses, upright row).
# BASE = longest legs (L16), arms U2_F0 (upper arm +2 px), look lightdetail. The whole figure stands 16 px higher than the old files: targets below are in the OLD frame
# (torso frame, shoulder at z -60) and get ZOFF added, so the numbers of the research can be used as they are.
# LEFT arm given; the RIGHT arm is its mirror (ry and rz change sign) when "mirror" is true.
# Angles (degrees; each object turns about its own joint): up = upper_X [rx, ry, rz]: rx NEGATIVE = arm swings forward, ry POSITIVE = arm swings out to its own side, rz = twist (turned first, about the arm's own axis).
#   el = fore_X rx (NEGATIVE = elbow bends, forearm swings forward).  wr = hand_X [rx, rz]: rz = roll about the forearm (0 = overhand, 180 = underhand, -90 = thumb forward = neutral).
#   lift = shoulder_X rises by this many art px (shrug / press lockout). head = tilt of M04_head (negative = back).
# Time t: 0..1 over one rep; every move has its own timing ticks (of 22) a, b, c, d = end of rest, end of rise, end of top hold, end of fall.
import bpy, json, math, os
from mathutils import Vector, Matrix
here = os.path.dirname(os.path.abspath(__file__))
BASE = 'lifter_lightdetail_L16_U2_F0.blend'
ZOFF = 16.0
bpy.ops.wm.open_mainfile(filepath=os.path.join(here, BASE))
O = bpy.data.objects
for n in ('fore_L', 'hand_L'): O[n].rotation_mode = 'XYZ'
O['upper_L'].rotation_mode = 'ZXY'     # upper arm = Ry(ry) Rx(rx) Rz(twist)
SHZ = O['shoulder_L'].location.z
GRIP = Vector((-1.5, -1.5, -4.5))         # the FIST centre of the left hand in the hand's own space (palm block without the thumb). The right hand mirrors x.
def fk(up, el, roll=0.0, lift=0.0):
    O['shoulder_L'].location.z = SHZ + lift
    O['upper_L'].rotation_euler = [math.radians(a) for a in up]
    O['fore_L'].rotation_euler = (math.radians(el), 0, 0)
    O['hand_L'].rotation_euler = (0, 0, math.radians(roll))
    bpy.context.view_layer.update()
    return O['hand_L'].matrix_world @ GRIP, O['fore_L'].matrix_world.translation.copy()
def solve(target, seed, roll=0.0, tw=0.0, lift=0.0):
    x = list(seed); tgt = Vector(target)
    for it in range(200):
        p, _ = fk((x[0], x[1], tw), x[2], roll, lift); err = p - tgt
        if err.length < 0.02: break
        J = Matrix().to_3x3()
        for c in range(3):
            y = list(x); y[c] += 0.5; q, _ = fk((y[0], y[1], tw), y[2], roll, lift)
            for r in range(3): J[r][c] = (q[r] - p[r]) / 0.5
        A = J.transposed() @ J + Matrix.Identity(3) * 0.05
        d = -(A.inverted() @ (J.transposed() @ err))
        m = max(abs(d[0]), abs(d[1]), abs(d[2])); s = 12.0 / m if m > 12.0 else 1.0
        for c in range(3): x[c] += d[c] * s
        x[2] = min(x[2], 0.0)
    p, e = fk((x[0], x[1], tw), x[2], roll, lift)
    return x, (p - tgt).length, e
def solve4(target, x0, roll=0.0, lift=0.0):
    """small steps from the previous frame's pose: 4 unknowns (rx, ry, elbow, twist), 3 equations, the shortest change of angle wins"""
    x = list(x0); tgt = Vector(target)
    for it in range(150):
        p, _ = fk((x[0], x[1], x[3]), x[2], roll, lift); err = p - tgt
        if err.length < 0.02: break
        J = [[0.0] * 4 for _ in range(3)]
        for c in range(4):
            y = list(x); y[c] += 0.5; q, _ = fk((y[0], y[1], y[3]), y[2], roll, lift)
            for r in range(3): J[r][c] = (q[r] - p[r]) / 0.5
        A = Matrix([[sum(J[r][k] * J[s][k] for k in range(4)) + (0.3 if r == s else 0.0) for s in range(3)] for r in range(3)])
        w = A.inverted() @ (-err)
        d = [sum(J[r][c] * w[r] for r in range(3)) for c in range(4)]
        m = max(abs(v) for v in d); s_ = 8.0 / m if m > 8.0 else 1.0
        for c in range(4): x[c] += d[c] * s_
        x[2] = min(x[2], 0.0)
    p, _ = fk((x[0], x[1], x[3]), x[2], roll, lift)
    return x, (p - tgt).length
def smooth(u): u = min(1.0, max(0.0, u)); return u * u * (3 - 2 * u)
def lerp3(a, b, u): return tuple(a[i] + (b[i] - a[i]) * u for i in range(3))
def timing(a, b, c, d): return dict(a=a / 22.0, b=b / 22.0, c=c / 22.0, d=d / 22.0)
TIM = {'curl': timing(2, 8, 10, 21), 'press': timing(3, 9, 12, 21), 'raise': timing(2, 8, 11, 21), 'shrug': timing(2, 7, 12, 21), 'upright': timing(2, 8, 10, 21)}
def prog_at(t, T):
    """0 at rest, 1 at the top: one smooth rise (a..b), the hold (b..c), one smooth fall (c..d); about 1:2 up : down"""
    a, b, c, d = T['a'], T['b'], T['c'], T['d']
    if t <= a or t >= d: return 0.0
    if t < b: return smooth((t - a) / (b - a))
    if t <= c: return 1.0
    return 1.0 - smooth((t - c) / (d - c))
def loop_pairs(A, B, T, mids=()):
    a, b, c, d = T['a'], T['b'], T['c'], T['d']
    return [(0.0, A), (a, A)] + [(a + u * (b - a), p) for u, p in mids] + [(b, B), (c, B)] + [(c + (1 - u) * (d - c), p) for u, p in reversed(mids)] + [(d, A), (1.0, A)]
def loop_keys(A, B, T, mids=()): return [{'t': round(t, 4), **p} for t, p in loop_pairs(A, B, T, mids)]
def pose(up=(0, 0, 0), el=0.0, wr=(0, 0), lift=0.0, head=0.0): return {'up': [round(v, 1) for v in up], 'el': round(el, 1), 'wr': [round(wr[0], 1), round(wr[1], 1)], 'lift': round(lift, 2), 'head': round(head, 1)}
def ik(target, pref, roll=0.0, lift=0.0, tag=''):
    """first pose of a path: Gauss-Newton on 4 angles (rx, ry, elbow, twist) with the fist on the target AND the elbow pulled toward `pref` (world), from a grid of seeds, then the fist is made exact;
    the solution with the elbow nearest to `pref` wins"""
    import numpy as np
    tgt = np.array(target, float); pv = np.array(pref, float); best = None
    def res(x, w):
        p, e = fk((x[0], x[1], x[3]), min(x[2], 0.0), roll, lift)
        return np.concatenate([np.array(p) - tgt, w * (np.array(e) - pv)])
    for rx0 in (-90, -30, 30):
        for ry0 in (0, 60, 120):
            x = np.array([rx0, ry0, -100.0, 0.0])
            for w in (0.6, 0.3, 0.15):
                for it in range(40):
                    r = res(x, w); J = np.zeros((6, 4))
                    for c in range(4):
                        y = x.copy(); y[c] += 0.5; J[:, c] = (res(y, w) - r) / 0.5
                    dx = -np.linalg.solve(J.T @ J + 0.5 * np.eye(4), J.T @ r); m = np.abs(dx).max()
                    x = x + dx * (10.0 / m if m > 10.0 else 1.0); x[2] = min(x[2], 0.0)
            xs, err = solve4(tuple(target), list(x), roll, lift); p, e = fk((xs[0], xs[1], xs[3]), xs[2], roll, lift)
            if err > 0.05 or xs[2] > 0.5 or xs[2] < -158 or e[1] > 4.0: continue
            cost = (np.array(e) - pv).dot(np.array(e) - pv) ** 0.5 + 0.05 * abs(xs[3])
            if best is None or cost < best[0]: best = (cost, list(xs), err, e)
    _, x, err, e = best
    print('  IK %-12s target %s -> up rx %.1f ry %.1f el %.1f tw %.0f err %.2f  elbow %s (wish %s)' % (tag, tuple(round(v, 1) for v in target), x[0], x[1], x[2], x[3], err, tuple(round(v, 1) for v in e), tuple(round(v, 1) for v in pref)), flush=True)
    return x
def W(p): return (p[0], p[1], p[2] + ZOFF)            # old-frame point -> this base's world
def pl(pairs, u):
    """piecewise-linear value over progress u in 0..1; pairs [(u0, v0), ...]"""
    for (u0, v0), (u1, v1) in zip(pairs, pairs[1:]):
        if u0 <= u <= u1: return v0 if u1 == u0 else v0 + (v1 - v0) * smooth((u - u0) / (u1 - u0))
    return pairs[-1][1]
def path_move(title, gear, A, B, mids, pref, T, roll=0.0, tag='', first='rest', lift_top=0.0, lift_from=0.4, head=None):
    """A, B, mids = left-FIST world targets in the OLD frame (mids = [(u, point)], u = progress of the rise). The path is eased (smooth rise, hold, smooth fall), then solved FRAME BY FRAME
    (13 keys, t = i / 12): the fist is exactly on the path in every rendered frame and the bar keeps its width. lift_top = shoulders rise this much, ramped over progress lift_from..1.
    head = [(u, degrees back)] over progress."""
    pts = [(0.0, W(A))] + [(u, W(p)) for u, p in mids] + [(1.0, W(B))]
    def target(u):
        for (u0, v0), (u1, v1) in zip(pts, pts[1:]):
            if u0 <= u <= u1: return lerp3(v0, v1, (u - u0) / (u1 - u0))
        return pts[-1][1]
    lift_at = lambda u: lift_top * smooth((u - lift_from) / (1.0 - lift_from))
    worst = 0.0; i0 = 6 if first == 'top' else 0
    x0 = ik(pts[-1][1] if first == 'top' else pts[0][1], W(pref), roll, lift_at(1.0 if first == 'top' else 0.0), tag)
    sol = {i0: x0}; orders = (range(i0 - 1, -1, -1), range(i0 + 1, 13)) if first == 'top' else (range(1, 13),)
    for order in orders:
        x = x0
        for i in order:
            u = prog_at(i / 12.0, T); x, err = solve4(target(u), x, roll, lift_at(u)); worst = max(worst, err); sol[i] = x
    keys = []
    for i in range(13):
        x = sol[i]; t = i / 12.0; u = prog_at(t, T)
        keys.append({'t': round(t, 4), **pose(up=(x[0], x[1], x[3]), el=x[2], wr=(0, roll), lift=lift_at(u), head=-pl(head, u) if head else 0.0)})
    print('  %s: 13 keys, worst fist error %.3f px, elbow %.0f..%.0f, start pose rx %.0f ry %.0f tw %.0f' % (tag, worst, min(k['el'] for k in keys), max(k['el'] for k in keys), keys[0]['up'][0], keys[0]['up'][1], keys[0]['up'][2]), flush=True)
    return dict(name=title, gear=gear, mirror=True, timing=T, keys=keys)
UNDER, OVER, NEUT = 180.0, 0.0, -90.0      # hand roll: underhand (palm forward, thumb out), overhand (thumb in), neutral (thumb forward)
MOVES = {}
def simple(name, gear, A, B, T, mids=()): return dict(name=name, gear=gear, mirror=True, timing=T, keys=loop_keys(A, B, T, mids))
# ---- curls: nearly straight start (-22), top -130, 6..8 degrees of upper-arm drift (the elbow moves about 2-4 px) ----
MOVES['curl_bar'] = simple('Barbell curl', 'bar', pose(up=(-8, 0, 0), el=-26, wr=(0, UNDER)), pose(up=(-12, 0, 0), el=-130, wr=(0, UNDER)), TIM['curl'])
# dumbbell curl: the wrist turns from neutral to underhand during the first half of the rise (-90 -> -180: the thumb turns OUT)
MOVES['curl_db'] = simple('Dumbbell curl', 'db', pose(up=(-2, 8, 0), el=-8, wr=(0, NEUT)), pose(up=(-10, 8, 0), el=-125, wr=(0, -180.0)), TIM['curl'],
                          [(0.5, pose(up=(-6, 8, 0), el=-60, wr=(0, -180.0)))])
MOVES['hammer'] = simple('Hammer curl', 'db', pose(up=(-3, 8, 0), el=-8, wr=(0, NEUT)), pose(up=(-10, 8, 0), el=-120, wr=(0, NEUT)), TIM['curl'])
# ---- lateral raise: elbows bent 15 and fixed, arms rise to 84 from straight down (shoulder height), 20 or 30 degrees in front of straight out ----
for fw in (20, 30):
    MOVES['raise_%d' % fw] = simple('Lateral raise, %d forward' % fw, 'db', pose(up=(-3, 6, 0), el=-15, wr=(0, NEUT)), pose(up=(-fw, 81, 0), el=-15, wr=(0, NEUT)), TIM['raise'])
# ---- shrug with a BARBELL: overhand, arms nearly straight and a little forward (the bar clears the shorts), shoulders up 6 px, long hold ----
MOVES['shrug'] = simple('Barbell shrug', 'bar', pose(up=(-14, 0, 0), el=-8, wr=(0, OVER)), pose(up=(-14, 0, 0), el=-8, wr=(0, OVER), lift=6.0), TIM['shrug'])
# ---- overhead press, barbell. head back only while the bar passes the face (chin to brow); shoulders rise 6 px over the top half ----
# V1 front lockout: the bar ends in front of the face; V2 head through: the bar ends over the head, the head comes forward in the last frames
MOVES['press_bar_v1'] = path_move('Overhead press, barbell, V1 front lockout', 'bar', (-38, -17, -54), (-38, -16, -19.3), [(0.5, (-38, -17, -38))], (-40, -6, -73), TIM['press'], OVER, 'press_bar_v1', 'rest', 6.0, 0.4,
                                  [(0.0, 0.0), (0.2, 12.0), (0.6, 12.0), (0.9, 0.0), (1.0, 0.0)])
MOVES['press_bar_v2'] = path_move('Overhead press, barbell, V2 head through', 'bar', (-38, -17, -54), (-38, -5, -16.2), [(0.6, (-38, -17, -36)), (0.85, (-38, -17, -21))], (-40, -6, -73), TIM['press'], OVER, 'press_bar_v2', 'rest', 6.0, 0.4,
                                  [(0.0, 0.0), (0.2, 14.0), (0.7, 14.0), (0.9, 0.0), (1.0, -3.0)])
# ---- dumbbell press: start at jaw height, elbows under the wrists, up and slightly in, lockout over the shoulders ----
MOVES['press_db'] = path_move('Overhead press, dumbbells', 'db', (-47, -7, -46), (-37, -2, -18.0), [(0.5, (-43, -5, -34))], (-50, -5, -66), TIM['press'], OVER, 'press_db', 'rest', 4.0, 0.5)
# ---- upright row: start with straight arms, bar at the lower chest at the top, elbows at shoulder height, bar close to the body, 54 px grip ----
MOVES['upright'] = path_move('Upright row', 'bar_short', (-33, -14.5, -94), (-33, -20, -66), [(0.5, (-33, -17, -80))], (-50, -6, -58), TIM['upright'], OVER, 'upright', 'top', 2.0, 0.4)
json.dump({'about': 'joint angles in degrees, same for every body. LEFT arm given, RIGHT = mirror (ry, rz change sign). t 0..1 over one rep, eased between keys. See gen_moves.py for the axes. head = tilt of the head (negative = back).',
           'base': BASE, 'frames_per_rep': 12, 'moves': MOVES}, open(os.path.join(here, 'moves.json'), 'w'), indent=1)
print('wrote moves.json', list(MOVES))
