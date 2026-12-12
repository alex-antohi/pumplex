# gen_moves.py: writes moves.json (the lift animations as JOINT ANGLES, degrees, the same for every body) from a short design list.
# Run: blender -b -P gen_moves.py     It opens lifter.blend (read only) only to solve the poses where a hand has to be at a place (press, upright row);
# the curl / raise / shrug are plain angles. LEFT arm is given; the RIGHT arm is its mirror (ry and rz change sign) when "mirror" is true.
# Angles (euler XYZ, each object turns about its own joint): up = upper_X [rx, ry, rz]: rx NEGATIVE = arm swings forward, ry POSITIVE = arm swings out to its own side (L: toward -X).
#   el = fore_X rx (NEGATIVE = elbow bends, forearm swings forward).  wr = hand_X [rx, rz]: rz = roll about the forearm (-90 on L = thumb forward = neutral grip).
#   lift = shoulder_X rises by this many art px (shrug). head = [rx, rz] of M04_head (unused so far).
# Time t: 0..1 over one rep; poses are eased (Bezier) between the keys. Same timing as the approved 2D loop (22 ticks: rest 0-4, up 4-11, top 11-14, down 14-21).
import bpy, json, math, os
from mathutils import Vector, Matrix
here = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.open_mainfile(filepath=os.path.join(here, 'lifter.blend'))
O = bpy.data.objects
for n in ('fore_L', 'hand_L'): O[n].rotation_mode = 'XYZ'
O['upper_L'].rotation_mode = 'ZXY'     # upper arm = Ry(ry) Rx(rx) Rz(twist): the twist (rz) is turned first, about the arm's own axis
GRIP = Vector((-1.5, -1.5, -4.5))          # the FIST centre of the left hand in the hand's own space (centre of the palm block without the thumb: x -6.5..3.5, y -7..4, z -9..0). The right hand mirrors x.
def fk(up, el, roll=0.0):                 # up = (rx, ry, twist)
    O['upper_L'].rotation_euler = [math.radians(a) for a in up]
    O['fore_L'].rotation_euler = (math.radians(el), 0, 0)
    O['hand_L'].rotation_euler = (0, 0, math.radians(roll))
    bpy.context.view_layer.update()
    return O['hand_L'].matrix_world @ GRIP, O['fore_L'].matrix_world.translation.copy()
def solve(target, seed, roll=0.0, tw=0.0):
    x = list(seed); tgt = Vector(target)
    for it in range(200):
        p, _ = fk((x[0], x[1], tw), x[2], roll); err = p - tgt
        if err.length < 0.02: break
        J = Matrix().to_3x3()
        for c in range(3):
            y = list(x); y[c] += 0.5; q, _ = fk((y[0], y[1], tw), y[2], roll)
            for r in range(3): J[r][c] = (q[r] - p[r]) / 0.5
        lam = 0.05; A = J.transposed() @ J + Matrix.Identity(3) * lam
        d = -(A.inverted() @ (J.transposed() @ err))
        m = max(abs(d[0]), abs(d[1]), abs(d[2])); s = 12.0 / m if m > 12.0 else 1.0
        for c in range(3): x[c] += d[c] * s
        x[2] = min(x[2], 0.0)
    p, e = fk((x[0], x[1], tw), x[2], roll)
    return x, (p - tgt).length, e
SH = Vector((-34.5, 0, -60.0))
LOOP = dict(a=4 / 22, b=11 / 22, c=14 / 22, d=21 / 22)
def loop_pairs(A, B, mids=()):
    """[(t, value)] of one rep: rest -> rest (t=a) -> the rise path (mids = [(u, value)], u = fraction of the rise a..b) -> top (b..c) -> the same path down -> rest (t=d) -> rest (1)"""
    a, b, c, d = LOOP['a'], LOOP['b'], LOOP['c'], LOOP['d']
    return [(0.0, A), (a, A)] + [(a + u * (b - a), p) for u, p in mids] + [(b, B), (c, B)] + [(c + (1 - u) * (d - c), p) for u, p in reversed(mids)] + [(d, A), (1.0, A)]
def loop_keys(A, B, mids=()):
    return [{'t': round(t, 4), **p} for t, p in loop_pairs(A, B, mids)]
