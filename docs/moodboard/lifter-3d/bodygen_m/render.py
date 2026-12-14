"""Copy of ../bodygen_c/render.py (same camera as ../bodygen/render_bodies.py), unchanged below; reads out/ here.
blender -b -P render.py -- <code>[,<code>...]     opens out/<code>/body.blend, writes out/<code>/front.png, side.png
blender -b -P render.py -- --selftest             1.7 m capsule stand-in, writes out/_selftest/
Constants: params.json, key "render". The "figure rows" printed are image rows counted from the top."""
import json, os, sys, time, traceback
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
# camera direction from the body; the body faces -Y
VIEWS = {'front': Vector((0, -1, 0)), 'side': Vector((1, 0, 0))}


def grey_material(P):
    m = bpy.data.materials.new('mannequin')
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (P['grey'],) * 3 + (1,)
    b.inputs['Roughness'].default_value = P['roughness']
    return m


def ambient_world(P):
    """Soft white light on the body. The background is laid under the figure later, so it stays clean."""
    w = bpy.data.worlds.new('ambient')
    w.use_nodes = True
    bg = w.node_tree.nodes['Background']
    bg.inputs['Color'].default_value = (1, 1, 1, 1)
    bg.inputs['Strength'].default_value = P['ambient']
    return w


def setup(P):
    """Keep only the object `body`; replace camera, light, world, material and render settings."""
    body = bpy.data.objects.get('body')
    if body is None or body.type != 'MESH':
        raise RuntimeError('no mesh object "body" in the file')
    for o in list(bpy.data.objects):
        if o != body:
            bpy.data.objects.remove(o, do_unlink=True)
    body.hide_render = False
    body.data.materials.clear()
    body.data.materials.append(grey_material(P))

    sc = bpy.context.scene
    sc.world = ambient_world(P)
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = P['samples']
    sc.cycles.seed = 0
    sc.render.resolution_x, sc.render.resolution_y = P['resolution']
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.use_compositing = False
    sc.render.use_sequencer = False
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    sc.render.image_settings.color_depth = '8'
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.look = 'None'
    sc.view_settings.exposure = 0
    sc.view_settings.gamma = 1

    cam = bpy.data.cameras.new('cam')
    cam.type = 'ORTHO'
    cam.sensor_fit = 'VERTICAL'          # ortho_scale = height of the view in metres
    cam.ortho_scale = P['ortho_scale']
    sun = bpy.data.lights.new('sun', 'SUN')
    sun.energy = P['sun_strength']
    sun.angle = np.radians(P['sun_angle_deg'])
    co, lo = bpy.data.objects.new('cam', cam), bpy.data.objects.new('sun', sun)
    sc.collection.objects.link(co)
    sc.collection.objects.link(lo)
    sc.camera = co
    return co, lo


def aim(P, cam, sun, to_cam):
    """Floor z = 0 sits floor_margin metres above the bottom edge. The sun turns with the camera."""
    up = Vector((0, 0, 1))
    right = up.cross(to_cam)
    rot = Matrix((right, up, to_cam)).transposed()
    cam.location = to_cam * P['camera_distance'] + up * (P['ortho_scale'] / 2 - P['floor_margin'])
    cam.rotation_euler = rot.to_euler()
    to_sun = (rot @ Vector(P['sun_from'])).normalized()     # sun_from = (right, up, to camera)
    sun.rotation_euler = to_sun.to_track_quat('Z', 'Y').to_euler()


def flatten(P, path):
    """Lay the transparent render over the background colour, save it as RGB, and return the figure box:
    first and last row (from the top), first and last column, and whether the frame cuts it."""
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(px)
    bpy.data.images.remove(img)
    px = px.reshape(h, w, 4)                                 # bottom row first
    a = px[:, :, 3:]
    flat = np.ones_like(px)
    flat[:, :, :3] = px[:, :, :3] * a + P['background'] * (1 - a)
    out = bpy.data.images.new('flat', w, h, alpha=False)
    out.pixels.foreach_set(flat.ravel())
    out.filepath_raw, out.file_format = path, 'PNG'
    out.save()
    bpy.data.images.remove(out)
    fig = a[::-1, :, 0] > 0.5
    rows, cols = np.where(fig.any(axis=1))[0], np.where(fig.any(axis=0))[0]
    if not len(rows):
        raise RuntimeError('empty picture: ' + path)
    cut = rows[0] == 0 or rows[-1] == h - 1 or cols[0] == 0 or cols[-1] == w - 1
    return int(rows[0]), int(rows[-1]), int(cols[0]), int(cols[-1]), bool(cut)


def render(P, code):
    cam, sun = setup(P)
    for name, to_cam in VIEWS.items():
        t = time.time()
        aim(P, cam, sun, to_cam)
        path = os.path.join(HERE, 'out', code, name + '.png')
        bpy.context.scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        top, bottom, left, right, cut = flatten(P, path)
        print(f'RENDER {code} {name}: figure rows {top}..{bottom}, columns {left}..{right}'
              f'{"  CUT BY THE FRAME" if cut else ""}, {time.time() - t:.1f} s', flush=True)
        mark = os.path.join(HERE, 'out', code, 'frame.txt')   # the check page reads it: FAIL when the frame touches the figure
        with open(mark, 'a' if name != 'front' else 'w', encoding='utf-8') as fh:
            fh.write(f'{name}: rows {top}..{bottom}, columns {left}..{right}, {"FAIL (touches the frame)" if cut else "ok"}\n')


def stand_in(height=1.7, radius=0.2):
    """A capsule standing on z = 0, in a factory-empty scene."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=64, v_segments=32, radius=radius)
    for v in bm.verts:
        v.co.z += radius + (height - 2 * radius if v.co.z > -1e-6 else 0)
    for f in bm.faces:
        f.smooth = True
    me = bpy.data.meshes.new('body')
    bm.to_mesh(me)
    bm.free()
    bpy.context.scene.collection.objects.link(bpy.data.objects.new('body', me))


def main():
    t0 = time.time()
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    with open(os.path.join(HERE, '..', 'bodygen', 'params.json'), encoding='utf-8') as f:
        P = json.load(f)['render']
    if os.environ.get('PREVIEW'):     # sweep only: a quarter of the pixels, 4 samples
        P.update(resolution=[500, 600], samples=4)
    if args == ['--selftest']:
        stand_in()
        render(P, '_selftest')
    else:
        codes = [c.strip() for a in args for c in a.split(',') if c.strip()]
        if not codes:
            raise SystemExit('usage: -- <code>[,<code>...] | --selftest')
        blends = {c: os.path.join(HERE, 'out', c, 'body.blend') for c in codes}
        missing = [p for p in blends.values() if not os.path.isfile(p)]
        if missing:
            raise RuntimeError('missing: ' + ', '.join(missing))
        for code, blend in blends.items():
            bpy.ops.wm.open_mainfile(filepath=blend)
            render(P, code)
    n = 1 if args == ['--selftest'] else len(codes)
    print(f'RUN TIME {time.time() - t0:.1f} s for {n} bodies', flush=True)


try:
    main()
except Exception:
    traceback.print_exc()
    sys.exit(1)          # Blender exits 0 on a script error otherwise
