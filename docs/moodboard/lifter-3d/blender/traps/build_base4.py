# traps/build_base4.py: lifter_base3.blend (READ ONLY) -> ../lifter_base4.blend + ../lifter_base4_joints.json: base3 + a TRAP part per side cut out of the top of torso_chest.
# Run: blender -b -P traps/build_base4.py [-- --body=M04 --dir=<dir>]   no args = today's files in blender/ (lifter_base3.blend -> lifter_base4.blend); --body=K --dir=D: D/lifter_base3_K.blend + D/lifter_base3_K_joints.json -> D/lifter_base4_K.blend + D/lifter_base4_K_joints.json (torso_art.json of D gives TX0 / TY0)
# The chest mesh is unshared quads (4 verts per face, one per voxel face), so each face is dealt to its voxel (cell = floor(face centre - 0.5 normal)); the solid cells come from the parity of the
# +-Z (lattice z) faces per column. Trap L = lattice x 1..17, rows 1..9 (cut plane at x 18 = the neck-socket edge, and the bottom of row 9); trap R = the mirror (x 34..50).
# The trap and the chest each get closing faces (mid cloth, plain normals) on the cut planes, so both pieces stay closed bodies. No overlap is needed: the skin weight is 0 on both cut planes (trap_fk.py).
import bpy, os, sys, json, math
import numpy as np
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(HERE)
ARGV = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
def arg(n, d): return next((a.split('=', 1)[1] for a in ARGV if a.startswith('--' + n + '=')), d)
BODY = arg('body', None); DIR = arg('dir', BLD); SUF = ('_' + BODY) if BODY else ''; IN3 = 'lifter_base3%s.blend' % SUF; J3 = 'lifter_base3%s_joints.json' % SUF; OUT4 = 'lifter_base4%s.blend' % SUF; J4 = 'lifter_base4%s_joints.json' % SUF
TX0, TY0 = (lambda b: (b['x0'], b['y0']))(json.load(open(os.path.join(DIR, 'torso_art.json')))['boxes']['torso']) if BODY else (58, 47)      # frame position of the torso picture (58, 47 for M04)
LENLIFT = 16.0      # M04-DESIGNED: the owner's leg length choice L16 (the whole body is lifted by it)
XR = {'L': (1, 17), 'R': (34, 50)}; YR = (1, 9)      # trap cut (M04): lattice x 1..17 / 34..50 (the torso picture is 52 wide, neck socket edge at x 18 / 34), rows 1..9
BX = {'L': (7, 25), 'R': (26, 44)}; BY = (10, 20); BDEPTH = 3; BHW = 19.0      # blade blocks (M04): the back shell (3 voxels deep) of lattice x 7..25 (L) / 26..44 (R), rows 10..20; weight half width 19
if BODY and BODY != 'M04':      # the rule (SHAPE-RULE 5.3): everything in fractions of this body's torso picture; rows by cell row (the torso picture starts at cell row TY0 - 16)
    sys.path.insert(0, os.path.join(BLD, 'pilot')); import shape_rule as SR
    _art = json.load(open(os.path.join(DIR, 'torso_art.json'))); _W = _art['front']['w']; _cx = _W // 2; _nw = int(math.ceil(SR.shape(BODY, 0.7)['neck']['NECKW'] / 2.0)); _hw = _W / 2.0; _sho = json.load(open(os.path.join(DIR, 'arms_art.json')))['pivots']['upperL'][1]; _c0 = TY0 - 16
    XR = {'L': (1, _cx - _nw - 1), 'R': (_cx + _nw, _W - 2)}; YR = (33 - _c0, _sho - 3 - _c0)      # the same cell rows as M04 (lattice 1..9 = cell 33..41 with the shoulder row 44; the doc counts one row up)
    BX = {'L': (_cx - int(round(0.73 * _hw)), _cx - 1), 'R': (_cx, _cx + int(round(0.73 * _hw)) - 1)}; BY = (42 - _c0, 52 - _c0); BHW = 0.73 * _hw
