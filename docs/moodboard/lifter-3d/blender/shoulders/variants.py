# builds shoulders/lifter_{A,B,C}.blend from the base lifter (copies; nothing existing is touched)
import bpy, os, math, numpy as np
here = os.path.dirname(os.path.abspath(__file__)); base = os.path.dirname(here)
BASE = os.path.join(base, 'lifter_lightdetail_L16_U2_F0.blend')
X0 = 10.0
def narrow(ob, wt):   # remove outer columns: x' = x - sign * clamp(|x| - X0, 0, D(z)), D(z) from the torso's own half width W(z) at integer z
    me = ob.data; n = len(me.vertices); co = np.empty(n * 3, np.float32); me.vertices.foreach_get('co', co); co = co.reshape(n, 3)
    zr = np.round(co[:, 2]).astype(int); W = {}
    for z in np.unique(zr): W[z] = np.abs(co[(zr == z) & (np.abs(co[:, 0]) > 0)][:, 0]).max()
    Wr = lambda z: max(W.get(z, 0), W.get(z - 1, 0))   # row width at a level: widest of the rows around it
    D = {z: max(0.0, wt(Wr(z))) for z in W}
    d = np.array([D[z] for z in zr]); ax = np.abs(co[:, 0])
    co[:, 0] = np.sign(co[:, 0]) * (ax - np.clip(ax - X0, 0, d)); me.vertices.foreach_set('co', co.ravel()); me.update()
    return D
def build(name, wt, jx, tilt=0.0):
    bpy.ops.wm.open_mainfile(filepath=BASE)
    if wt: D = narrow(bpy.data.objects['M04_torso'], wt); print(name, {k: v for k, v in sorted(D.items()) if v})
    for s, sg in (('L', -1), ('R', 1)):
        o = bpy.data.objects['shoulder_' + s]; o.location.x = sg * jx; o.rotation_euler[1] = math.radians(-sg * tilt)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(here, 'lifter_%s.blend' % name))
import sys
v = sys.argv[sys.argv.index('--') + 1]
if v == 'A': build('A', None, 34.5)
if v == 'B': build('B', lambda W: min(4.0, W - 18.0), 30.0)
if v == 'C': build('C', lambda W: W - 20.0, 20.0, 7.0)
