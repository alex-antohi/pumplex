"""Blender side of id_pass.py: blender -b -P blender_id.py -- <job.json>
Per body and style: base mesh from parts.npz, one material per group set on the BASE faces, then one Catmull-Clark level
(the same mesh ../bodygen_m/blend.py saves), and a flat ID render per view angle: no light, no antialiasing.
With job['light'] (PX3, pixelize.py) each view also gets a light, an up-normal and a part pass (arm flag + depth, PX4)."""
import json, math, os, sys, traceback
import bmesh
import bpy
import numpy as np
from mathutils import Vector


def emission(name, rgb):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    nodes.clear()
    e, out = nodes.new('ShaderNodeEmission'), nodes.new('ShaderNodeOutputMaterial')
    e.inputs['Color'].default_value = (*rgb, 1)
    m.node_tree.links.new(e.outputs['Emission'], out.inputs['Surface'])
    return m


def mitten(me):
    """PX5: each hand (face attribute 'hand': 1 left, 2 right) becomes the convex hull of its own vertices: one solid shape,
    no finger gaps, on any body of the shared mesh. Done in 3D, so every pass (group, light, normal, depth) sees the mitten."""
    bm = bmesh.new()
    bm.from_mesh(me)
    hand, arm = bm.faces.layers.float['hand'], bm.faces.layers.float['arm']
    for side in (1, 2):
        faces = [f for f in bm.faces if round(f[hand]) == side]
        if not faces:
            continue
        used = [f.material_index for f in faces]
        hull = bmesh.new()
        for v in {v for f in faces for v in f.verts}:
            hull.verts.new(v.co)
        cut = bmesh.ops.convex_hull(hull, input=hull.verts[:])
        inside = [v for v in set(cut['geom_interior']) | set(cut['geom_unused']) if isinstance(v, bmesh.types.BMVert) and v.is_valid and not v.link_faces]
        bmesh.ops.delete(hull, geom=inside, context='VERTS')
        bmesh.ops.recalc_face_normals(hull, faces=hull.faces[:])
        bmesh.ops.delete(bm, geom=faces, context='FACES')
        new = {v: bm.verts.new(v.co) for v in hull.verts}
        for f in hull.faces:
            g = bm.faces.new([new[v] for v in f.verts])
            g.material_index, g[hand], g[arm] = max(set(used), key=used.count), side, 1
        hull.free()
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()


def body_object(parts, labels, groups, colours, arm=None, hand=None, blocky=None):
    d = np.load(parts)
    me = bpy.data.meshes.new('body')
    me.from_pydata((d['v'].astype(float) / 1000).tolist(), [], d['q'].tolist())
    for name in groups:
        me.materials.append(emission(name, colours[name]))
    slot = {g: i for i, g in enumerate(groups.values())}
    me.polygons.foreach_set('material_index', np.array([slot[g] for g in labels], np.int32))
    me.polygons.foreach_set('use_smooth', np.ones(len(me.polygons), bool))     # smooth normals for the light and up passes
    if arm is not None:
        me.attributes.new('arm', 'FLOAT', 'FACE').data.foreach_set('value', arm.astype(np.float32))
    if hand is not None:
        me.attributes.new('hand', 'FLOAT', 'FACE').data.foreach_set('value', hand.astype(np.float32))
    me.update()
    ob = bpy.data.objects.new('body', me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    mod = ob.modifiers.new('s', 'SUBSURF')
    mod.levels = mod.render_levels = 1
    bpy.ops.object.modifier_apply(modifier=mod.name)
    if blocky:                       # m04/blocky.py: the old M04's head, forearms, hands and shoes on this body
        sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'm04'))
        import blocky as B
        B.apply(ob, blocky, groups)
    elif hand is not None:
        mitten(ob.data)
    return ob


def setup(job):
    sc = bpy.context.scene
    W, H, floor = job['canvas']['width_px'], job['canvas']['height_px'], job['canvas']['floor_px']
    mm, n = job['scale_mm_per_px'], job['supersample']
    cam = bpy.data.cameras.new('cam')
    cam.type = 'ORTHO'
    cam.sensor_fit = 'VERTICAL'
    cam.ortho_scale = H * mm / 1000
    co = bpy.data.objects.new('cam', cam)
    co.location = (0, -5, (H / 2 - floor) * mm / 1000)
    co.rotation_euler = (math.pi / 2, 0, 0)
    sc.collection.objects.link(co)
    sc.camera = co
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 1
    sc.cycles.use_denoising = False
    sc.cycles.use_adaptive_sampling = False
    sc.cycles.filter_width = 0.01
    sc.render.resolution_x, sc.render.resolution_y = W * n, H * n
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.dither_intensity = 0
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    sc.render.image_settings.color_depth = '8'
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.look = 'None'


