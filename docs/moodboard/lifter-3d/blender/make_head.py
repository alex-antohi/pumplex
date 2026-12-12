# make_head.py: a body's head as a voxel mesh (--body=M04 default, --out=<dir> default = this folder), 1 art pixel = 1 cube. Run: blender -b -P make_head.py
# Solid = stack of round horizontal slices: half-width from the front silhouette, depth from the side silhouette, superellipse.
# Colour by angle round the head (normalised slice angle: front +-55, back +-55, side between), hard switch; top cap from the top picture, a step lighter.
import bpy, json, os, math
import sys
_a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
SHADE_MODE = next((x.split('=')[1] for x in _a if x.startswith('--shade=')), 'drawn')   # drawn (today's art) | lightdetail (as light, but the drawn thin marks / features stay as DETAIL on top of the lit SHADE areas) | flat (one mid tone per material, feature lines) | light (flat colours + smooth normals; shaded at render time by light_render.py)
assert SHADE_MODE in ('drawn', 'flat', 'light', 'lightdetail')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import light_render as LR
here = os.path.dirname(os.path.abspath(__file__))
BODY = next((x.split('=')[1] for x in _a if x.startswith('--body=')), 'M04'); OUTD = next((x.split('=', 1)[1] for x in _a if x.startswith('--out=')), here); os.makedirs(OUTD, exist_ok=True)   # art.json in, blend + debug pictures out
art = json.load(open(os.path.join(OUTD, 'art.json')))
W, H, D0 = art['front']['w'], art['front']['h'], art['side']['w']    # the canvas: M04 30 x 31 rows, depth 24; every other body 34 x 31 (the female side picture is 20 deep) - dump_art.mjs pastes the pictures onto it           # drawn box: x columns, y rows (down), z back(0) .. front(23); D = D0 + E after widening (below)
P = {k: art[k] for k in ('front', 'side', 'back', 'top')}
EPS = 0.0
def core(p): return [a >= 0 and not o for a, o in zip(p['a'], p['o'])]
C = {k: core(P[k]) for k in P}
rgb = {int(g): v for g, v in art['rgb'].items()}
def lin(c): c /= 255.0; return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def colour(code):
    c = rgb[code >> 8][code & 255] or rgb[code >> 8][2]
    return (lin(c[0]), lin(c[1]), lin(c[2]), 1.0)
NF, NB_ = 3.5, 2.5      # M04-DESIGNED: superellipse exponents: front half a bit squarer so the face stays flat, back half rounder
def rowext(k, y):
    p = P[k]; xs = [x for x in range(p['w']) if C[k][y * p['w'] + x]]
    return (min(xs), max(xs) + 1) if xs else None
# Per row (drawn z frame): front x-range FX, depth range ZB..ZF. Skull/face rows 0-21: depth = front width, extra columns at the BACK, face
# profile (ZF) as drawn. Chin rows 22-24 taper in steps (chin stays forward, ZF as drawn). From row 25 down: a real neck, a round column
# NECKW wide and deep, set back under the skull (centre NECKBACK px behind the face centre). Whatever is wider in the front picture
# there (collar, shoulders) is left out. Widened z = drawn z + E.
JAW0, NECK0, NECKW = 22, 25, 15    # jaw row, neck start row (same on the canvas for both sexes), neck width (M04 15)
SHAPE = None; VARIANT = next((x.split('=')[1] for x in _a if x.startswith('--shape=')), 'FLAT')      # M04 keeps its designed values (identical); every other body: the SHAPE RULE (pilot/shape_rule.py), section 3
if BODY != 'M04':
    sys.path.insert(0, os.path.join(here, 'pilot')); import shape_rule as SR; SHAPE = SR.shape(BODY, SR.VARIANTS[VARIANT]); NECKW = SHAPE['neck']['NECKW']
