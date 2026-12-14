# Eye test, render: blender -b -P render_eye.py -- <OPTCODE> <m1 code> <m1 pilot dir name>
# Opens the method 1 pilot blend of the body, empties the meshes the new voxel parts replace (head, forearms, fists, boots stay),
# adds the voxel parts from work/<m1>/parts, renders front (0) and side (90) with the same camera / light as generator/render_gen.py.
import bpy, json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); R = os.path.dirname(os.path.dirname(HERE)); BLD = os.path.join(R, 'blender'); sys.path.insert(0, BLD)
import light_render as LR
OPT, M1, PDIR = sys.argv[sys.argv.index('--') + 1:][:3]
art = json.load(open(os.path.join(BLD, 'art.json'))); rgbc = lambda g, i: tuple(art['rgb'][str(g)][i]); ink = rgbc(0, 0)
PAL = [rgbc(1, 2), rgbc(0, 21), rgbc(0, 10), rgbc(0, 12), rgbc(0, 25), rgbc(0, 7)]
lin = lambda s: ((s / 255 + 0.055) / 1.055) ** 2.4 if s / 255 > 0.04045 else s / 255 / 12.92
SKIN = [rgbc(1, i) for i in range(5)]
LADS = [{'ladder': SKIN, 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(2, i) for i in range(4)], 'mid': 2, 'tone_idx': [1, 2, 3, 3]},
        {'ladder': [rgbc(0, i) for i in (8, 13, 21, 23, 24)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(0, i) for i in (0x06, 0x09, 0x0a, 0x10, 0x14)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [rgbc(0, i) for i in (0x03, 0x05, 0x07, 0x0c, 0x11)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]
ramps = [[rgbc(1, 1), rgbc(1, 2), rgbc(1, 3), rgbc(1, 4)], [rgbc(2, 1), rgbc(2, 2), rgbc(2, 3), rgbc(2, 3)], [rgbc(0, 13), rgbc(0, 21), rgbc(0, 23), rgbc(0, 24)],
         [rgbc(0, 9), rgbc(0, 10), rgbc(0, 16), rgbc(0, 20)], [rgbc(0, 5), rgbc(0, 7), rgbc(0, 12), rgbc(0, 17)]]
RES, ZC, SC = 160, -73, 4
KEEP = {'M04_head', 'fore_L', 'fore_R', 'hand_L', 'hand_R', 'shoe_L', 'shoe_R'}
src = os.path.join(BLD, 'pilot', PDIR, 'lifter_base4_%s.blend' % M1)
bpy.ops.wm.open_mainfile(filepath=src)
root = bpy.data.objects['M04_torso']
for ob in list(bpy.data.objects):
    if ob.type == 'MESH' and ob.name not in KEEP: ob.data.clear_geometry()
mat = bpy.data.materials.new('gen'); mat.use_nodes = True; nt = mat.node_tree; nt.nodes.clear()
vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'col'; em = nt.nodes.new('ShaderNodeEmission'); o = nt.nodes.new('ShaderNodeOutputMaterial')
nt.links.new(vc.outputs['Color'], em.inputs['Color']); nt.links.new(em.outputs['Emission'], o.inputs['Surface'])
pd = os.path.join(HERE, 'work2', M1, 'parts')
for fn in sorted(os.listdir(pd)):
    name = 'eye_' + fn[:-4]; z = np.load(os.path.join(pd, fn)); v, q, c, nrm = z['v'], z['q'], z['c'], z['n']
    me = bpy.data.meshes.new(name); me.from_pydata(v.tolist(), [], q.tolist()); me.update(); me.materials.append(mat)
    ca = me.color_attributes.new('col', 'FLOAT_COLOR', 'CORNER'); cols = np.array([[lin(x) for x in PAL[k]] + [1.0] for k in range(len(PAL))], np.float32)
    ca.data.foreach_set('color', np.repeat(cols[c], 4, axis=0).ravel())
    pn = nrm[q].reshape(-1, 3); fn_ = np.cross(v[q[:, 1]] - v[q[:, 0]], v[q[:, 2]] - v[q[:, 1]]); fn_ = fn_ / np.maximum(np.linalg.norm(fn_, axis=1, keepdims=True), 1e-9)
    pn = pn.reshape(-1, 4, 3); bad = (np.linalg.norm(pn, axis=2) < 0.2) | ((pn * fn_[:, None, :]).sum(2) < 0.05); pn = np.where(bad[..., None], fn_[:, None, :], pn)
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.normals_split_custom_set([tuple(x) for x in pn.reshape(-1, 3)])
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    par = bpy.data.objects['shoulder_' + name[-1]] if 'upper_arm' in name else root; ob.parent = par; ob.matrix_parent_inverse = par.matrix_world.inverted()
ABD = json.load(open(os.path.join(HERE, 'work2', M1, 'info.json')))['rest_abduction_deg']
for s_, sg in (('L', 1), ('R', -1)): bpy.data.objects['shoulder_' + s_].rotation_euler = (0, math.radians(ABD * sg), 0)
blend = os.path.join(HERE, 'work2', M1, 'body.blend'); bpy.ops.wm.save_as_mainfile(filepath=blend)
out = os.path.join(HERE, 'frames', OPT); os.makedirs(out, exist_ok=True)
st = LR.render_lit(blend, [0, 90], out, rotate=['M04_torso'], cam={'loc': (0, -300, ZC), 'ortho': RES}, res=(RES, RES), ramps=ramps, ink=ink, ladders=LADS, poses=[('stand', None)], scale=SC)
print('RENDERED', OPT, st)