def pass_material(kind, depth_range_mm=None):
    """light = white diffuse (reads as the light value), up = world normal Z, clamped to 0..1, part = arm flag (R), depth (G), hand side / 2 (B)"""
    m = bpy.data.materials.new('pass_' + kind)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    if kind == 'light':
        d = nt.nodes.new('ShaderNodeBsdfDiffuse')
        d.inputs['Color'].default_value = (1, 1, 1, 1)
        nt.links.new(d.outputs['BSDF'], out.inputs['Surface'])
    elif kind == 'part':
        a, g, s, r, c, e = (nt.nodes.new('ShaderNode' + n) for n in ('Attribute', 'NewGeometry', 'SeparateXYZ', 'MapRange', 'CombineXYZ', 'Emission'))
        a.attribute_name = 'arm'
        h, half = nt.nodes.new('ShaderNodeAttribute'), nt.nodes.new('ShaderNodeMath')
        h.attribute_name = 'hand'
        half.operation = 'MULTIPLY'
        half.inputs[1].default_value = 0.5
        nt.links.new(h.outputs['Fac'], half.inputs[0])
        nt.links.new(half.outputs['Value'], c.inputs['Z'])
        nt.links.new(g.outputs['Position'], s.inputs['Vector'])
        nt.links.new(s.outputs['Y'], r.inputs['Value'])
        r.inputs['From Min'].default_value, r.inputs['From Max'].default_value = (v / 1000 for v in depth_range_mm)
        nt.links.new(a.outputs['Fac'], c.inputs['X'])
        nt.links.new(r.outputs['Result'], c.inputs['Y'])
        nt.links.new(c.outputs['Vector'], e.inputs['Color'])
        nt.links.new(e.outputs['Emission'], out.inputs['Surface'])
    else:
        g, s, c, e = (nt.nodes.new('ShaderNode' + n) for n in ('NewGeometry', 'SeparateXYZ', 'Clamp', 'Emission'))
        nt.links.new(g.outputs['Normal'], s.inputs['Vector'])
        nt.links.new(s.outputs['Z'], c.inputs['Value'])
        nt.links.new(c.outputs['Result'], e.inputs['Color'])
        nt.links.new(e.outputs['Emission'], out.inputs['Surface'])
    return m


def add_light(light, depth_range_mm):
    """sun + white ambient, fixed in the world (as blender/light_render.py): value = ambient + (1 - ambient) * cos"""
    sc = bpy.context.scene
    to_sun = Vector(light['dir_to_sun']).normalized()
    sd = bpy.data.lights.new('sun', 'SUN')
    sd.energy = (1 - light['ambient']) * math.pi
    sd.angle = math.radians(2)
    sd.use_shadow = light['shadows']
    so = bpy.data.objects.new('sun', sd)
    so.rotation_euler = Vector((0, 0, -1)).rotation_difference(-to_sun).to_euler()
    sc.collection.objects.link(so)
    w = bpy.data.worlds.new('ambient')
    w.use_nodes = True
    bg = w.node_tree.nodes['Background']
    bg.inputs['Color'].default_value = (1, 1, 1, 1)
    bg.inputs['Strength'].default_value = light['ambient']
    sc.world = w
    sc.cycles.max_bounces = 0
    return {k: pass_material(k, depth_range_mm) for k in ('light', 'up', 'part')}


def render(path, override=None, samples=1, transform='Standard'):
    sc = bpy.context.scene
    bpy.context.view_layer.material_override = override
    sc.cycles.samples = samples
    sc.view_settings.view_transform = transform
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    with open(sys.argv[sys.argv.index('--') + 1], encoding='utf-8') as fh:
        job = json.load(fh)
    labels = np.load(job['labels'])
    groups, counts, light = job['groups'], {}, job.get('light')
    for item in job['items']:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        setup(job)
        ob = body_object(item['parts'], labels[item['style']], groups, job['colours'], labels['arm'] if light else None, labels['hand'] if light else None, item.get('blocky'))
        mat = np.empty(len(ob.data.polygons), np.int32)
        ob.data.polygons.foreach_get('material_index', mat)
        counts[item['key']] = {name: int((mat == i).sum()) for i, name in enumerate(groups)}
        mats = add_light(light, job['depth_range_mm']) if light else None
        for view in item['views']:
            ob.rotation_euler = (0, 0, math.radians(view['angle']))     # turntable: the body turns, the camera stays
            render(view['png'])
            if light:
                render(view['light_png'], mats['light'], light['samples'], 'Raw')
                render(view['up_png'], mats['up'], 1, 'Raw')
                render(view['part_png'], mats['part'], 1, 'Raw')
    with open(job['counts'], 'w', encoding='utf-8') as fh:
        json.dump(counts, fh, indent=1)


try:
    main()
except Exception:
    traceback.print_exc()
    sys.exit(1)          # Blender exits 0 on a script error otherwise
