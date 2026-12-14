"""parts.npz -> one smooth closed mesh. blender -b -P blend.py -- <code>[,<code>...]
body quads (subdivided once) + head egg + mitten hulls -> voxel remesh, smooth, mirror. Same settings as bodygen "blend".
writes out/<code>/body.blend (object 'body') and mesh.npz (mm)."""
import json, os, sys, traceback
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, '..', 'bodygen', 'params.json'), encoding='utf-8') as f:
    P = json.load(f)['blend']


def add(name, v, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata((v / 1000).tolist(), [], faces if isinstance(faces, list) else faces.tolist())
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def apply(ob, kind, **settings):
    mod = ob.modifiers.new(kind, kind)
    for k, v in settings.items():
        setattr(mod, k, v)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier=mod.name)


def make(code):
    folder = os.path.join(HERE, 'out', code)
    d = np.load(os.path.join(folder, 'parts.npz'))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    body = add('body', d['v'].astype(float), d['q'].tolist() + d['tri'].tolist())
    apply(body, 'SUBSURF', levels=1, render_levels=1)
    others = [add('x%d' % i, d['ev%d' % i].astype(float), d['et%d' % i]) for i in range(sum(k.startswith('ev') for k in d.files))]
    bpy.ops.object.select_all(action='DESELECT')
    for o in others + [body]:
        o.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    body.data.remesh_voxel_size = P['voxel_mm'] / 1000
    body.data.remesh_voxel_adaptivity = 0
    bpy.ops.object.voxel_remesh()
    apply(body, 'SMOOTH', factor=P['smooth_factor'], iterations=P['smooth_repeats'])
    # the joins of arm and body: extra smoothing around the shoulder joints and down the armpit
    co = np.empty(len(body.data.vertices) * 3, np.float32)
    body.data.vertices.foreach_get('co', co)
    co = co.reshape(-1, 3) * 1000
    weight = np.zeros(len(co))
    for j in d['joint']:
        for drop, radius in ((10, 120), (100, 90)):
            dist = np.linalg.norm((co - (j - (np.sign(j[0]) * 20, 0, drop))) * (1, 0.6, 1), axis=1)
            weight = np.maximum(weight, np.clip(1.6 * (1 - dist / radius), 0, 1))
    for spot in d['soft']:
        weight = np.maximum(weight, np.clip(1.6 * (1 - np.linalg.norm(co - spot[:3], axis=1) / spot[3]), 0, 1))
    group = body.vertex_groups.new(name='join')
    for level in np.arange(0.1, 1.01, 0.1):
        ids = np.where(np.abs(weight - level) <= 0.05)[0]
        if len(ids):
            group.add(ids.tolist(), float(level), 'REPLACE')
    apply(body, 'SMOOTH', factor=0.5, iterations=25, vertex_group='join')
    apply(body, 'MIRROR', use_axis=(True, False, False), use_bisect_axis=(True, False, False),
          use_mirror_merge=True, merge_threshold=P['merge_mm'] / 1000, bisect_threshold=P['bisect_mm'] / 1000)
    body.data.polygons.foreach_set('use_smooth', np.ones(len(body.data.polygons), bool))
    body.data.update()
    me = body.data
    v = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get('co', v)
    me.calc_loop_triangles()
    t = np.empty(len(me.loop_triangles) * 3, np.int32)
    me.loop_triangles.foreach_get('vertices', t)
    np.savez_compressed(os.path.join(folder, 'mesh.npz'), v=(v.reshape(-1, 3) * 1000).astype(np.float32), t=t.reshape(-1, 3))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(folder, 'body.blend'), compress=True)
    print('BLEND %s: %d vertices' % (code, len(me.vertices)), flush=True)


try:
    for a in sys.argv[sys.argv.index('--') + 1:]:
        for c in a.split(','):
            make(c)
except Exception:
    traceback.print_exc()
    sys.exit(1)
