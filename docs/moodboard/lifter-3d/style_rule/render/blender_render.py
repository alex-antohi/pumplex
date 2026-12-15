# Blender side of render.py: blender -b -P blender_render.py -- <key> [<key> ...]
# Reads work/<key>.npz (style_rule/export.py), makes one mesh of cube faces per part, turns the arms out by the rest angle and renders front (0)
# and side (90) into frames/<key>/ with method 1's camera, sun and outline (../../blender/light_render.py): 1 cube = 1 pixel, saved x 4.
import bpy, json, math, os, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
BLD = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'blender')
sys.path.insert(0, BLD)
import light_render as LR

ART = json.load(open(os.path.join(BLD, 'art.json')))['rgb']
rgb = lambda g, c: tuple(ART[str(g)][c])
# method 1's colours for the body codes (group, column): (ladder dark -> light, the flat colour in it)
ladder = lambda cols: {'ladder': [rgb(g, c) for g, c in cols], 'mid': 2, 'tone_idx': [1, 2, 3, min(4, len(cols) - 1)]}
LADDERS = {(1, 2): ladder([(1, i) for i in range(5)]),                       # skin
           (2, 2): ladder([(2, i) for i in range(4)]),                       # hair
           (4, 2): ladder([(0, i) for i in (8, 13, 21, 23, 24)]),            # shirt
           (5, 2): ladder([(0, i) for i in (6, 9, 10, 16, 20)]),             # shorts
           (6, 2): ladder([(0, i) for i in (3, 5, 7, 12, 17)])}              # boots
FLAT = {(6, 0): rgb(0, 3), (0, 18): rgb(0, 18)}                              # sole, visor: no tones
SIZE, Z_CENTRE, SCALE, CLIP_TOP = 160, -73, 4, 7        # method 1's camera: 160 x 160 cubes, z -153 .. 7
ARM = {s: ('upper_arm_' + s, 'forearm_' + s, 'fist_' + s) for s in 'LR'}
lin = lambda s: ((s / 255 + 0.055) / 1.055) ** 2.4 if s / 255 > 0.04045 else s / 255 / 12.92


def colour_of(code):
    ladder_ = LADDERS.get(code)
    if code in FLAT:
        c = FLAT[code]
    elif ladder_:
        c = ladder_['ladder'][ladder_['mid']]
    elif code[0] == 0:                  # the fixed row: visor tones, glints, mouth (detail lines, rule 18)
        c = rgb(0, code[1])
    else:                               # another column of a ladder group: a detail line, one tone of the same colour (rule 18)
        c = LADDERS[(code[0], 2)]['ladder'][code[1]]
    return [lin(x) for x in c] + [1.0]


def blurred_gradient(occ, sigma=2.2):
    """the gradient of the gaussian-blurred body: the smooth surface normal at a cube corner is its negative"""
    r = int(math.ceil(3 * sigma)); k = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2); k /= k.sum()
    a = occ.astype(np.float32)
    for ax in range(3):
        a = np.apply_along_axis(lambda m: np.convolve(m, k, 'same'), ax, a)
    return np.gradient(a)


def faces(cubes, codes):
    """the faces of one part's cubes that no cube of the same part covers: (corners (n,4,3), outward direction (n,3), colour (n,4))"""
    have = {tuple(c) for c in cubes.tolist()}
    quads, dirs, cols = [], [], []
    for c, code in zip(cubes.tolist(), codes.tolist()):
        for axis in range(3):
            for sign in (-1, 1):
                nb = list(c); nb[axis] += sign
                if tuple(nb) in have:
                    continue
                p0 = list(c); p0[axis] += sign > 0
                u, v = (axis + 1) % 3, (axis + 2) % 3
                q = [list(p0) for _ in range(4)]
                q[1][u] += 1; q[2][u] += 1; q[2][v] += 1; q[3][v] += 1
                quads.append(q if sign > 0 else q[::-1])
                d = [0, 0, 0]; d[axis] = sign
                dirs.append(d); cols.append(colour_of(tuple(code)))
    return np.array(quads), np.array(dirs, float), np.array(cols, np.float32)