# BACK of the head: ONE smooth profile. Skull dome above row YC (superellipse mirrored round the face centre ZC), then an arc down to the
# nape (row YN), then the straight vertical back of the neck (BN). The face profile (ZF) stays as drawn.
YC, YTOP, ZC, NP, YN, BN, RR = 12.0, 1.0, 10.0, 2.3, 24.0, 2.0, 11.0    # the skull-back profile (dome row, top row, face centre z, exponent, nape row, neck back z, radius): M04
if SHAPE: _c = SHAPE['head']['consts']; YC, YTOP, ZC, YN, BN, RR = float(_c['YC']), float(_c['YTOP']), float(_c['ZC']), float(_c['YN']), float(_c['BN']), float(_c['R'])      # M: BN = 9.5 - NECKW / 2; F: YTOP 3, YC 13, ZC 8.5, R 9.5, BN = 7.5 - NECKW / 2
PIV0 = 5 if (SHAPE and BODY[0] == 'F') else 3      # skull rows PIV0..22 for the spin centre)
def back_curve(y):
    yy = y + 0.5
    if yy <= YC: t = (YC - yy) / (YC - YTOP); return ZC - RR * (1 - t ** NP) ** (1 / NP)
    if yy >= YN: return BN
    t = (yy - YC) / (YN - YC); return (ZC - RR) + (BN - (ZC - RR)) * (1 - (1 - t ** 2.0) ** 0.5)
TAPER = {22: 20, 23: 18, 24: 16}    # chin rows 22-24 width steps (M04); the rule: min(drawn core width, face width at row 25 x 0.91 / 0.82 / 0.73)
if SHAPE: TAPER = dict(zip((22, 23, 24), SHAPE['head']['taper']))
FX, ZB, ZF = {}, {}, {}
for y in range(H):
    fx, sz = rowext('front', y), rowext('side', y)
    if not fx or not sz: continue
    c = (fx[0] + fx[1]) / 2.0
    if y < JAW0: FX[y] = fx; ZF[y] = sz[1]; ZB[y] = back_curve(y)
    elif y < NECK0: w = TAPER[y]; FX[y] = (c - w / 2.0, c + w / 2.0); ZF[y] = sz[1]; ZB[y] = back_curve(y)
for y in range(NECK0, H):
    fx = rowext('front', y)
    if not fx: continue
    c = (fx[0] + fx[1]) / 2.0
    FX[y] = (c - NECKW / 2.0, c + NECKW / 2.0); ZB[y] = BN; ZF[y] = BN + NECKW
E = max(0, int(math.ceil(-min(ZB.values())))); D = D0 + E
CX, CZ = W / 2.0, D / 2.0
print('E', E, {y: (ZB[y], ZF[y]) for y in (1, 10, 20, 22, 23, 24, 25, 29) if y in ZB})
V = set(); ROW = {}
for y in sorted(FX):
    fx, sz = FX[y], (ZB[y] + E, ZF[y] + E)
    cx, a = (fx[0] + fx[1]) / 2.0, (fx[1] - fx[0]) / 2.0
    cz, d = (sz[0] + sz[1]) / 2.0, (sz[1] - sz[0]) / 2.0
    ROW[y] = (cx, cz, a, d)
    for x in range(W):
        for z in range(D):
            u, v = abs(x + 0.5 - cx) / a, (z + 0.5 - cz) / d
            n = (NF if v > 0 else NB_) if y < NECK0 else 2.3
            if u ** n + abs(v) ** n <= 1.0 + EPS: V.add((x, y, z))
print('BACK z per row', {y: min(z for (x, yy, z) in V if yy == y) - E for y in sorted(FX)})
def pick(k, x, y):    # inner colour of the picture at (x, y); nearest valid texel on the row, then rows around
    p = P[k]
    for dy in (0, -1, 1, -2, 2, -3, 3):
        yy = min(max(y + dy, 0), p['h'] - 1)
        for dx in range(p['w']):
            for xx in (x - dx, x + dx):
                if 0 <= xx < p['w'] and p['inner'][yy * p['w'] + xx] >= 0: return p['inner'][yy * p['w'] + xx]
    return 256 + 2