bpy.ops.wm.open_mainfile(filepath=os.path.join(DIR, IN3))
chest = bpy.data.objects['torso_chest']; me = chest.data
n_poly = len(me.polygons)
cn = np.array([list(c.vector) for c in me.corner_normals]); ca = me.color_attributes['col']
cols = np.array([list(d.color) for d in ca.data])
NB = {'+z': (0, 0, 1), '-z': (0, 0, -1), '-x': (-1, 0, 0), '+x': (1, 0, 0), '+y': (0, 1, 0), '-y': (0, -1, 0)}
Qd = {'+z': [(0, 1, 1), (1, 1, 1), (1, 0, 1), (0, 0, 1)], '-z': [(1, 1, 0), (0, 1, 0), (0, 0, 0), (1, 0, 0)], '-x': [(0, 1, 0), (0, 1, 1), (0, 0, 1), (0, 0, 0)],
      '+x': [(1, 1, 1), (1, 1, 0), (1, 0, 0), (1, 0, 1)], '+y': [(0, 0, 1), (1, 0, 1), (1, 0, 0), (0, 0, 0)], '-y': [(0, 1, 0), (1, 1, 0), (1, 1, 1), (0, 1, 1)]}
P3 = lambda x, y, z: (x + TX0 - 84, -z, -(y + TY0))
def blender_dir(d): return (d[0], -d[2], -d[1])
cell_of = []; solid_ev = {}
for p in me.polygons:
    c = np.array(p.center); n = np.array(p.normal); q = c - n * 0.5
    X, Y, Z = (int(math.floor(t + 1e-6)) for t in q)
    cell = (X + 84 - TX0, -Z - TY0 - 1, -Y - 1)      # (x, y, z) lattice (M04: X + 26, -Z - 48)
    cell_of.append(cell)
    if abs(n[1]) > 0.5: solid_ev.setdefault((cell[0], cell[1]), []).append(c[1])
S = set()
for (x, y), ev in solid_ev.items():
    ev = sorted(ev); assert len(ev) % 2 == 0, (x, y, ev)
    for a, b in zip(ev[0::2], ev[1::2]):
        # Blender Y = -z: cells z with -z-1 >= a and -z <= b  ->  z from -b to -a-1
        for z in range(int(round(-b)), int(round(-a))): S.add((x, y, z))
exposed = sum(1 for (x, y, z) in S for d in NB.values() if (x + d[0], y + d[1], z + d[2]) not in S)
print('solid cells', len(S), 'exposed faces', exposed, 'chest polys', n_poly); assert exposed == n_poly
T = {side: {c for c in S if XR[side][0] <= c[0] <= XR[side][1] and YR[0] <= c[1] <= YR[1]} for side in 'LR'}
TALL = T["L"] | T["R"]
# blade blocks BX / BY / BDEPTH: see the top (M04: lattice x 7..25 / 26..44, rows 10..20, 3 voxels deep)
BL = {}
for side in "LR":
    cand = {c for c in S if BX[side][0] <= c[0] <= BX[side][1] and BY[0] <= c[1] <= BY[1] and c not in TALL}
    zmin = {}
    for (x, y, z) in cand: zmin[(x, y)] = min(zmin.get((x, y), 99), z)
    BL[side] = {c for c in cand if c[2] < zmin[(c[0], c[1])] + BDEPTH}
BALL = BL["L"] | BL["R"]
print("blade cells", {k: len(v) for k, v in BL.items()})
def part_of(c): return "L" if c in T["L"] else "R" if c in T["R"] else "bL" if c in BL["L"] else "bR" if c in BL["R"] else "chest"
print('trap cells', {k: len(v) for k, v in T.items()})
def corner_data(fi):
    p = me.polygons[fi]; vs = [tuple(me.vertices[me.loops[l].vertex_index].co) for l in p.loop_indices]
    return vs, [tuple(cn[l]) for l in p.loop_indices], [tuple(cols[l]) for l in p.loop_indices]
