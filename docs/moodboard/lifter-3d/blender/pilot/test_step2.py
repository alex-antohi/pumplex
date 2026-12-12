# pilot/test_step2.py: PASS test of step 2 (torso). On <dir>/torso.blend (make_torso.py --shade=drawn, the whole torso): (a) front silhouette = the 2D art: per picture row, the set of columns covered by voxels == the drawn core runs; (b) depth per row: front / back extent vs the rule table, |diff| <= 0.5
# on every row without the neck socket; (c) closed: every mesh edge is shared by an even number of faces.  Run: blender -b -P pilot/test_step2.py -- <dir> <body> <shape>
import bpy, sys, os, json, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import shape_rule as SR
D, BODY, SH = sys.argv[sys.argv.index('--') + 1:][:3]
art = json.load(open(os.path.join(D, 'torso_art.json'))); F = art['front']; W, H = F['w'], F['h']; TY0 = art['boxes']['torso']['y0']; CELL0 = TY0 - 16
bpy.ops.wm.open_mainfile(filepath=os.path.join(D, 'torso.blend')); me = bpy.data.objects['M04_torso'].data
TX0 = art['boxes']['torso']['x0']; cols = {}; zr = {}
for p in me.polygons:      # voxel of each face = floor(centre - 0.5 normal); X = x + TX0 - 84, Y = -z, Z = -(y + TY0)
    c = np.array(p.center); n = np.array(p.normal); q = c - n * 0.5; X, Y, Z = (int(math.floor(t + 1e-6)) for t in q)
    x = X - TX0 + 84; y = -Z - TY0 - 1; z = -Y - 1
    cols.setdefault(y, set()).add(x); zr.setdefault(y, [99, -99]); zr[y][0] = min(zr[y][0], z); zr[y][1] = max(zr[y][1], z)
core = lambda y: {x for x in range(W) if F['a'][y * W + x] >= 0 and not F['o'][y * W + x] and (BODY == 'M04' or (F['a'][y * W + W - 1 - x] >= 0 and not F['o'][y * W + W - 1 - x]))}      # round 2: the art core made symmetric (a pixel without its mirror pixel is left out), as make_torso does
bad_sil = 0; rows_sil = 0
for y in range(H):
    if y not in cols and not core(y): continue
    rows_sil += 1; bad_sil += len(cols.get(y, set()) ^ core(y))
if BODY == 'M04': tab = None
else:
    sh = SR.shape(BODY, SR.VARIANTS[SH]); tab = sh['torso']; nr = (-sh['skel']['joints']['neck'][2] - CELL0, -sh['skel']['joints']['neck'][2] - CELL0 + 2)
dmax = 0.0; worst = ''
if tab:
    for y in range(H):
        c = y + CELL0
        if c < 34 or c not in tab or y not in zr or nr[0] <= y <= nr[1]: continue
        df = abs((zr[y][1] + 1) - tab[c][0]); db = abs((-zr[y][0]) - tab[c][1])
        if max(df, db) > dmax: dmax = max(df, db); worst = 'row %d (cell %d) F %.2f vs %.2f, B %.2f vs %.2f' % (y, c, zr[y][1] + 1, tab[c][0], -zr[y][0], tab[c][1])
ec = {}
for p in me.polygons:
    vs = [tuple(round(t, 3) for t in me.vertices[i].co) for i in p.vertices]
    for a, b in zip(vs, vs[1:] + vs[:1]): k = (a, b) if a < b else (b, a); ec[k] = ec.get(k, 0) + 1
odd = sum(1 for v in ec.values() if v % 2)
ok = bad_sil == 0 and dmax <= 0.5 and odd == 0
print('STEP2 %s %s: silhouette columns off %d (rows %d), depth max diff %.2f (%s), odd edges %d' % (BODY, SH, bad_sil, rows_sil, dmax, worst, odd), 'PASS' if ok else 'FAIL')
