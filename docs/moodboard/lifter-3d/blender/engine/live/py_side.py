# engine/live/py_side.py: STEP 0.6, the Blender/python side. Run:  blender -b ../../lifter_base3.blend -P py_side.py
# Writes (all into engine/live/): M04_voxels.bin + M04_voxels.json (the parts as compact voxel faces), poses.json (test poses + fk.py's part matrices, to check the JS port),
# tracks/*.track (+ .json readable twin) for two lifts, track_sizes.json.
import bpy, json, math, os, sys, struct, zlib
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(os.path.dirname(HERE)) if os.path.basename(os.path.dirname(HERE)) == 'engine' else None
BLD = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(BLD, 'engine'))
import fk, convert_old as co

art = json.load(open(os.path.join(BLD, 'art.json'))); rgbc = lambda g, i: tuple(art['rgb'][str(g)][i])
# ------------------------------------------------------------ look constants (render_lifter.py lightdetail path + light_render.py)
LADDERS = [{'name': 'skin', 'ladder': [rgbc(1, i) for i in range(5)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
           {'name': 'hair', 'ladder': [rgbc(2, i) for i in range(4)], 'mid': 2, 'tone_idx': [1, 2, 3, 3]},
           {'name': 'vest', 'ladder': [rgbc(0, i) for i in (8, 13, 21, 23, 24)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
           {'name': 'shorts', 'ladder': [rgbc(0, i) for i in (0x06, 0x09, 0x0a, 0x10, 0x14)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
           {'name': 'shoes', 'ladder': [rgbc(0, i) for i in (0x03, 0x05, 0x07, 0x0c, 0x11)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]
LOOK = {'light_dir': [-0.45, -0.75, 0.48], 'ambient': 0.20, 'sun': 0.80, 'thresh': [0.42, 0.84, 0.94], 'up_min': 0.35, 'ink': list(rgbc(0, 0)), 'ladders': LADDERS,
        'canvas': {'w': 160, 'h': 160, 'x0': -80, 'z_top': 7}}      # world x -80..80 -> columns, world z 7..-153 -> rows (camera: ortho 160, z centre -73)
PARTS = [('head', 'M04_head', 'head'), ('chest', 'torso_chest', 'chest'), ('belly', 'torso_belly', 'belly'), ('pelvis', 'shorts', 'pelvis')]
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
open(os.path.join(HERE, 'M04_voxels.bin'), 'wb').write(bytes(bin_))
meta = {'format': 'VOX1, see VOXELS.md', 'faces_total': total, 'palette': [list(c) for c in palette], 'parts': parts_out, 'look': LOOK, 'colours_not_in_a_ladder': [list(c) for c in sorted(unk)], 'ladder_colour_overlaps': {str(k): v for k, v in dups.items()}}
json.dump(meta, open(os.path.join(HERE, 'M04_voxels.json'), 'w'), indent=1)
print('VOXELS faces', total, 'palette', len(palette), 'bin bytes', len(bin_), 'gzip', len(zlib.compress(bytes(bin_), 9)), 'overlaps', dups, 'non-ladder colours', sorted(unk))

# ------------------------------------------------------------ 2. test poses + fk matrices
sk = fk.load_skeleton('M04'); MV = json.load(open(os.path.join(BLD, 'moves.json')))['moves']
def smooth(u): u = min(1.0, max(0.0, u)); return u * u * (3 - 2 * u)
def key_at(move, t):
    ks = move['keys']
    if t <= ks[0]['t']: return dict(ks[0])
    for k0, k1 in zip(ks, ks[1:]):
        if k0['t'] <= t <= k1['t']:
            u = 0 if k1['t'] == k0['t'] else smooth((t - k0['t']) / (k1['t'] - k0['t'])); lerp = lambda a, b: a + (b - a) * u
            return {'up': [lerp(a, b) for a, b in zip(k0['up'], k1['up'])], 'el': lerp(k0['el'], k1['el']), 'wr': [lerp(a, b) for a, b in zip(k0['wr'], k1['wr'])], 'lift': lerp(k0['lift'], k1['lift']), 'head': lerp(k0['head'], k1['head'])}
    return dict(ks[-1])
def pose_of(move, t):
    p = fk.apply_coupling(sk, co.key_to_pose(key_at(MV[move], t)))
    for s_ in 'LR':
        d = p['forearm_twist_' + s_]; d['pronation_supination'] = (d['pronation_supination'] + 180.0) % 360.0 - 180.0 if d['pronation_supination'] < -180 else d['pronation_supination']      # -270 = +90 (underhand)
    return fk.apply_limits(p, 'clamp')[0]      # tracks hold final, clamped values
def mat_json(M): return [[float(x) for x in r] for r in M]
tests = [('rest_000', 0, {}), ('rest_045', 45, {}), ('rest_090', 90, {}), ('curl_045', 45, pose_of('curl_bar', 0.3636)), ('press_090', 90, pose_of('press_bar_v1', 0.5))]
out = []
for name, ang, pose in tests:
    r = fk.fk(sk, pose, limits='clamp'); out.append({'name': name, 'angle': ang, 'pose': r['pose'], 'violations': [list(v) for v in r['violations']], 'parts': {k: mat_json(v) for k, v in r['parts'].items()}})
json.dump(out, open(os.path.join(HERE, 'poses.json'), 'w'), indent=1)
print('POSES', [(t['name'], len(t['violations'])) for t in out])

# ------------------------------------------------------------ 3. tracks
spec = fk.joints_spec(); CH = []
for jn in spec['order']:
    for a in spec['joints'].get(jn, {}).get('axes', []): CH.append((jn, a['name']))

def chan_id(joint, axis): return CH.index((joint[:-2] if joint[-2:] in ('_L', '_R') else joint, axis))
SCALE = 64.0
def make_track(move, nframes=12):
    mv = MV[move]; poses = [pose_of(move, i / nframes) for i in range(nframes)]
    names = sorted({(j, a) for p in poses for j, v in p.items() for a in v if j[-2:] != '_R'})
    for p in poses:                                   # symmetric lifts: R == L for every channel
        for j, v in p.items():
            if j[-2:] == '_R':
                for a, x in v.items(): assert abs(x - p[j[:-2] + '_L'][a]) < 1e-9, (move, j, a)
    ch = []
    for (j, a) in names:
        vals = [round(p.get(j, {}).get(a, 0.0) * SCALE) for p in poses]
        if all(v == 0 for v in vals): continue
        ch.append({'joint': j, 'axis': a, 'id': chan_id(j, a), 'q': vals, 'const': len(set(vals)) == 1})
    return mv, ch
os.makedirs(os.path.join(HERE, 'tracks'), exist_ok=True); sizes = {}
for move in ('curl_bar', 'press_bar_v1'):
    mv, ch = make_track(move); nf = len(ch[0]['q']); cst = [c for c in ch if c['const']]; var = [c for c in ch if not c['const']]
    b = bytearray(b'LTK1'); b += struct.pack('<BBBB', nf, len(var), len(cst), 1)       # frames, varying channels, constant channels, flags (bit0: R side = L side)
    for c in cst: b += struct.pack('<Bh', c['id'], c['q'][0])
    for c in var: b += struct.pack('<B', c['id'])
    for f in range(nf):
        for c in var: b += struct.pack('<h', c['q'][f])
    open(os.path.join(HERE, 'tracks', move + '.track'), 'wb').write(bytes(b))
    json.dump({'lift': move, 'name': mv['name'], 'frames': nf, 'scale': SCALE, 'mirror_R_from_L': True, 'channels': [{'id': c['id'], 'joint': c['joint'], 'axis': c['axis'], 'const': c['const'], 'q': c['q'][:1] if c['const'] else c['q']} for c in ch]},
              open(os.path.join(HERE, 'tracks', move + '.track.json'), 'w'), indent=1)
    sizes[move] = {'bytes': len(b), 'gzip': len(zlib.compress(bytes(b), 9)), 'frames': nf, 'varying': len(var), 'const': len(cst), 'bytes_per_frame_varying_only': 2 * len(var)}
json.dump({'channels_table': ['%d %s.%s' % (i, j, a) for i, (j, a) in enumerate(CH)], 'sizes': sizes}, open(os.path.join(HERE, 'track_sizes.json'), 'w'), indent=1)
print('TRACKS', sizes, 'channels in the table', len(CH))
