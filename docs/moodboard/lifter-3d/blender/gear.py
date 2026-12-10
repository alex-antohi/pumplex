# gear.py: the barbell and the dumbbell as voxel objects (1 cube = 1 art px), same flat vertex-colour material as the body parts. Imported by gen_moves.py / animate.py.
# Both are centred on their own origin, long axis = X. Barbell: bar 116 long (x -58..58), plates from |x| = 46. Dumbbell: handle 18 long, a head each end (28 long all in all).
import bpy, math
Q = {'+x': [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)], '-x': [(0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)],
     '+y': [(0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0)], '-y': [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)],
     '+z': [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)], '-z': [(0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0)]}
NB = {'+x': (1, 0, 0), '-x': (-1, 0, 0), '+y': (0, 1, 0), '-y': (0, -1, 0), '+z': (0, 0, 1), '-z': (0, 0, -1)}
SHADE = {'+z': 1.0, '-y': 0.92, '+x': 0.78, '-x': 0.78, '+y': 0.7, '-z': 0.6}
def lin(c): c /= 255.0; return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def material():
    if 'gear_flat' in bpy.data.materials: return bpy.data.materials['gear_flat']
    mat = bpy.data.materials.new('gear_flat'); mat.use_nodes = True
    nt = mat.node_tree; nt.nodes.clear()
    vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'col'
    em = nt.nodes.new('ShaderNodeEmission'); out = nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(vc.outputs['Color'], em.inputs['Color']); nt.links.new(em.outputs['Emission'], out.inputs['Surface'])
    return mat
def voxel_object(name, parts, lit=True):
    """parts = [(set of (i, j, k) cells, (r, g, b) 0..255)]; one object, colour per part."""
    cell = {}
    for cells, rgb in parts:
        for c in cells: cell[c] = rgb
    verts, faces, cols = [], [], []
    for (i, j, k), rgb in cell.items():
        for f, (dx, dy, dz) in NB.items():
            if (i + dx, j + dy, k + dz) in cell: continue
            n = len(verts)
            for (a, b, c) in Q[f]: verts.append((i + a, j + b, k + c))
            faces.append((n, n + 1, n + 2, n + 3)); s = 1.0 if lit else SHADE[f]
            cols.append((lin(rgb[0]) * s, lin(rgb[1]) * s, lin(rgb[2]) * s, 1.0))
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    ca = me.color_attributes.new('col', 'FLOAT_COLOR', 'CORNER')
    for fi, f in enumerate(me.polygons):
        for li in f.loop_indices: ca.data[li].color = cols[fi]
    me.materials.append(material())
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); return ob
def disc(x0, x1, r, jk0=-12):       # cells with x in [x0, x1), round cross-section of radius r in y, z (centre on the origin: cells -n..n-1)
    n = int(math.ceil(r)) + 1
    return {(x, j, k) for x in range(x0, x1) for j in range(-n, n) for k in range(-n, n) if (j + 0.5) ** 2 + (k + 0.5) ** 2 <= r * r}
STEEL, PLATE = (176, 182, 196), (58, 58, 72)
STEEL_D, PLATE_D = STEEL, PLATE            # one mid tone per material: the light render makes the tones
def make_barbell():
    bar = disc(-58, 58, 1.8); bar_d = {c for c in bar if c[0] in (-58, 57)}          # the two end caps a shade darker
    parts = [(bar - bar_d, STEEL), (bar_d, STEEL_D)]
    for s in (-1, 1):
        a = disc(46, 50, 10.5); b = disc(50, 52, 8.0)
        if s < 0: a = {(-x - 1, j, k) for x, j, k in a}; b = {(-x - 1, j, k) for x, j, k in b}
        parts += [(a, PLATE), (b, PLATE_D)]
    return voxel_object('barbell', parts)
def make_dumbbell(name='dumbbell'):
    handle = disc(-9, 9, 1.6)
    parts = [(handle, STEEL)]
    for s in (-1, 1):
        h = disc(9, 14, 3.8); p = {(x, j, k) for x, j, k in h}
        if s < 0: p = {(-x - 1, j, k) for x, j, k in p}
        parts.append((p, PLATE))
    return voxel_object(name, parts)
def make_bar_short():
    """the short straight bar of the upright row: 80 long (x -40..40), a grey cap 3 px thick at each end, no plates"""
    bar = disc(-40, 40, 1.8); caps = {c for c in bar if c[0] < -37 or c[0] >= 37}
    return voxel_object('bar_short', [(bar - caps, STEEL), (caps | {(x, j, k) for (x, j, k) in disc(-40, -37, 3.0) | disc(37, 40, 3.0)}, PLATE)])
