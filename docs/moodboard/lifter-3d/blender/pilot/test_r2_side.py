# pilot/test_r2_side.py: ROUND 2 step 3: side silhouette of <dir>/legs2_C.blend (shorts + thigh_L + shin_L), rows 68-96: BACK edge and FRONT edge per row; no step above 1.5 px between neighbour rows except ONE ledge under the glute (<= 3 px). Run: blender -b -P pilot/test_r2_side.py -- <dir> <body>
import bpy, sys, os, math
D, BODY = sys.argv[sys.argv.index('--') + 1:][:2]
bpy.ops.wm.open_mainfile(filepath=os.path.join(D, 'legs2_C.blend')); O = bpy.data.objects; bpy.context.view_layer.update()
back = {}; front = {}
for nm in ('shorts', 'thigh_L'):
    mw = O[nm].matrix_world
    for p in O[nm].data.polygons:
        n = (mw.to_3x3() @ p.normal).normalized()
        if abs(n.z) > 0.5: continue
        c = mw @ p.center; row = int(math.floor(-c.z - 1e-6)) - 16; ys = [(mw @ O[nm].data.vertices[i].co).y for i in p.vertices]
        back[row] = max(back.get(row, -99), max(ys)); front[row] = max(front.get(row, -99), -min(ys))
steps = []
for nm, e in (('back', back), ('front', front)):
    for r in range(69, 97):
        if r in e and r - 1 in e: steps.append((round(abs(e[r] - e[r - 1]), 1), nm, r))
print('EDGES', {r: (round(front[r],1), round(back[r],1)) for r in range(88, 99) if r in back}); steps.sort(reverse=True); big = [s for s in steps if s[0] > 1.5]
ok = len(big) <= 1 and (not big or big[0][0] <= 3.0)
print('R2SIDE %s: steepest steps rows 68-96 (px, edge, row): %s; steps above 1.5: %s' % (BODY, steps[:4], big), 'PASS' if ok else 'FAIL')
