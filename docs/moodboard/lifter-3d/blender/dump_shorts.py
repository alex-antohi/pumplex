# dump_shorts.py: the voxel cells of the shorts (= the pelvis) in the torso's world frame (no length lift), shorts_cells.json. make_torso.py --split uses it to keep the hidden belly neck inside the shorts.
# Run: blender -b -P dump_shorts.py        cells = [ix, iy, iz] = floor of world X, Y, Z (a cell is the unit cube [ix, ix+1) x ...)
import bpy, os, json, math
here = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.open_mainfile(filepath=os.path.join(here, 'snap_lightdetail', 'legs_L16_lightdetail.blend'))
ob = bpy.data.objects['shorts']; mw = ob.matrix_world; bpy.context.view_layer.update()
loc = ob.location.copy(); par = ob.parent.matrix_world if ob.parent else None
cells = set(); vol = 0.0; fc = []
for p in ob.data.polygons:
    vs = [mw @ ob.data.vertices[i].co for i in p.vertices]; c = sum(vs, vs[0] * 0) / 4.0
    n = (vs[1] - vs[0]).cross(vs[2] - vs[0]); n.normalize(); vol += c.dot(n) * p.area; fc.append((c, n))
sg = 1.0 if vol > 0 else -1.0
for c, n in fc:
    q = c - n * (0.5 * sg); cells.add((int(math.floor(q.x)), int(math.floor(q.y)), int(math.floor(q.z))))
col = {}
for (x, y, z) in cells:
    a = col.setdefault((x, z), [y, y]); a[0] = min(a[0], y); a[1] = max(a[1], y)
for (x, z), (y0, y1) in col.items():       # fill the shell column by column (depth)
    for y in range(y0, y1 + 1): cells.add((x, y, z))
json.dump(sorted(cells), open(os.path.join(here, 'shorts_cells.json'), 'w'))
zs = sorted({c[2] for c in cells}); print('shorts cells', len(cells), 'Z cells', zs[0], zs[-1], 'loc', tuple(loc))
