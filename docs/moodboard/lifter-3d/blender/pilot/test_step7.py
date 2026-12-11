# pilot/test_step7.py: PASS test of step 7 (head) on <dir>/M04_head_lightdetail.blend: front view of the head = its 2D art: per picture row 0..21 (above the jaw) the columns covered by voxels == the drawn core run (canvas columns), 0 off.
# Also prints the neck width and the chin steps. The neck-in-socket test is part of step 8 (assembled).  Run: blender -b -P pilot/test_step7.py -- <dir> <body>
import bpy, sys, os, json, math
D, BODY = sys.argv[sys.argv.index('--') + 1:][:2]
art = json.load(open(os.path.join(D, 'art.json'))); F = art['front']; W, H = F['w'], F['h']
bpy.ops.wm.open_mainfile(filepath=os.path.join(D, 'M04_head_lightdetail.blend')); me = bpy.data.objects['M04_head'].data
cols = {}
for p in me.polygons:
    c = p.center; n = p.normal; q = [c[i] - n[i] * 0.5 for i in range(3)]; X, Z = int(math.floor(q[0] + 1e-6)), int(math.floor(q[2] + 1e-6))
    cols.setdefault(H - 1 - Z, set()).add(int(X + W // 2))
core = lambda y: {x for x in range(W) if F['a'][y * W + x] >= 0 and not F['o'][y * W + x]}
off = 0; rows = 0; worst = ''
for y in range(0, 22):
    if not core(y) and y not in cols: continue
    rows += 1; d = cols.get(y, set()) ^ core(y); off += len(d)
    if d and not worst: worst = 'row %d: %s' % (y, sorted(d)[:6])
V = [v.co for v in me.vertices]; box = (round(max(v.y for v in V) - min(v.y for v in V)), round(max(v.z for v in V) - min(v.z for v in V)))      # depth, height of the head box (skull + jaw, neck below row 25 not cut: rows 0-24)
nw = len(cols.get(27, set())); ch = [len(cols.get(y, set())) for y in (22, 23, 24)]
print('STEP7 %s: canvas %dx%d, front columns off %d over %d rows %s; neck width (row 27) %d, chin steps %s, head box depth x height %s' % (BODY, W, H, off, rows, worst, nw, ch, box), 'PASS' if off == 0 else 'FAIL')
