# finds the HANDS TOGETHER pose per figure: grid over shoulder raise / inward swing and elbow bends; fists must not clip each other and the forearms stay in front of the chest
import bpy, os, sys, json, math, itertools, numpy as np
here = os.path.dirname(os.path.abspath(__file__)); V = sys.argv[sys.argv.index('--') + 1]
bpy.ops.wm.open_mainfile(filepath=os.path.join(here, 'lifter_%s.blend' % V))
O = bpy.data.objects
loc = {k: np.array([tuple(v.co) for v in O[k].data.vertices]) for k in ('fore_L', 'hand_L', 'fore_R', 'hand_R')}
def world(k):
    m = np.array(O[k].matrix_world); p = loc[k]; return p @ m[:3, :3].T + m[:3, 3]
def setp(sx, sz, fx, fz):
    for s, sg in (('L', 1), ('R', -1)):
        O['shoulder_' + s].rotation_euler = (math.radians(-sx), 0, math.radians(sg * sz))
        O['fore_' + s].rotation_euler = (math.radians(-fx), math.radians(sg * fz), 0)
def ev():
    bpy.context.view_layer.update()
    L = np.vstack([world('fore_L'), world('hand_L')]); R = np.vstack([world('fore_R'), world('hand_R')]); hL = world('hand_L'); hR = world('hand_R')
    gap = R[:, 0].min() - L[:, 0].max(); hgap = hR[:, 0].min() - hL[:, 0].max()
    ok = True
    for P in (L, R):
        m = np.abs(P[:, 0]) < 20
        if m.any() and P[m, 1].max() > -15.5: ok = False
    zc = (hL[:, 2].mean() + hR[:, 2].mean()) / 2
    return gap, hgap, ok, zc, (hL[:, 1].mean() + hR[:, 1].mean()) / 2
best = None
for sx, sz, fx, fz in itertools.product(range(60, 111, 10), range(0, 101, 10), (-30, 0, 15, 30, 45, 60), range(-120, 121, 15)):
    setp(sx, sz, fx, fz); gap, hgap, ok, zc, yc = ev()
    if not ok or gap < 0.0 or not (-54 <= zc <= -34): continue
    key = hgap + 0.0 * gap
    if best is None or key < best[0]: best = (key, (sx, sz, fx, fz), gap, hgap, zc, yc)
print('BEST', V, best)
# refine with 2-degree steps around the best
sx0, sz0, fx0, fz0 = best[1]
for sx, sz, fx, fz in itertools.product(range(sx0 - 8, sx0 + 9, 2), range(sz0 - 8, sz0 + 9, 2), range(fx0 - 10, fx0 + 11, 5), range(fz0 - 10, fz0 + 11, 5)):
    setp(sx, sz, fx, fz); gap, hgap, ok, zc, yc = ev()
    if not ok or gap < 0.0 or not (-54 <= zc <= -34): continue
    if hgap < best[0]: best = (hgap, (sx, sz, fx, fz), gap, hgap, zc, yc)
print('REFINED', V, best)
json.dump({'p': best[1], 'gap_fists': float(best[3]), 'gap_any': float(best[2])}, open(os.path.join(here, 'hands_%s.json' % V), 'w'))