def pose(up=(0, 0, 0), el=0.0, wr=(0, 0), lift=0.0, head=0.0): return {'up': [round(v, 1) for v in up], 'el': round(el, 1), 'wr': list(wr), 'lift': lift, 'head': round(head, 1)}
def ik(target, pref, prev=None, roll=0.0, tag=''):
    """every branch the solver finds from a grid of seeds and upper-arm twists; take the one whose elbow is nearest to `pref` (world); used for the first pose of a path only"""
    best = None; pv = Vector(pref)
    for lim in (4.0, 9.0, 99.0):
        for tw in (0, -40, 40, -80, 80):
            for rx in range(-150, 61, 45):
                for ry in range(-60, 121, 45):
                    for el in (-40, -90, -140):
                        x, err, e = solve(target, (rx, ry, el), roll, tw)
                        if err > 0.05 or e[1] > lim or x[2] > 0.5 or x[2] < -158 or abs(x[0]) > 200 or abs(x[1]) > 130: continue
                        cost = (e - pv).length
                        if best is None or cost < best[0]: best = (cost, x + [tw], err, e)
        if best: break
    _, x, err, e = best
    print('  IK %-10s target %s -> up rx %.1f ry %.1f el %.1f tw %.0f err %.2f  elbow %s' % (tag, tuple(target), x[0], x[1], x[2], x[3], err, tuple(round(v, 1) for v in e)), flush=True)
    return x
def solve4(target, x0, roll=0.0):
    """small steps from the previous frame's pose: 4 unknowns (rx, ry, elbow, twist), 3 equations, the shortest change of angle wins"""
    x = list(x0); tgt = Vector(target)
    for it in range(120):
        p, _ = fk((x[0], x[1], x[3]), x[2], roll); err = p - tgt
        if err.length < 0.02: break
        J = [[0.0] * 4 for _ in range(3)]
        for c in range(4):
            y = list(x); y[c] += 0.5; q, _ = fk((y[0], y[1], y[3]), y[2], roll)
            for r in range(3): J[r][c] = (q[r] - p[r]) / 0.5
        A = Matrix([[sum(J[r][k] * J[s][k] for k in range(4)) + (0.3 if r == s else 0.0) for s in range(3)] for r in range(3)])
        w = A.inverted() @ (-err)
        d = [sum(J[r][c] * w[r] for r in range(3)) for c in range(4)]
        m = max(abs(v) for v in d); s_ = 8.0 / m if m > 8.0 else 1.0
        for c in range(4): x[c] += d[c] * s_
        x[2] = min(x[2], 0.0)
    p, _ = fk((x[0], x[1], x[3]), x[2], roll)
    return x, (p - tgt).length
def smooth(u): u = min(1.0, max(0.0, u)); return u * u * (3 - 2 * u)
def lerp3(a, b, u): return tuple(a[i] + (b[i] - a[i]) * u for i in range(3))
def path_move(title, gear, A, B, mids, pref, roll=0.0, tag='', head_top=0.0, first='top'):
    """A, B, mids = left-FIST targets (world). The path is eased between the waypoints, then solved FRAME BY FRAME (13 keys, t = i / 12), so the fist is exactly on the path on every rendered frame and the bar stays the same width.
    head_top = the head tilts back by this many degrees while the bar passes the face (follows the same progress)."""
    pts = [(0.0, A)] + list(mids) + [(1.0, B)]
    a, b, c, d = LOOP['a'], LOOP['b'], LOOP['c'], LOOP['d']
    def prog_at(t):        # 0 at rest, 1 at the top, one smooth rise (a..b) and one smooth fall (c..d): the speed is zero only at the two ends and the top
        if t <= a or t >= d: return 0.0
        if t < b: return smooth((t - a) / (b - a))
        if t <= c: return 1.0
        return 1.0 - smooth((t - c) / (d - c))
    def target(t):
        u = prog_at(t)
        for (u0, v0), (u1, v1) in zip(pts, pts[1:]):
            if u0 <= u <= u1: return lerp3(v0, v1, (u - u0) / (u1 - u0))
        return B
    worst = 0.0
    if first == 'top': xt = ik(B, pref, None, roll, tag); sol = {6: xt}; orders = (range(5, -1, -1), range(7, 13))   # the TOP pose picks the branch (elbow where pref says), the other frames follow it
    else: xt = ik(A, pref, None, roll, tag); sol = {0: xt}; orders = (range(1, 13),)                                    # the REST pose picks the branch
    for order in orders:
        x = xt
        for i in order:
            x, err = solve4(target(i / 12.0), x, roll); worst = max(worst, err); sol[i] = x
    keys = []
    for i in range(13):
        x = sol[i]; t = i / 12.0
        keys.append({'t': round(t, 4), **pose(up=(x[0], x[1], x[3]), el=x[2], wr=(0, roll), head=-head_top * prog_at(t))})
    print('  %s: 13 keys, worst fist error %.3f px, elbow range %.0f..%.0f' % (tag, worst, min(k['el'] for k in keys), max(k['el'] for k in keys)), flush=True)
    return dict(name=title, gear=gear, mirror=True, keys=keys)
