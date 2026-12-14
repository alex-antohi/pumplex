"""parts.npz + body.json -> out/<code>/body.blend (mesh 'body' + armature 'rig') and mesh.npz (mm). blender -b -P blend.py -- <code>[,<code>...]
One level of Catmull-Clark, smooth shading, no remesh: face, fingers and toes stay as MakeHuman has them. Prints self-intersections."""
import json, os, sys, traceback
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))


def build_rig(joints):
    """copy of bodygen/blend_body.py build_rig: head on the joint, tail on the first child on the midline or the same side"""
    arm = bpy.data.armatures.new('rig')
    ob = bpy.data.objects.new('rig', arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode='EDIT')
    at = {j['name']: Vector((j['x'], j['y'], j['z'])) / 1000 for j in joints}
    parent = {j['name']: j['parent'] for j in joints}
    bones = {}
    for name in at:
        bone = arm.edit_bones.new(name)
        bone.head = at[name]
        kids = [c for c in at if parent[c] == name]
        kids.sort(key=lambda c: c.endswith(('_L', '_R')) and not name.endswith(c[-2:]))
        bone.tail = at[kids[0]] if kids else at[name] + (at[name] - at[parent[name]]).normalized() * 0.08
        bones[name] = bone
    for name, bone in bones.items():
        if parent[name]:
            bone.parent = bones[parent[name]]
    bpy.ops.object.mode_set(mode='OBJECT')


def make(code):
    folder = os.path.join(HERE, 'out', code)
    d = np.load(os.path.join(folder, 'parts.npz'))
    with open(os.path.join(folder, 'body.json'), encoding='utf-8') as fh:
        info = json.load(fh)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new('body')
    me.from_pydata((d['v'].astype(float) / 1000).tolist(), [], d['q'].tolist())
    me.update()
    ob = bpy.data.objects.new('body', me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    mod = ob.modifiers.new('s', 'SUBSURF')
    mod.levels = mod.render_levels = 1
    bpy.ops.object.modifier_apply(modifier=mod.name)
    me = ob.data
    me.polygons.foreach_set('use_smooth', np.ones(len(me.polygons), bool))
    me.update()
    v = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get('co', v)
    me.calc_loop_triangles()
    t = np.empty(len(me.loop_triangles) * 3, np.int32)
    me.loop_triangles.foreach_get('vertices', t)
    v, t = v.reshape(-1, 3) * 1000, t.reshape(-1, 3)
    np.savez_compressed(os.path.join(folder, 'mesh.npz'), v=v.astype(np.float32), t=t)
    # self-intersections: pairs of faces that cross without sharing a vertex, below the neck (mouth and eyes excluded)
    polys = [list(p.vertices) for p in me.polygons]
    co = [x.co.copy() for x in me.vertices]
    tree = BVHTree.FromPolygons(co, polys)
    neck = next(j['z'] for j in info['joints'] if j['name'] == 'neck') / 1000
    hits = [(a, b) for a, b in tree.overlap(tree) if a < b and not set(polys[a]) & set(polys[b]) and co[polys[a][0]].z < neck]
    build_rig(info['joints'])
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(folder, 'body.blend'), compress=True)
    info.update(crossing_faces=len(hits), faces=len(polys))
    with open(os.path.join(folder, 'body.json'), 'w', encoding='utf-8') as fh:
        json.dump(info, fh, indent=1)
    zs = sorted(round(co[polys[a][0]].z * 1000, -1) for a, b in hits)
    print('BLEND %s: %d vertices, %d crossing face pairs below the neck%s' % (code, len(v), len(hits), ' (z %d..%d mm)' % (zs[0], zs[-1]) if zs else ''), flush=True)


try:
    for a in sys.argv[sys.argv.index('--') + 1:]:
        for c in a.split(','):
            make(c)
except Exception:
    traceback.print_exc()
    sys.exit(1)
