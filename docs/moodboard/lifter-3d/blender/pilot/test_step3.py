# pilot/test_step3.py: PASS test of step 3 (shorts) on <dir>/legs2_C.blend: no thigh voxel outside the shorts at rest above row 84 (rows 80..83, per row: thigh cells (x, z) not in the shorts cells of that row).
# Also prints the shorts front / back reach at rows 68 / 76 / 83.  Run: blender -b -P pilot/test_step3.py -- <dir> <body> <shape>
import bpy, sys, os, math
import numpy as np
D, BODY, SH = sys.argv[sys.argv.index('--') + 1:][:3]
bpy.ops.wm.open_mainfile(filepath=os.path.join(D, 'legs2_C.blend')); bpy.context.view_layer.update(); AX, OY = 52, 16
def cells(ob):
    mw = ob.matrix_world; S = set(); me = ob.data
    for p in me.polygons:
        c = mw @ p.center; n = (mw.to_3x3() @ p.normal).normalized(); q = c - n * 0.5
        X, Y, Z = (int(math.floor(t + 1e-6)) for t in (q.x, q.y, q.z)); S.add((X + AX, -Y - 1, -Z - OY - 1))      # (x, z, y) -> keep as (x, y, z) lattice
    return {(x, z2, y) for (x, y, z2) in {(a, c_, b) for (a, b, c_) in S}} if False else {(a, c, b) for (a, b, c) in S}
sh = cells(bpy.data.objects['shorts']); th = set()
col = {}
for (x, y, z) in sh: a = col.setdefault((x, y), [z, z]); a[0] = min(a[0], z); a[1] = max(a[1], z)
for (x, y), (z0, z1) in col.items():      # fill the shell column by column (depth)
    for z in range(z0, z1 + 1): sh.add((x, y, z))
for s in 'LR': th |= cells(bpy.data.objects['thigh_' + s])
# cells are (x, y_lattice_row, z) after the swap above: a = x, c = row, b = depth
out = 0; rows = {}
for (x, y, z) in th:
    if y < 84 and (x, y, z) not in sh: out += 1; rows[y] = rows.get(y, 0) + 1
zr = {}
for (x, y, z) in sh: zr.setdefault(y, [99, -99]); zr[y][0] = min(zr[y][0], z); zr[y][1] = max(zr[y][1], z)
print('STEP3 %s %s: thigh voxels outside the shorts above row 84: %d %s; shorts reach front/back row 68 %s, 76 %s, 83 %s' % (BODY, SH, out, rows, (zr[68][1] + 1, -zr[68][0]), (zr[76][1] + 1, -zr[76][0]), (zr[83][1] + 1, -zr[83][0])), 'PASS' if out == 0 else 'FAIL')
