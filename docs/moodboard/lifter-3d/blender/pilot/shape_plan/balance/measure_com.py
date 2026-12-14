# scratch (balance): volume and centroid of every mesh part of a lifter blend (closed voxel meshes, divergence theorem), the body's standing centre of mass, the shoe's sole extent. Read only.
# Run: blender -b -P measure_com.py -- <abs blend> <body>
import bpy, sys, json, os
import numpy as np
a = sys.argv[sys.argv.index('--') + 1:]; BLEND, BODY = a[0], a[1]
bpy.ops.wm.open_mainfile(filepath=BLEND); bpy.context.view_layer.update()
out = {'body': BODY, 'parts': {}}; TV = 0.0; TC = np.zeros(3)
for ob in bpy.data.objects:
    if ob.type != 'MESH' or not len(ob.data.polygons): continue
    me = ob.data; M = np.array(ob.matrix_world); v = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get('co', v); v = v.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]
    V = 0.0; C = np.zeros(3)
    for p in me.polygons:
        ids = list(p.vertices)
        for i in range(1, len(ids) - 1):
            p0, p1, p2 = v[ids[0]], v[ids[i]], v[ids[i + 1]]; d = np.dot(p0, np.cross(p1, p2)) / 6.0; V += d; C += d * (p0 + p1 + p2) / 4.0
    if abs(V) < 1e-6: continue
    C /= V; V = abs(V)
    out['parts'][ob.name] = {'vol': round(V, 1), 'c': [round(float(x), 2) for x in C], 'ymin': round(float(v[:, 1].min()), 1), 'ymax': round(float(v[:, 1].max()), 1), 'zmin': round(float(v[:, 2].min()), 1), 'zmax': round(float(v[:, 2].max()), 1)}
    TV += V; TC += V * C
out['total_vol'] = round(TV, 1); out['com'] = [round(float(x), 2) for x in TC / TV]
print('COMJSON ' + json.dumps(out))