MID = None
for fi, p in enumerate(me.polygons):      # MID cloth colour = colour of the most common flat-ish tone: take the "+y/-y" cap colours of the chest (mid cloth)
    if abs(p.normal.z) > 0.9: MID = tuple(cols[p.loop_indices[0]]); break
print('MID cloth', MID)
def make_face(cell, dname):
    x, y, z = cell; vs = [P3(x + a, y + b, z + c) for (a, b, c) in Qd[dname]]; bd = Vector(blender_dir(NB[dname]))
    a_, b_, c_ = (Vector(v) for v in vs[:3])
    if (b_ - a_).cross(c_ - a_).dot(bd) < 0: vs = vs[::-1]
    return vs, [tuple(bd)] * 4, [MID] * 4
data = {k: [] for k in ('chest', 'L', 'R', 'bL', 'bR')}
for fi in range(n_poly): data[part_of(cell_of[fi])].append(corner_data(fi))
caps = {k: 0 for k in data}
for c in S:
    for dn, d in NB.items():
        nb = (c[0] + d[0], c[1] + d[1], c[2] + d[2])
        if nb not in S or part_of(nb) == part_of(c): continue
        data[part_of(c)].append(make_face(c, dn)); caps[part_of(c)] += 1
print('cap faces', caps, 'faces', {k: len(v) for k, v in data.items()})
mat = me.materials[0]
def build(name, faces):
    vs, fs, nrm, cl = [], [], [], []
    for (v4, n4, c4) in faces: i = len(vs); vs.extend(v4); nrm.extend(n4); cl.extend(c4); fs.append((i, i + 1, i + 2, i + 3))
    m = bpy.data.meshes.new(name); m.from_pydata(vs, [], fs); m.update()
    m.polygons.foreach_set('use_smooth', [True] * len(fs)); m.normals_split_custom_set(nrm)
    a = m.color_attributes.new('col', 'FLOAT_COLOR', 'CORNER')
    for k, c in enumerate(cl): a.data[k].color = c
    m.materials.append(mat); return m
chest.data = build('torso_chest', data['chest'])
bpy.data.meshes.remove(me)
Z_TOP = -(YR[0] + TY0) + LENLIFT; Z_BOT = -(YR[1] + 1 + TY0) + LENLIFT       # world Z of the top of row 1 / the bottom of row 9 (+16: the length lift)
XN = {'L': XR['L'][1] + 1 + TX0 - 84, 'R': XR['R'][0] + TX0 - 84}; XS = {'L': XR['L'][0] + TX0 - 84, 'R': XR['R'][1] + 1 + TX0 - 84}
bpy.context.view_layer.update()
for side in 'LR':
    m = build('trap_' + side, data[side]); ob = bpy.data.objects.new('trap_' + side, m); bpy.context.scene.collection.objects.link(ob)
    ob.parent = chest.parent; ob.matrix_parent_inverse = chest.matrix_parent_inverse.copy(); ob.location = chest.location; ob.rotation_euler = chest.rotation_euler; ob.scale = chest.scale
    ob['trap_params'] = [float(XN[side]), float(XS[side]), float(Z_BOT), float(Z_TOP)]
    ob['trap_about'] = 'xn (neck-side edge, weight 0), xs (shoulder-side edge, weight 1), zb (bottom, weight 0), zt (top, weight 1): world rest coordinates. See traps/TRAPS.md'
    print(side, 'params', list(ob['trap_params']))
# ---- blades: per-vertex static weights (see TRAPS.md): w = wx * wy * wz, g = crease profile ----
def col_surface(side):
    ys = {}
    for (x, y, z) in BL[side]: ys[(x, y)] = max(ys.get((x, y), -99.0), -z)      # world Y of the back face of the column = -z
    return ys
