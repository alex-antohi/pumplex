"""Blender side of m04.py, called from ../blender_id.py: on the subdivided option M body, squash z by k (room for the big
head), remove the faces marked 3 in 'hand' (head, forearms, hands, feet) and join the old M04's parts (placed by m04.py)."""
import bmesh
import numpy as np


def welded(v, q):
    """the old parts are voxel faces: join them and round the voxel stairs a little, the box shape stays"""
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in v]
    for f in q:
        bm.faces.new([vs[i] for i in f])
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=2e-4)
    for _ in range(6):
        bmesh.ops.smooth_vert(bm, verts=bm.verts[:], factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    return bm


def apply(ob, spec, groups):
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    hand, arm = bm.faces.layers.float['hand'], bm.faces.layers.float['arm']
    for v in bm.verts:
        v.co.z *= spec['k']
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if round(f[hand]) == 3], context='FACES')
    for f in bm.faces:
        f[hand] = 0
    data = np.load(spec['npz'])
    for name, group, side, is_arm in spec['parts']:
        part = welded(data[name + '_v'], data[name + '_q'])
        new = {v: bm.verts.new(v.co) for v in part.verts}
        for f in part.faces:
            g = bm.faces.new([new[v] for v in f.verts])
            g.material_index, g[hand], g[arm], g.smooth = list(groups).index(group), side, is_arm, True
        part.free()
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
