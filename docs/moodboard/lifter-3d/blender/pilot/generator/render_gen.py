# generator/render_gen.py: Blender side (STEP 6/7). For each body: npz parts (+ the art head of the pilot blend) -> out/<Body>/body.blend -> front / side stand frames with the SAME camera and light pass as pilot/render_body.py.
# run: blender -b -P render_gen.py -- <Body[,Body...]> [angles 0,90] [outdir name]
import bpy, bmesh, json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); PIL = os.path.dirname(HERE); BLD = os.path.dirname(PIL); sys.path.insert(0, BLD)
import light_render as LR
a = sys.argv[sys.argv.index('--') + 1:]; BODIES = a[0].split(','); ANGLES = [int(t) for t in (a[1] if len(a) > 1 else '0,90').split(',')]; OUTN = a[2] if len(a) > 2 else ''
art = json.load(open(os.path.join(BLD, 'art.json'))); rgbc = lambda g, i: tuple(art['rgb'][str(g)][i]); ink = rgbc(0, 0)
PAL = [rgbc(1, 2), rgbc(0, 21), rgbc(0, 10), rgbc(0, 12), rgbc(0, 25), rgbc(0, 7)]     # skin, shirt, shorts, shoe, sole stripe, dark sole  (colour codes of gen_body.py)
lin = lambda s: ((s / 255 + 0.055) / 1.055) ** 2.4 if s / 255 > 0.04045 else s / 255 / 12.92
SKIN = [rgbc(1, i) for i in range(5)]
LADS = [{'ladder': SKIN, 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(2, i) for i in range(4)], 'mid': 2, 'tone_idx': [1, 2, 3, 3]},
        {'ladder': [rgbc(0, i) for i in (8, 13, 21, 23, 24)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(0, i) for i in (0x06, 0x09, 0x0a, 0x10, 0x14)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [rgbc(0, i) for i in (0x03, 0x05, 0x07, 0x0c, 0x11)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]
ramps = [[rgbc(1, 1), rgbc(1, 2), rgbc(1, 3), rgbc(1, 4)], [rgbc(2, 1), rgbc(2, 2), rgbc(2, 3), rgbc(2, 3)], [rgbc(0, 13), rgbc(0, 21), rgbc(0, 23), rgbc(0, 24)],
         [rgbc(0, 9), rgbc(0, 10), rgbc(0, 16), rgbc(0, 20)], [rgbc(0, 5), rgbc(0, 7), rgbc(0, 12), rgbc(0, 17)]]
R, ZC, SC = 160, -73, 4
def head_blend(body):
    d = os.path.join(PIL, 'M04' if body == 'M04' else body + '_FLAT'); return os.path.join(d, 'lifter_base4_%s.blend' % body)
def build_scene(body, odir):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = bpy.data.materials.new('gen'); mat.use_nodes = True; nt = mat.node_tree; nt.nodes.clear()
    vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'col'; em = nt.nodes.new('ShaderNodeEmission'); o = nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(vc.outputs['Color'], em.inputs['Color']); nt.links.new(em.outputs['Emission'], o.inputs['Surface'])
    root = bpy.data.objects.new('M04_torso', None); bpy.context.scene.collection.objects.link(root)
    sk = json.load(open(os.path.join(HERE, 'out', 'skeletons', body + '.json'))); J = sk['joints']
    piv = {}
    for s in 'LR':
        e = bpy.data.objects.new('shoulder_' + s, None); bpy.context.scene.collection.objects.link(e); e.parent = root; e.location = J['shoulder_' + s]; piv[s] = e
    bpy.context.view_layer.update()
    for fn in sorted(os.listdir(os.path.join(odir, 'parts'))):
        name = fn[:-4]; z = np.load(os.path.join(odir, 'parts', fn)); v, q, c, nrm = z['v'], z['q'], z['c'], z['n']
        me = bpy.data.meshes.new(name); me.from_pydata(v.tolist(), [], q.tolist()); me.update(); me.materials.append(mat)
        ca = me.color_attributes.new('col', 'FLOAT_COLOR', 'CORNER'); cols = np.array([[lin(x) for x in PAL[k]] + [1.0] for k in range(len(PAL))], np.float32)
        loopc = np.repeat(cols[c], 4, axis=0); ca.data.foreach_set('color', loopc.ravel())
        # smooth normals from the blurred body occupancy (outward-checked against the face normal)
        pn = nrm[q].reshape(-1, 3); fn_ = np.cross(v[q[:, 1]] - v[q[:, 0]], v[q[:, 2]] - v[q[:, 1]]); fn_ = fn_ / np.maximum(np.linalg.norm(fn_, axis=1, keepdims=True), 1e-9)
        pn = pn.reshape(-1, 4, 3); bad = (np.linalg.norm(pn, axis=2) < 0.2) | ((pn * fn_[:, None, :]).sum(2) < 0.05); pn = np.where(bad[..., None], fn_[:, None, :], pn)
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.normals_split_custom_set([tuple(x) for x in pn.reshape(-1, 3)])
        ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
        side = name[-1] if name.endswith(('_L', '_R')) else None
        if name.startswith(('upper_arm', 'fore', 'hand')): ob.parent = piv[side]; ob.matrix_parent_inverse = piv[side].matrix_world.inverted()
        else: ob.parent = root
    # the art head of the pilot blend, same place as today (0, -0.8022, -35)
    with bpy.data.libraries.load(head_blend(body)) as (src, dst): dst.objects = ['M04_head']
    h = dst.objects[0]; bpy.context.scene.collection.objects.link(h); h.parent = root; h.location = (0, -0.8022, -35); h.rotation_euler = (0, 0, 0)
    blend = os.path.join(odir, 'body.blend'); bpy.ops.wm.save_as_mainfile(filepath=blend); return blend
def run(body):
    odir = os.path.join(HERE, 'out', body); blend = build_scene(body, odir)
    rp = os.path.join(odir, 'shape_report.json'); ABD = json.load(open(rp)).get('rest_abduction_deg') or 0.0
    def REST(b):
        for s_, sg in (('L', 1), ('R', -1)): b.data.objects['shoulder_' + s_].rotation_euler = (0, math.radians(ABD * sg), 0)
        b.context.view_layer.update()
    tmp = os.path.join(HERE, 'out', body, 'frames' + OUTN)
    st = LR.render_lit(blend, ANGLES, tmp, rotate=['M04_torso'], cam={'loc': (0, -300, ZC), 'ortho': R}, res=(R, R), ramps=ramps, ink=ink, ladders=LADS, poses=[('stand', REST)], scale=SC)
    fd = os.path.join(HERE, 'frames', body, OUTN) if OUTN else os.path.join(HERE, 'frames', body); os.makedirs(fd, exist_ok=True)
    import shutil
    for ang, nm in ((0, 'front'), (90, 'side')):
        if ang in ANGLES: shutil.copy(os.path.join(tmp, 'stand_%03d.png' % ang), os.path.join(fd, nm + '.png'))
    print('RENDERED', body, st)
for b in BODIES: run(b)
