# Blender side of run.py render (ticket 14): blender -b -P render_blender.py -- <code> [<code> ...]   (env FRAMES=10 renders only those track frames)
# One curl repetition of the solved track (tracks/<code>.json) as pictures with the camera, sun, outline and colours of style_rule/render/: front (0) and side (90).
# A turned cube does not sit on the pixel grid (small teeth in the outline), so every frame the posed body is sampled again in whole cubes (the idea of render/turn.py,
# here in 3D): a cube is there when most of its 27 sample points are inside the posed parts. The bar is moved in whole cubes only.
import bpy, json, os, sys
import numpy as np
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
RULE = os.path.dirname(HERE)
BLD = os.path.join(os.path.dirname(RULE), 'blender')
argv, sys.argv = sys.argv, sys.argv[:1] + ['--']          # blender_render.py renders the keys after '--' when it is imported: give it none
sys.path.insert(0, os.path.join(RULE, 'render')); sys.path.insert(0, BLD); sys.path.insert(0, os.path.join(BLD, 'engine'))
import blender_render as BR
sys.argv = argv
import fk, solve, checks, gear, light_render as LR
sys.path.insert(0, HERE)
from cubes import posed_parts, shifts, NAME, UNITS

PICKS = 14                      # pictures per repetition
ANGLES = (0, 90)
GEAR_LADDERS = [{'ladder': [(84, 90, 108), (122, 128, 146), gear.STEEL, (212, 216, 226), (240, 242, 248)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},          # engine/lift_render.py
                {'ladder': [(30, 30, 40), (44, 44, 58), gear.PLATE, (88, 88, 106), (120, 120, 140)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]


IDS = tuple(os.environ.get('IDS', '').split())          # off by default (the outline test of ticket 14 is paused). IDS=M04: outline.py's id pass for that body


def id_pass(angle, path):
    """the scene that render_lit left, rendered once more: red = part group (outline.py), green = depth (y + 128). 1 cube = 1 pixel."""
    sc = bpy.context.scene
    group = {n: {'L': 1, 'R': 2}[n[-1]] for side in BR.ARM.values() for n in side}
    for ob in bpy.data.objects:
        ob.pass_index = group.get(ob.name.split('.')[0], 3 if ob.name.split('.')[0].startswith(('chest', 'belly', 'pelvis', 'trunk', 'head', 'thigh', 'shin', 'shoe', 'boot')) else 4)
    bpy.data.objects['root'].rotation_euler = (0, 0, np.radians(angle))
    m = bpy.data.materials.new('ids'); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    info, geo = nt.nodes.new('ShaderNodeObjectInfo'), nt.nodes.new('ShaderNodeNewGeometry')
    split, join_, em, out = (nt.nodes.new(t) for t in ('ShaderNodeSeparateXYZ', 'ShaderNodeCombineXYZ', 'ShaderNodeEmission', 'ShaderNodeOutputMaterial'))
    scale = lambda op, value, x: (lambda n: (setattr(n, 'operation', op), setattr(n.inputs[1], 'default_value', value), nt.links.new(x, n.inputs[0]), n.outputs[0])[-1])(nt.nodes.new('ShaderNodeMath'))
    nt.links.new(geo.outputs['Position'], split.inputs['Vector'])
    nt.links.new(scale('DIVIDE', 255.0, info.outputs['Object Index']), join_.inputs['X'])
    nt.links.new(scale('DIVIDE', 255.0, scale('ADD', 128.0, split.outputs['Y'])), join_.inputs['Y'])
    nt.links.new(join_.outputs['Vector'], em.inputs['Color']); nt.links.new(em.outputs['Emission'], out.inputs['Surface'])
    bpy.context.view_layer.material_override = m
    sc.view_settings.view_transform = 'Raw'; sc.cycles.samples = 1; sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def still(code):
    """the standing body as the still pictures show it (the arms turned out by the rest angle), side view, without bar: the same cubes as the curl (work/<code>.npz)"""
    with open(os.path.join(RULE, 'skeletons', code + '.json')) as f:
        angle = json.load(f)['rest_abduction_deg']
    with np.load(os.path.join(HERE, 'work', code + '.npz')) as z:
        meta = json.loads(str(z['meta']))
        arrays = {'meta': np.array(json.dumps({'joints': meta['joints'], 'rest_abduction_deg': angle}))}
        for n in z.files:
            if n.startswith(('cubes:', 'codes:')) and 'shoulder_cap' not in n:
                arrays[n.replace(':hand_', ':fist_')] = z[n]
    npz = os.path.join(HERE, 'work', 'anim', 'still_%s.npz' % code)
    np.savez_compressed(npz, **arrays)
    head_top = BR.build_scene(npz)
    blend = os.path.join(HERE, 'work', 'anim', 'still_%s.blend' % code)
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    high = BR.SIZE + 8
    LR.render_lit(blend, [90], os.path.join(HERE, 'frames', code + '_still'), rotate=['root'], cam={'loc': (0, -300, BR.Z_CENTRE + 4), 'ortho': high}, res=(BR.SIZE, high), ramps=None,
                  ink=BR.rgb(0, 0), ladders=list(BR.LADDERS.values()), poses=[('still', None)], scale=BR.SCALE)
    id_pass(90, os.path.join(HERE, 'work', 'ids', code, 'still_090.png'))
    print('RENDERED', code, 'still, head top', head_top, flush=True)


def still_normals(rest, shift):
    """The moved parts keep the light of the still body: each corner of their meshes gets the normal that blender_render.build_scene gives that corner
    in the standing body (without this the patches of light on chest and face jump with every row shift)."""
    every = np.concatenate([c for c, _ in rest.values()])
    lo = every.min(0) - 12
    occ = np.zeros(tuple(every.max(0) - lo + 13), bool)
    occ[tuple((every - lo).T)] = True
    grad = BR.blurred_gradient(occ)
    for name in [n for unit in UNITS for n in unit if n in shift]:
        ob = bpy.data.objects[NAME.get(name, name)]
        moved = {tuple(c): s for c, s in zip((rest[name][0] + shift[name]).tolist(), shift[name].tolist())}
        me = ob.data
        normals = []
        for face in me.polygons:
            own = np.array(face.normal)
            cube = tuple(int(v) for v in np.floor(np.array(face.center) - .5 * own))
            for v in face.vertices:
                i = np.rint(np.array(me.vertices[v].co)).astype(int) - moved[cube] - lo
                n = -np.array([grad[a][i[0] - 1:i[0] + 1, i[1] - 1:i[1] + 1, i[2] - 1:i[2] + 1].sum() for a in range(3)])
                n /= max(np.linalg.norm(n), 1e-9)
                normals.append(tuple(own if n @ own < .05 else n))
        me.normals_split_custom_set(normals)


def render(code):
    sk = fk.load_skeleton(os.path.join(RULE, 'skeletons', code + '.json'))
    with np.load(os.path.join(HERE, 'work', code + '.npz')) as z:
        joints = json.loads(str(z['meta']))['joints']
        rest = {n.split(':', 1)[1]: (z[n], z['codes:' + n.split(':', 1)[1]]) for n in z.files if n.startswith('cubes:')}
    with open(os.path.join(HERE, 'tracks', code + '.json')) as f:
        tr = json.load(f)
    n = len(tr['frames'])
    picks = sorted({int(round(i * n / PICKS)) % n for i in range(PICKS)})
    top = max(range(n), key=lambda i: tr['frames'][i]['u'])
    picks[min(range(len(picks)), key=lambda i: abs(picks[i] - top))] = top
    only = os.environ.get('FRAMES')
    do = [int(x) for x in only.split(',')] if only else picks
    work = os.path.join(HERE, 'work', 'anim'); os.makedirs(work, exist_ok=True)
    out = os.path.join(HERE, 'frames', code)
    Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in tr['frames']]
    moved = shifts(rest, Rs)
    for i in do:
        R = Rs[i]
        arrays = {'meta': np.array(json.dumps({'joints': joints, 'rest_abduction_deg': 0.0}))}
        for name, (cubes, codes) in posed_parts(rest, R, moved[i]).items():
            arrays['cubes:' + name] = cubes.astype(np.int32)
            arrays['codes:' + name] = codes.astype(np.uint8)
        npz = os.path.join(work, '%s_%02d.npz' % (code, i))
        np.savez_compressed(npz, **arrays)
        head_top = BR.build_scene(npz)
        still_normals(rest, moved[i])
        bar = gear.make_barbell()
        bar.parent = bpy.data.objects['root']
        bar.location = tuple(int(round(float(v))) for v in (R['fist']['L'] + R['fist']['R']) / 2)
        blend = os.path.join(work, '%s.blend' % code)
        bpy.ops.wm.save_as_mainfile(filepath=blend)
        high = BR.SIZE + 8          # the same picture size for every frame and body
        lads = list(BR.LADDERS.values()) + GEAR_LADDERS
        LR.render_lit(blend, list(ANGLES), out, rotate=['root'], cam={'loc': (0, -300, BR.Z_CENTRE + 4), 'ortho': high}, res=(BR.SIZE, high), ramps=None, ink=BR.rgb(0, 0),
                      ladders=lads, poses=[('f%02d' % i, None)], scale=BR.SCALE)
        if code in IDS:
            id_pass(90, os.path.join(HERE, 'work', 'ids', code, 'f%02d_090.png' % i))
        print('RENDERED', code, 'frame', i, 'head top', head_top, 'bar', list(bar.location) if False else '', flush=True)
    if not only:
        with open(os.path.join(out, 'frames.json'), 'w') as f:
            json.dump({'body': code, 'track_frames': n, 'picks': picks, 'u': [tr['frames'][i]['u'] for i in picks], 'top': picks.index(top)}, f)


for code in sys.argv[sys.argv.index('--') + 1:]:
    render(code)
    if code in IDS and not os.environ.get('FRAMES'):
        still(code)
