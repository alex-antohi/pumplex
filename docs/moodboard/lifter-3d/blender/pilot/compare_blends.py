# pilot/compare_blends.py: identity check of two lifter .blend files. Same objects, same parents, same world matrices, same vertex counts, positions, split normals, colours, materials, custom props.
# Run: blender -b -P pilot/compare_blends.py -- A.blend B.blend      (prints "CMP ..." lines, "CMP RESULT IDENTICAL" or "CMP RESULT DIFFERENT")
import bpy, sys, numpy as np
A_, B_ = sys.argv[sys.argv.index('--') + 1:][:2]
def grab(path):
    bpy.ops.wm.open_mainfile(filepath=path); bpy.context.view_layer.update(); R = {}
    for o in bpy.data.objects:
        d = {'type': o.type, 'parent': o.parent.name if o.parent else None, 'mw': np.array([list(r) for r in o.matrix_world]), 'mb': np.array([list(r) for r in o.matrix_basis]),
             'rot': o.rotation_mode, 'props': {k: (list(o[k]) if hasattr(o[k], '__len__') and not isinstance(o[k], str) else o[k]) for k in o.keys()}, 'lock': tuple(o.lock_rotation)}
        if o.type == 'MESH':
            me = o.data; n = len(me.vertices)
            co = np.empty(n * 3, dtype=np.float64); me.vertices.foreach_get('co', co); d['co'] = co.reshape(n, 3)
            d['polys'] = np.array([list(p.vertices) for p in me.polygons]); d['smooth'] = np.array([p.use_smooth for p in me.polygons])
            d['cn'] = np.array([list(c.vector) for c in me.corner_normals])
            d['attrs'] = sorted((a.name, a.domain, a.data_type) for a in me.attributes if not a.name.startswith('.'))
            ca = me.color_attributes.get('col'); d['col'] = np.array([list(c.color) for c in ca.data]) if ca else None
            d['mats'] = [m.name if m else None for m in me.materials]
            d['pattr'] = {a.name: np.array([x.value for x in a.data]) for a in me.attributes if a.domain == 'POINT' and a.data_type == 'FLOAT' and not a.name.startswith('.')}
        R[o.name] = d
    return R
A = grab(A_); B = grab(B_); ok = True
def bad(msg):
    global ok; ok = False; print('CMP DIFF', msg)
if sorted(A) != sorted(B): bad('object names: only A %s only B %s' % (sorted(set(A) - set(B)), sorted(set(B) - set(A))))
tot_v = 0; maxd = 0.0; maxn = 0.0; maxc = 0.0; maxm = 0.0
for k in sorted(set(A) & set(B)):
    a, b = A[k], B[k]
    for f in ('type', 'parent', 'rot', 'lock', 'props'):
        if a[f] != b[f]: bad('%s %s: %s vs %s' % (k, f, a[f], b[f]))
    m = float(np.abs(a['mw'] - b['mw']).max()); maxm = max(maxm, m)
    if m > 0: bad('%s matrix_world max diff %g' % (k, m))
    if float(np.abs(a['mb'] - b['mb']).max()) > 0: bad('%s matrix_basis differs' % k)
    if a['type'] != 'MESH': continue
    if len(a['co']) != len(b['co']): bad('%s vertex count %d vs %d' % (k, len(a['co']), len(b['co']))); continue
    tot_v += len(a['co']); d = float(np.abs(a['co'] - b['co']).max()); maxd = max(maxd, d)
    if d > 0: bad('%s vertex position max diff %g' % (k, d))
    if a['polys'].shape != b['polys'].shape or (a['polys'] != b['polys']).any(): bad('%s polygons differ' % k)
    if (a['smooth'] != b['smooth']).any(): bad('%s smooth flags differ' % k)
    if a['cn'].shape == b['cn'].shape:
        d = float(np.abs(a['cn'] - b['cn']).max()) if len(a['cn']) else 0.0; maxn = max(maxn, d)
        if d > 0: bad('%s corner normals max diff %g' % (k, d))
    else: bad('%s corner normal shape' % k)
    if a['attrs'] != b['attrs']: bad('%s attributes %s vs %s' % (k, a['attrs'], b['attrs']))
    if (a['col'] is None) != (b['col'] is None): bad('%s col attribute missing' % k)
    elif a['col'] is not None:
        d = float(np.abs(a['col'] - b['col']).max()) if len(a['col']) else 0.0; maxc = max(maxc, d)
        if d > 0: bad('%s colours max diff %g' % (k, d))
    if a['mats'] != b['mats']: bad('%s materials %s vs %s' % (k, a['mats'], b['mats']))
    for nm in a['pattr']:
        if nm not in b['pattr'] or (a['pattr'][nm] != b['pattr'][nm]).any(): bad('%s point attribute %s differs' % (k, nm))
print('CMP objects %d, mesh vertices %d, max vertex diff %g, max normal diff %g, max colour diff %g, max matrix diff %g' % (len(A), tot_v, maxd, maxn, maxc, maxm))
print('CMP counts', {k: len(A[k]['co']) for k in sorted(A) if A[k]['type'] == 'MESH'})
print('CMP RESULT', 'IDENTICAL' if ok else 'DIFFERENT')
