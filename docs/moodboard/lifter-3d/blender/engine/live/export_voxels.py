# engine/live/export_voxels.py: exports ANY lifter blend (base3 or base4 body) as a VOX1 voxel file for the live renderer (VOXELS.md).
# Run:  blender -b -P export_voxels.py -- <blend path> [out prefix]
#   e.g. blender -b -P export_voxels.py -- ../../pilot/F44_FLAT/lifter_base4_F44.blend      -> F44_voxels.bin + F44_voxels.json in this folder (prefix = the Body in the file name)
# The colour ladders (skin / hair / vest / shorts / shoes) come from the art.json NEXT TO the blend (a pilot body keeps its own), else ../../art.json. One Blender at a time.
import bpy, json, math, os, sys, struct, zlib
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(os.path.dirname(HERE))
args = sys.argv[sys.argv.index('--') + 1:]; blend = os.path.abspath(args[0]); bdir = os.path.dirname(blend)
stem = os.path.splitext(os.path.basename(blend))[0]; body = args[1] if len(args) > 1 else stem.split('_')[-1] if stem.startswith('lifter_base') else stem
if len(args) > 1: body = args[1]
bpy.ops.wm.open_mainfile(filepath=blend)
art = json.load(open(os.path.join(bdir, 'art.json') if os.path.exists(os.path.join(bdir, 'art.json')) else os.path.join(BLD, 'art.json'))); rgbc = lambda g, i: tuple(art['rgb'][str(g)][i])
LADDERS = [{'name': 'skin', 'ladder': [rgbc(1, i) for i in range(5)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
           {'name': 'hair', 'ladder': [rgbc(2, i) for i in range(4)], 'mid': 2, 'tone_idx': [1, 2, 3, 3]},
           {'name': 'vest', 'ladder': [rgbc(0, i) for i in (8, 13, 21, 23, 24)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
           {'name': 'shorts', 'ladder': [rgbc(0, i) for i in (0x06, 0x09, 0x0a, 0x10, 0x14)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
           {'name': 'shoes', 'ladder': [rgbc(0, i) for i in (0x03, 0x05, 0x07, 0x0c, 0x11)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]
LOOK = {'light_dir': [-0.45, -0.75, 0.48], 'ambient': 0.20, 'sun': 0.80, 'thresh': [0.42, 0.84, 0.94], 'up_min': 0.35, 'ink': list(rgbc(0, 0)), 'ladders': LADDERS,
        'canvas': {'w': 160, 'h': 160, 'x0': -80, 'z_top': 7}}      # world x -80..80 -> columns, world z 7..-153 -> rows (camera: ortho 160, z centre -73)
PARTS = [('head', 'M04_head', 'head')] + ([('chest', 'torso_chest', 'chest'), ('belly', 'torso_belly', 'belly')] if 'torso_chest' in bpy.data.objects else [('chest', 'M04_torso', 'chest')]) + [('pelvis', 'shorts', 'pelvis')]      # base3: chest + belly; base4: one torso (fk part chest)
for s in 'LR':
    PARTS += [('shoulder_' + s, 'shoulder_' + s, 'shoulder_cap_' + s), ('upper_' + s, 'upper_' + s, 'upper_arm_' + s), ('fore_' + s, 'fore_' + s, 'forearm_' + s), ('hand_' + s, 'hand_' + s, 'hand_' + s),
              ('thigh_' + s, 'thigh_' + s, 'thigh_' + s), ('shin_' + s, 'shin_' + s, 'shin_' + s), ('shoe_' + s, 'shoe_' + s, 'shoe_' + s)]
def lin2srgb(c): return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(np.maximum(c, 0), 1 / 2.4) - 0.055)
# ------------------------------------------------------------ 1. voxel faces
bpy.context.view_layer.update()
palette = []; pal_ix = {}
def pal(rgb):
    if rgb not in pal_ix: pal_ix[rgb] = len(palette); palette.append(rgb)
    return pal_ix[rgb]
for L in LADDERS:
    for c in L['ladder']: pal(tuple(c))
pal(tuple(LOOK['ink']))
ladder_of = {}
for ri, L in enumerate(LADDERS):
    for k, c in enumerate(L['ladder']): ladder_of.setdefault(tuple(c), []).append((ri, k))
dups = {c: v for c, v in ladder_of.items() if len(v) > 1}
parts_out = []; blob = {k: [] for k in ('ix', 'iy', 'iz', 'dir', 'col', 'nrm')}; off = 0; unk = set()
for pname, oname, fname in PARTS:
    o = bpy.data.objects[oname]; me = o.data; mw = np.array(o.matrix_world)
    assert np.allclose(mw[:3, :3], np.eye(3)), oname
    n = len(me.vertices); P = np.empty(n * 3, np.float32); me.vertices.foreach_get('co', P); P = P.reshape(-1, 3) + mw[:3, 3]
    origin = P.min(0)
    G = (P - origin); assert np.abs(G - np.rint(G)).max() < 2e-3, (oname, np.abs(G - np.rint(G)).max())
    G = np.rint(G).astype(np.int32)
    nf = len(me.polygons); cn = me.corner_normals; cols = np.empty(len(me.loops) * 4, np.float32); me.attributes['col'].data.foreach_get('color', cols); cols = cols.reshape(-1, 4)
    rec = {k: [] for k in blob}
    for p in me.polygons:
        assert p.loop_total == 4
        vi = [me.loops[l].vertex_index for l in range(p.loop_start, p.loop_start + 4)]; g = G[vi]
        A = [a for a in range(3) if (g[:, a] == g[0, a]).all()]; assert len(A) == 1, (oname, g)
        A = A[0]; a, b = [t for t in range(3) if t != A]; lo = g.min(0)
        sgn = 1 if p.normal[A] > 0 else 0
        # canonical corner order: (a0 b0) (a1 b0) (a1 b1) (a0 b1)
        order = []
        for (da, db) in ((0, 0), (1, 0), (1, 1), (0, 1)):
            j = next(i for i in range(4) if g[i, a] == lo[a] + da and g[i, b] == lo[b] + db); order.append(j)
        nr = np.array([[cn[p.loop_start + j].vector[t] for t in range(3)] for j in order])
        c = cols[p.loop_start]; assert (np.abs(cols[p.loop_start:p.loop_start + 4] - c).max() < 1e-6)
        rgb = tuple(int(v) for v in np.rint(lin2srgb(c[:3]) * 255)); ci = pal(rgb)
        det = 1 if any(k != L_['mid'] for (ri, k) in ladder_of.get(rgb, []) for L_ in [LADDERS[ri]]) else 0
        if rgb not in ladder_of: unk.add(rgb)
        rec['ix'].append(lo[0]); rec['iy'].append(lo[1]); rec['iz'].append(lo[2]); rec['dir'].append(2 * A + (0 if sgn else 1) | (det << 3)); rec['col'].append(ci)
        rec['nrm'].append(np.clip(np.rint(nr * 127), -127, 127).astype(np.int8).ravel())
    ext = [int(max(rec[k]) + 1) for k in ('ix', 'iy', 'iz')]; assert max(ext) <= 256, (oname, ext)
    parts_out.append({'name': pname, 'blend_object': oname, 'fk_part': fname, 'origin': [float(v) for v in origin], 'faces': nf, 'offset': off, 'extent': ext})
    for k in blob: blob[k].append(np.array(rec[k], np.int8 if k == 'nrm' else np.uint8))
    off += nf
total = off
bin_ = bytearray(b'VOX1'); bin_ += struct.pack('<HH', len(parts_out), len(palette))
for c in palette: bin_ += bytes(c)
for p in parts_out: bin_ += struct.pack('<16sfffI', p['name'].encode(), *p['origin'], p['faces'])
for k in ('ix', 'iy', 'iz', 'dir', 'col', 'nrm'):
    for arr in blob[k]: bin_ += arr.tobytes()
open(os.path.join(HERE, body + '_voxels.bin'), 'wb').write(bytes(bin_))
meta = {'format': 'VOX1, see VOXELS.md', 'source_blend': os.path.relpath(blend, BLD).replace(os.sep, '/'), 'source_blend': os.path.relpath(blend, BLD).replace(os.sep, '/'), 'faces_total': total, 'palette': [list(c) for c in palette], 'parts': parts_out, 'look': LOOK, 'colours_not_in_a_ladder': [list(c) for c in sorted(unk)], 'ladder_colour_overlaps': {str(k): v for k, v in dups.items()}}
json.dump(meta, open(os.path.join(HERE, body + '_voxels.json'), 'w'), indent=1)
print('VOXELS faces', total, 'palette', len(palette), 'bin bytes', len(bin_), 'gzip', len(zlib.compress(bytes(bin_), 9)), 'overlaps', dups, 'non-ladder colours', sorted(unk))