def build_scene(path):
    """-> the body in a new empty scene, under the object 'root'; returns the z of its highest cube corner"""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with np.load(path) as z:
        meta = json.loads(str(z['meta']))
        parts = {n.split(':')[1]: (z[n], z['codes:' + n.split(':')[1]]) for n in z.files if n.startswith('cubes:')}
    every = np.concatenate([c for c, _ in parts.values()])
    lo = every.min(0) - 9
    occ = np.zeros(tuple(every.max(0) - lo + 10), bool)
    occ[tuple((every - lo).T)] = True
    grad = blurred_gradient(occ)

    mat = bpy.data.materials.new('cubes'); mat.use_nodes = True; nt = mat.node_tree; nt.nodes.clear()
    vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'col'
    em = nt.nodes.new('ShaderNodeEmission'); out = nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(vc.outputs['Color'], em.inputs['Color']); nt.links.new(em.outputs['Emission'], out.inputs['Surface'])

    def add(name, data, parent, at=(0, 0, 0)):
        ob = bpy.data.objects.new(name, data)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = parent
        ob.location = at
        return ob

    root = add('root', None, None)
    shoulders = {}
    for side, sign in (('L', 1), ('R', -1)):
        s = add('shoulder_' + side, None, root, tuple(meta['joints']['shoulder_' + side]))
        s.rotation_euler = (0, math.radians(meta['rest_abduction_deg'] * sign), 0)
        shoulders[side] = s
    for name, (cubes, codes) in parts.items():
        quads, dirs, cols = faces(cubes, codes)
        corners = quads.reshape(-1, 3)
        # smooth normal per face corner; the face's own direction where the field is flat or points inward
        n = np.zeros((len(corners), 3))
        for dx in (-1, 0):
            for dy in (-1, 0):
                for dz in (-1, 0):
                    i = corners - lo + (dx, dy, dz)
                    for a in range(3):
                        n[:, a] -= grad[a][i[:, 0], i[:, 1], i[:, 2]]
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        own = np.repeat(dirs, 4, axis=0)
        n = np.where(((n * own).sum(1) < 0.05)[:, None], own, n)
        me = bpy.data.meshes.new(name)
        me.from_pydata(corners.tolist(), [], np.arange(len(corners)).reshape(-1, 4).tolist())
        me.update()
        me.materials.append(mat)
        ca = me.color_attributes.new('col', 'FLOAT_COLOR', 'CORNER')
        ca.data.foreach_set('color', np.repeat(cols, 4, axis=0).ravel())
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        me.normals_split_custom_set([tuple(x) for x in n])
        side = next((s for s in 'LR' if name in ARM[s]), None)
        if side:        # the mesh stays in body places; the shoulder object turns it about the joint
            add(name, me, shoulders[side], tuple(-v for v in meta['joints']['shoulder_' + side]))
        else:
            add(name, me, root)
    return int(every[:, 2].max()) + 1


for key in sys.argv[sys.argv.index('--') + 1:]:
    top = build_scene(os.path.join(HERE, 'work', key + '.npz'))
    blend = os.path.join(HERE, 'work', key + '.blend')
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    extra = max(0, top + 2 - CLIP_TOP)          # a tall body: more rows, the same pixels per cube
    high = SIZE + extra
    lads = list(LADDERS.values())
    st = LR.render_lit(blend, [0, 90] + ([180] if os.environ.get('BACK') else []), os.path.join(HERE, 'frames', key), rotate=['root'], cam={'loc': (0, -300, Z_CENTRE + extra / 2), 'ortho': high},
                       res=(SIZE, high), ramps=None, ink=rgb(0, 0), ladders=lads, poses=[('stand', None)], scale=SCALE)
    print('RENDERED', key, st, flush=True)