UNDER, OVER, NEUT = 180.0, 0.0, -90.0      # hand roll: underhand (palm forward, thumb out), overhand (the mesh's rest: thumb in), neutral (thumb forward)
MOVES = {}
# ---- curls: the upper arm hangs at the side (elbow fixed), only the elbow bends ----
MOVES['curl_bar'] = dict(name='Barbell curl', gear='bar', mirror=True, keys=loop_keys(pose(up=(-4, 0, 0), el=-45, wr=(0, UNDER)), pose(up=(-4, 0, 0), el=-125, wr=(0, UNDER))))
MOVES['curl_db'] = dict(name='Dumbbell curl', gear='db', mirror=True, keys=loop_keys(pose(up=(-2, 8, 0), el=-8, wr=(0, UNDER)), pose(up=(-2, 8, 0), el=-118, wr=(0, UNDER))))
MOVES['hammer'] = dict(name='Hammer curl', gear='db', mirror=True, keys=loop_keys(pose(up=(-8, 8, 0), el=-8, wr=(0, NEUT)), pose(up=(-8, 8, 0), el=-112, wr=(0, NEUT))))
# ---- lateral raise: elbows slightly bent and fixed, arms rise 30 degrees in front of straight out (scapular plane) to 84, dumbbells end-on ----
MOVES['raise'] = dict(name='Lateral raise', gear='db', mirror=True, keys=loop_keys(pose(up=(0, 0, 0), el=-10, wr=(0, NEUT)), pose(up=(-30, 84, 0), el=-10, wr=(0, NEUT))))
# ---- shrug: only the shoulders lift (4 px), arms straight, dumbbells at the sides, overhand ----
MOVES['shrug'] = dict(name='Shrug', gear='db', mirror=True, keys=loop_keys(pose(wr=(0, OVER)), pose(wr=(0, OVER), lift=4.0)))
# ---- press and upright row: the fist path is the design (left fist, world px; torso axis x = 0), solved frame by frame ----
# press: overhand, a bit wider than the shoulders (fist x -38), bar in a straight vertical line 16 px in front of the axis (it must pass in front of the face), head tilts back 12 degrees
MOVES['press_bar'] = path_move('Overhead press, barbell', 'bar', (-38, -19, -54), (-38, -19, -30), [(0.5, (-38, -19, -42))], (-40, -6, -73), OVER, 'press_bar', 12.0, 'rest')
MOVES['press_db'] = path_move('Overhead press, dumbbells', 'db', (-39, -10, -54), (-39, -8, -30), [(0.5, (-39, -10, -42))], (-40, -6, -73), OVER, 'press_db', 0.0, 'rest')
# upright row: overhand, medium-narrow (fists 54 px apart), bar slides up the front of the body (16 px in front of the axis)
MOVES['upright'] = path_move('Upright row', 'bar_short', (-30, -22, -86), (-30, -22, -60), [(0.5, (-30, -22, -73))], (-46, -9, -57), OVER, 'upright')
json.dump({'about': 'joint angles in degrees, same for every body. LEFT arm given, RIGHT = mirror (ry, rz change sign). t 0..1 over one rep, eased between keys. See gen_moves.py for the axes. head = tilt of the head (negative = back).',
           'frames_per_rep': 12, 'moves': MOVES}, open(os.path.join(here, 'moves.json'), 'w'), indent=1)
print('wrote moves.json', list(MOVES))
