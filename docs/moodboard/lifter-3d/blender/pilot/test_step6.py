# pilot/test_step6.py: PASS test of step 6 (legs C) on <dir>/legs2_C.blend: (a) part origins hip / knee / ankle == the skeleton's X and Z to 0.01 (Z + the 16 length lift); (b) the left leg with the knee bent 120: one component, 0 enclosed holes (side view, posecheck);
# (c) the two thighs do not overlap (voxel overlap of thigh_L / thigh_R cells, rows 85..112).  Run: blender -b -P pilot/test_step6.py -- <dir> <body>
import bpy, sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); BLD = os.path.dirname(HERE)
import posecheck as PC
D, BODY = sys.argv[sys.argv.index('--') + 1:][:2]
bpy.ops.wm.open_mainfile(filepath=os.path.join(D, 'legs2_C.blend')); O = bpy.data.objects; bpy.context.view_layer.update()
sk = json.load(open(os.path.join(BLD, 'engine', 'skeletons', BODY + '.json')))['joints']
err = 0.0
for s, sg in (('L', 'L'), ('R', 'R')):
    for part, jn in (('hip_', 'hip_'), ('shin_', 'knee_'), ('shoe_', 'ankle_')):
        t = O[part + s].matrix_world.translation; j = sk[jn + s]; err = max(err, abs(t.x - j[0]), abs(t.z + 16 - j[2]))
for s in 'L': O['shin_' + s].rotation_euler = (math.radians(120), 0, 0); O['shoe_' + s].rotation_euler = (0, 0, 0)
bpy.context.view_layer.update()
P = PC.raster([O['thigh_L'], O['shin_L'], O['shoe_L']], ax=(1, 2)); comps, holes = PC.analyse(P)
for s in 'L': O['shin_' + s].rotation_euler = (0, 0, 0)
bpy.context.view_layer.update()
def cells(ob):
    mw = ob.matrix_world; S = set()
    for p in ob.data.polygons:
        c = mw @ p.center; n = (mw.to_3x3() @ p.normal).normalized(); q = c - n * 0.5; S.add(tuple(int(math.floor(t + 1e-6)) for t in (q.x, q.y, q.z)))
    return S
a = cells(O['thigh_L']); b = cells(O['thigh_R']); ov = len({c for c in a & b if -(c[2] + 16) - 16 >= 85})
ok = err <= 0.01 and comps == 1 and holes == 0 and ov == 0
print('STEP6 %s: origin max err %.4f, knee 120: components %d holes %d, thigh surface overlap %d' % (BODY, err, comps, holes, ov), 'PASS' if ok else 'FAIL')
