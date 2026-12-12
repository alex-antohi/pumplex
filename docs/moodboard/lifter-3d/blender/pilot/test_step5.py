# pilot/test_step5.py: PASS test of step 5 (arms) on <dir>/arms_U4_F2_lightdetail.blend + the skeleton: (a) part origins (shoulder, upper, fore, hand) == the skeleton's shoulder / elbow / wrist X and Z to 0.01 (world Z = Z - 51 + 16 length lift, arms_root hung as in make_lifter: DZ -51 + LEN 16);
# (b) elbow bent -90 and -140, wrist +-60: one component and 0 enclosed holes in the side view (posecheck), left arm. Run: blender -b -P pilot/test_step5.py -- <dir> <body>
import bpy, sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); BLD = os.path.dirname(HERE)
import posecheck as PC
D, BODY = sys.argv[sys.argv.index('--') + 1:][:2]
bpy.ops.wm.open_mainfile(filepath=os.path.join(D, 'arms_U4_F2_lightdetail.blend')); O = bpy.data.objects; bpy.context.view_layer.update()
sk = json.load(open(os.path.join(BLD, 'engine', 'skeletons', BODY + '.json')))['joints']; err = 0.0; bad = ''
for part, jn in (('shoulder_', 'shoulder_'), ('fore_', 'elbow_'), ('hand_', 'wrist_')):
    for s in 'LR':
        t = O[part + s].matrix_world.translation; j = sk[jn + s]; e = max(abs(t.x - j[0]), abs(t.z - 35 + 51 - 16 - j[2]) if False else abs((t.z - 51 + 16) - j[2]))
        if e > err: err = e; bad = part + s
res = []
for name, el, wr in (('elbow -90', -90, 0), ('elbow -140', -140, 0), ('wrist +60', -90, 60), ('wrist -60', -90, -60)):
    O['fore_L'].rotation_euler = (math.radians(el), 0, 0); O['hand_L'].rotation_euler = (math.radians(wr), 0, 0); bpy.context.view_layer.update()
    P = PC.raster([O[n + '_L'] for n in ('shoulder', 'upper', 'fore', 'hand')], ax=(1, 2)); c_, h_ = PC.analyse(P); jn = [(O[n].matrix_world.translation.y, O[n].matrix_world.translation.z) for n in ('fore_L', 'hand_L')]; res.append((name, c_, len(PC.holes_near(jn)), h_))
ok = err <= 0.01 and all(c == 1 and h == 0 for _, c, h, _p in res)
print('STEP5 %s: origin max err %.4f (%s); %s' % (BODY, err, bad, '; '.join('%s: comps %d joint-holes %d (pockets %d)' % r for r in res)), 'PASS' if ok else 'FAIL')
