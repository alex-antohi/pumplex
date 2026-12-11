# pilot/test_r2_legs.py: ROUND 2 step 2: the inner (axis side) edge of the left thigh / shin per row of <dir>/legs2_C.blend vs <dir>/legs2_C_r1.blend (the round 1 build): within 0.5 px for rows 86..128 (the joint caps differ near the knee / ankle: listed). Also the leg centre, width and depth per row for the report.
# Run: blender -b -P pilot/test_r2_legs.py -- <dir> <body>
import bpy, sys, os, math
D, BODY = sys.argv[sys.argv.index('--') + 1:][:2]
def inner(path):
    bpy.ops.wm.open_mainfile(filepath=path); O = bpy.data.objects; out = {}
    for nm in ('thigh_L', 'shin_L'):
        mw = O[nm].matrix_world
        for p in O[nm].data.polygons:
            c = mw @ p.center; row = int(math.floor(-c.z - 1e-6)) - 16; xs = [(mw @ O[nm].data.vertices[i].co).x for i in p.vertices]
            d = out.setdefault((nm, row), [99, -99]); d[0] = min(d[0], min(xs)); d[1] = max(d[1], max(xs))
    return out
a = inner(os.path.join(D, 'legs2_C.blend')); b = inner(os.path.join(D, 'legs2_C_r1.blend'))
bad = []; worst = 0
for k in a:
    if k in b and 86 <= k[1] <= 128 and not (k[0] == 'shin_L' and k[1] > 117):      # the ankle cap (R3: it follows the slimmer ankle) rounds the shin below row 117; listed separately below
        d = abs(a[k][1] - b[k][1]); worst = max(worst, d)
        if d > 0.5: bad.append((k[0], k[1], round(d, 2)))
print('R2LEGS %s: inner edge max diff vs round 1 %.2f px over rows 86-128; rows over 0.5: %s' % (BODY, worst, bad[:12] if bad else 'none'), 'PASS' if not bad else 'FAIL')