def side_pick(z, y):   # widened frame -> drawn side picture; behind the drawn back edge the back-most core texel repeats
    z0, z1 = rowext('side', y); zo = z - E
    if zo >= z0: return pick('side', zo, y)
    if pick('side', z0, y) >> 8 == 0: return pick('side', z0, y)      # strap / visor rows: the band simply continues
    L = z1 - z0; m = (z0 - zo - 1) % (2 * L); r = m if m < L else 2 * L - 1 - m
    return pick('side', z0 + r, y)                                    # hair / skin: the drawn columns mirrored, so clumps and shade steps carry on
def lighter(code):
    g, s = code >> 8, code & 255
    return code if g == 0 or s + 1 >= len(rgb[g]) or rgb[g][s + 1] is None else (g << 8) | (s + 1)
def code_of(face, x, y, z):
    if y >= JAW0:    # M04-DESIGNED (rows): lower face, flat bands, 3 skin tones: lit cheek/chin, dark band under the jaw falling on the neck top, mid neck
        return 0x102 if y < NECK0 else (0x100 if y < NECK0 + 2 else 0x101)
    if face == '+y': return lighter(pick('top', x, min(max(z - E, 0), D0 - 1)))      # top cap: the top picture, a step lighter
    if face == '-y': return pick('front', x, y)
    cx, cz, a, d = ROW[y]    # angle in the slice's own (normalised) frame, so the flat face counts as front
    th = math.degrees(math.atan2((x + 0.5 - cx) / a, (z + 0.5 - cz) / d))
    if abs(th) <= 55: return pick('front', x, y)
    if abs(th) >= 125: return pick('back', W - 1 - x, y)
    return side_pick(z, y)
def feat_h(c, front, y):   # flat / light modes: shaded materials -> their ONE mid tone; feature codes stay as drawn
    g = c >> 8
    if g == 0: return c                                              # ink, visor band, strap, eyes
    if g == 1: return c if (front and 12 <= y <= 21 and c in (256, 260)) else 0x102     # M04-DESIGNED: the face-mark rows 12..21     # skin mid; nose / mouth marks kept
    return 0x202                                                     # hair mid
def code_m(face, x, y, z):
    if y >= JAW0: return 0x102
    if face == '+y': return feat_h(pick('top', x, min(max(z - E, 0), D0 - 1)), False, y)
    if face == '-y': return feat_h(pick('front', x, y), False, y)
    cx, cz, a, d = ROW[y]
    th = math.degrees(math.atan2((x + 0.5 - cx) / a, (z + 0.5 - cz) / d))
    if abs(th) <= 55: return feat_h(pick('front', x, y), abs(th) <= 40, y)
    if abs(th) >= 125: return feat_h(pick('back', W - 1 - x, y), False, y)
    return feat_h(side_pick(z, y), False, y)
CODE = code_of if SHADE_MODE == 'drawn' else code_m
# lattice -> Blender: X = x - 15, Y = -(z - 12) (face toward -Y), Z = 31 - row
PIV = sum(r[1] for y, r in ROW.items() if PIV0 <= y <= 22) / len([1 for y in ROW if PIV0 <= y <= 22])   # spin round the skull centre. M04-DESIGNED: skull rows 3..22
def P3(x, y, z): return (x - W / 2, -(z - PIV), H - y)
# quad corners per outward direction (voxel at x..x+1, row y..y+1 (down), z..z+1)
Q = {'+z': [(0, 1, 1), (1, 1, 1), (1, 0, 1), (0, 0, 1)], '-z': [(1, 1, 0), (0, 1, 0), (0, 0, 0), (1, 0, 0)],
     '-x': [(0, 1, 0), (0, 1, 1), (0, 0, 1), (0, 0, 0)], '+x': [(1, 1, 1), (1, 1, 0), (1, 0, 0), (1, 0, 1)],
     '+y': [(0, 0, 1), (1, 0, 1), (1, 0, 0), (0, 0, 0)], '-y': [(0, 1, 0), (1, 1, 0), (1, 1, 1), (0, 1, 1)]}