BZ_TOP = -(BY[0] + TY0) + LENLIFT; BZ_BOT = -(BY[1] + 1 + TY0) + LENLIFT
for side in 'LR':
    m = build('blade_' + side, data['b' + side]); ob = bpy.data.objects.new('blade_' + side, m); bpy.context.scene.collection.objects.link(ob)
    ob.parent = chest.parent; ob.matrix_parent_inverse = chest.matrix_parent_inverse.copy(); ob.location = chest.location; ob.rotation_euler = chest.rotation_euler; ob.scale = chest.scale
    ys = col_surface(side); n = len(m.vertices); w = np.zeros(n); g = np.zeros(n)
    X0 = TX0 - 84
    for i, v in enumerate(m.vertices):
        X, Y, Z = v.co.x, v.co.y, v.co.z + LENLIFT
        cx = X - X0; row = -(v.co.z) - TY0                          # lattice x / row (continuous) of the vertex
        ysurf = max([ys.get((int(math.floor(cx + dx)), int(math.floor(row + dy))), -99.0) for dx in (-0.5, 0.5) for dy in (-0.5, 0.5)])
        depth = ysurf - Y; wz = min(max(1.0 - depth / BDEPTH, 0.0), 1.0)
        off = abs(X); wx = math.sin(math.pi * min(max(off / BHW, 0.0), 1.0));      # blade half width BHW (M04 19, the rule 0.73 x half width) and crease width 5 (g, below)
        wy = math.sin(math.pi * min(max((BZ_TOP - Z) / (BZ_TOP - BZ_BOT), 0.0), 1.0))
        w[i] = wx * wy * wz; g[i] = max(1.0 - off / 5.0, 0.0) * wy * wz
    for nm, arr in (('blade_w', w), ('blade_g', g)):
        at = m.attributes.new(nm, 'FLOAT', 'POINT'); at.data.foreach_set('value', arr)
    ob['blade_about'] = 'static per-vertex weights blade_w (medial slide / follow) and blade_g (spine crease depth). See traps/TRAPS.md'
    print('blade', side, 'verts', n, 'w>0', int((w > 0).sum()))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(DIR, OUT4))
j = json.load(open(os.path.join(DIR, J3)))
j['about'] = ('' if not BODY or BODY == 'M04' else 'Body %s. ' % BODY) + 'lifter_base4.blend = lifter_base3.blend + two TRAP parts and two shoulder-BLADE parts (blade_L, blade_R, the back shell of the chest) (trap_L, trap_R) cut out of the top of torso_chest (parent j_chest, like the chest). ' + j['about'] + ' Traps: see traps/TRAPS.md (skinned between the chest and the shoulder block).'
j['traps'] = {      # M04-DESIGNED: bunch_px_at_elevation_6 1.5 (see trap_fk.py)
 'objects': ['trap_L', 'trap_R'], 'parent': 'j_chest', 'bones': ['chest (fk part "chest")', 'shoulder cap (fk part "shoulder_cap_<side>")'],
              'params_xn_xs_zb_zt': {s: [XN[s], XS[s], Z_BOT, Z_TOP] for s in 'LR'}, 'bunch_px_at_elevation_6': 1.5, 'lattice': {'L_x': list(XR['L']), 'R_x': list(XR['R']), 'rows': list(YR)}, 'code': 'traps/trap_fk.py'}
j['blades'] = {'objects': ['blade_L', 'blade_R'], 'parent': 'j_chest', 'attributes': ['blade_w', 'blade_g'], 'lattice': {'L_x': list(BX['L']), 'R_x': list(BX['R']), 'rows': list(BY), 'depth': BDEPTH}, 'code': 'traps/trap_fk.py (blade_bone, blade_deform)', 'medial_px_per_unit': 1.0, 'crease_px': 2.5}
if BODY and BODY != 'M04': j['blades']['centre'] = [round(0.605 * BHW, 3), 0.0, -43.5]      # round 3: |X|, Y, Z of the blade centre = 0.605 x BHW (M04: 11.5), see trap_fk.blade_bone(centre=)
json.dump(j, open(os.path.join(DIR, J4), 'w'), indent=1)
print('written', OUT4, '+', J4)