# '+y' here means UP (row smaller); in lattice terms that is dy = -1
NB = {'+z': (0, 0, 1), '-z': (0, 0, -1), '-x': (-1, 0, 0), '+x': (1, 0, 0), '+y': (0, -1, 0), '-y': (0, 1, 0)}
SHADE = {'+y': 1.0, '+z': 1.0, '-z': 1.0, '-x': 1.0, '+x': 1.0, '-y': 0.7}   # bottom faces a step darker; the art is the colour
if SHADE_MODE in ('flat', 'lightdetail'):       # drawn colours split into DETAIL (thin marks + features) and SHADE (big painted areas): light_render.classify_detail
    SURF = {}
    for (x, y, z) in V:
        rep = next((f for f in ('+z', '-x', '+x', '-z') if (x + NB[f][0], y, z + NB[f][2]) not in V), None)
        if rep is None: continue
        cx, cz, a, d = ROW[y]; SURF[(x, y, z)] = (code_of(rep, x, y, z), math.degrees(math.atan2((x + 0.5 - cx) / a, (z + 0.5 - cz) / d)))
    DET = LR.detail_report('head', SURF, lambda c: (c & 255) if c >> 8 in (1, 2) else None, os.path.join(OUTD, 'lost_head.png'))
    print('DETAIL head: detail %d texels, shade %d texels' % (len(DET), len(SURF) - len(DET)))
    LR.debug_picture(os.path.join(OUTD, 'detail_head.png'), SURF, DET, lambda c: tuple(rgb[c >> 8][c & 255] or (255, 0, 255)))
    def code_ld(face, x, y, z):
        cm = code_m(face, x, y, z)
        if face in ('+y', '-y') or cm not in (0x102, 0x202): return cm
        return code_of(face, x, y, z) if (x, y, z) in DET else cm
    CODE = code_ld
verts, faces, cols = [], [], []
fdirs, vlat = [], []
for (x, y, z) in sorted(V):
    for f, (dx, dy, dz) in NB.items():
        if (x + dx, y + dy, z + dz) in V: continue
        i = len(verts)
        for (a, b, c) in Q[f]: verts.append(P3(x + a, y + b, z + c))
        faces.append((i, i + 1, i + 2, i + 3)); fdirs.append((dx, dy, dz)); vlat.extend((x + a, y + b, z + c) for (a, b, c) in Q[f])
        r, g, b, _ = colour(CODE(f, x, y, z)); s = SHADE[f]
        cols.append((r * s, g * s, b * s, 1.0))
if SHADE_MODE in ('light', 'lightdetail'): faces, VN = LR.prep_light_mesh(LR.NormalField(V), LR.mat_from(P3), verts, faces, fdirs, vlat)
bpy.ops.wm.read_factory_settings(use_empty=True)
me = bpy.data.meshes.new('M04_head'); me.from_pydata(verts, [], faces); me.update()
if SHADE_MODE in ('light', 'lightdetail'): LR.set_smooth_normals(me, VN)
ca = me.color_attributes.new('col', 'FLOAT_COLOR', 'CORNER')
for fi, f in enumerate(me.polygons):
    for li in f.loop_indices: ca.data[li].color = cols[fi]
ob = bpy.data.objects.new('M04_head', me); bpy.context.scene.collection.objects.link(ob)
# flat emission material from the vertex colours
mat = bpy.data.materials.new('flat'); mat.use_nodes = True
nt = mat.node_tree; nt.nodes.clear()
vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'col'
em = nt.nodes.new('ShaderNodeEmission'); out = nt.nodes.new('ShaderNodeOutputMaterial')
nt.links.new(vc.outputs['Color'], em.inputs['Color']); nt.links.new(em.outputs['Emission'], out.inputs['Surface'])
me.materials.append(mat)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUTD, 'M04_head.blend' if SHADE_MODE == 'drawn' else 'M04_head_%s.blend' % SHADE_MODE))
print('voxels', len(V), 'faces', len(faces))
