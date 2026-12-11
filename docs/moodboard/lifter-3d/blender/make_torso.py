# make_torso.py: a body's torso as a voxel mesh (--body=M04 default, --out=<dir> default = this folder: torso_art.json + shorts_cells.json in, blends / json / debug pictures out), 1 art pixel = 1 cube. Run: blender -b -P make_torso.py
# Solid = stack of round horizontal slices (superellipse): width per row from the drawn front silhouette, front/back reach per row designed
# (chest forward, hollow at the waist at the back, shoulders round on top), neck socket cut in at the top. Colour: front +-55 deg = the drawn front,
# side (lit side -X, shaded side +X) and back designed in the same 5-tone ladder; hard switch by angle like make_head.py.
# Shared coordinates (= lifter3d frame): X = frame x - 84 (axis x = 0), Z = -frame y (row top edge), Y = -z (z toward the viewer, axis z = 0). Face looks to -Y.
import bpy, json, os, math
import sys
_a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
SHADE_MODE = next((x.split('=')[1] for x in _a if x.startswith('--shade=')), 'drawn')   # drawn (today's art) | lightdetail (as light, but the drawn thin marks / features stay as DETAIL on top of the lit SHADE areas) | flat (one mid tone per material, feature lines) | light (flat colours + smooth normals; shaded at render time by light_render.py)
assert SHADE_MODE in ('drawn', 'flat', 'light', 'lightdetail')
SPLIT = next((x.split('=')[1] for x in _a if x.startswith('--split=')), None)   # A (one block) | B (chest + belly + hidden neck) | C (chest + fan of belly slabs): writes torso_lightdetail_split<A|B25|C21..>.blend, lightdetail only; no --split = today's outputs untouched
CUTROW = int(next((x.split('=')[1] for x in _a if x.startswith('--cut=')), '25'))   # B / C: last picture row of the chest (the cut is under it): 25 = under the lowest abs row (y 72|73), 21 = under the middle abs row (y 68|69)
assert SPLIT in (None, 'A', 'B', 'C') and (SPLIT is None or SHADE_MODE == 'lightdetail') and 10 <= CUTROW <= 30      # M04: 25 (or 21); the other bodies: skeleton metrics.cut_row
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import light_render as LR
here = os.path.dirname(os.path.abspath(__file__))
BODY = next((x.split('=')[1] for x in _a if x.startswith('--body=')), 'M04'); OUTD = next((x.split('=', 1)[1] for x in _a if x.startswith('--out=')), here); os.makedirs(OUTD, exist_ok=True)
art = json.load(open(os.path.join(OUTD, 'torso_art.json')))
F = art['front']; W, H = F['w'], F['h']
TX0, TY0 = art['boxes']['torso']['x0'], art['boxes']['torso']['y0']     # frame position of picture column 0 / row 0 (58, 47)
CELL0 = TY0 - 16; YOFF = CELL0 - 31      # cell row of picture row 0 (31 on M04); YOFF moves the M04-designed picture rows onto this body's rows
VARIANT = next((x.split('=')[1] for x in _a if x.startswith('--shape=')), 'FLAT')
SHAPE = None      # M04 keeps its designed tables below (byte-identical); every other body: the SHAPE RULE (pilot/shape_rule.py, SHAPE-RULE.md), keyed by body and variant (FLAT / MEDIUM / ROUND)
if BODY != 'M04':
    sys.path.insert(0, os.path.join(here, 'pilot')); import shape_rule as SR; SHAPE = SR.shape(BODY, SR.VARIANTS[VARIANT]); CUTROW = SHAPE['skel']['cut_row']      # the cut row comes from the skeleton
rgb = {int(g): v for g, v in art['rgb'].items()}
def lin(c): c /= 255.0; return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def colour(code):
    c = rgb[code >> 8][code & 255] or rgb[code >> 8][2]
    return (lin(c[0]), lin(c[1]), lin(c[2]), 1.0)
LAD = [8, 13, 21, 23, 24]          # M04-DESIGNED (the palette columns of M04's vest): tone ladder of the torso cloth, dark -> light (group 0 columns)
def tone(i): return LAD[max(0, min(len(LAD) - 1, i))]
def shift(code, d):
    return tone(LAD.index(code) + d) if code in LAD else code
core = [F['a'][i] >= 0 and not F['o'][i] for i in range(W * H)]
if BODY != 'M04': core = [core[y * W + x] and core[y * W + W - 1 - x] for y in range(H) for x in range(W)]      # round 2 (R9): left = mirror of right: a drawn pixel without its mirror pixel (the art's top row is 2 px asymmetric on the fat bodies) is left out; M04 untouched
def runs(y):
    r, x = [], 0
    while x < W:
        if core[y * W + x]:
            x0 = x
            while x < W and core[y * W + x]: x += 1
            r.append((x0, x))
        else: x += 1
    return r
# M04-DESIGNED (the depth profile, picture rows 1..36): reach of the body in front of / behind the turning axis (px) per picture row: chest pushed forward, hollow at the back at the waist
KEY = [(1, 2, 2), (2, 7, 7), (3, 11, 10), (5, 13, 10), (8, 14, 10), (12, 14.5, 10.5), (16, 15, 12), (22, 14.5, 12), (26, 12, 11), (30, 10.5, 8.5), (33, 10.5, 8.5), (36, 10.5, 9.5)]
def reach(y):
    if SHAPE:      # the rule, by cell row (rows above the first are the 2 px collar knob)
        c = y + CELL0
        if c < 32: return 2, 2
        t = SHAPE['torso'][min(c, 68)]; return t[0], t[1]
    for (y0, f0, b0), (y1, f1, b1) in zip(KEY, KEY[1:]):
        if y0 <= y <= y1: t = (y - y0) / float(y1 - y0); return f0 + (f1 - f0) * t, b0 + (b1 - b0) * t
    return KEY[0][1:] if y < KEY[0][0] else KEY[-1][1:]
NF, NB_ = 2.8, 2.2                 # superellipse exponents (M04); the rule: front 2.8 - 0.4 fat/4, back 2.2, flanks (cell rows 55..74) 2.2 + 0.5 fat/4
if SHAPE: NF = SHAPE['exp']['torso_front']
def NBR(y): return SHAPE['exp']['flank_back_rows_55_74'] if SHAPE and 55 <= y + CELL0 <= 74 else NB_
CXP = W / 2.0                       # picture centre (x = 26, the axis)
NECK_ROWS, NECK_R, NECK_Z = (3, 5), 7.5, -0.5       # socket: rows 3..5, radius, centre z (a little behind the axis). The rule: rows = the skeleton's neck row and the 2 below, radius NECKW / 2
if SHAPE: _n = -SHAPE['skel']['joints']['neck'][2] - CELL0; NECK_ROWS = (_n, _n + 2); NECK_R = SHAPE['neck']['socket_R']
ZW = (-20, 20)      # depth window
if SHAPE: ZW = (-int(math.ceil(max(t[1] for t in SHAPE['torso'].values()))) - 2, int(math.ceil(max(t[0] for t in SHAPE['torso'].values()))) + 2)
V = {}                              # (x, y, z) -> (cx, cz, a, d)
for y in range(H):
    for (x0, x1) in runs(y):
        zf, zb = reach(y)
        cx, a = (x0 + x1) / 2.0, (x1 - x0) / 2.0
        if SHAPE:      # rule: a run in cell rows 32..33 that does not cross the axis = a shoulder top: cap 7
            if y + CELL0 in (32, 33) and (x1 <= CXP or x0 >= CXP): zf, zb = min(zf, 7), min(zb, 7)
        else:
            if x1 - x0 <= 12 and y <= 2: zf, zb = min(zf, 7), min(zb, 7)       # M04: shoulder tops / knob: smaller caps
            if y == 1: zf = zb = 2
        cz, d = (zf - zb) / 2.0, (zf + zb) / 2.0
        for x in range(x0, x1):
            for z in range(ZW[0], ZW[1]):      # the depth window: M04 -20..20, the rule: wide enough for the deepest reach
                u, v = abs(x + 0.5 - cx) / a, (z + 0.5 - cz) / d
                n = NF if v > 0 else NBR(y)
                if u ** n + abs(v) ** n > 1.0: continue
                if NECK_ROWS[0] <= y <= NECK_ROWS[1] and (x + 0.5 - CXP) ** 2 + (z + 0.5 - NECK_Z) ** 2 <= NECK_R ** 2: continue
                V[(x, y, z)] = (cx, cz, a, d)
def pick(x, y):   # inner colour of the drawn front at (x, y): nearest core texel on the row, then rows around
    for dy in (0, -1, 1, -2, 2, -3, 3):
        yy = min(max(y + dy, 0), H - 1)
        for dx in range(W):
            for xx in (x - dx, x + dx):
                if 0 <= xx < W and F['inner'][yy * W + xx] >= 0: return F['inner'][yy * W + xx]
    return 21
def base_dark(s, y):      # M04-DESIGNED (all rows of base_dark / base_lit / back_code: hand-painted side and back colours): shaded side (+X): s = 0 at the front edge of the side, 1 at the back
    if y <= 4: return 21
    if y <= 12: return 13 if s < 0.8 else 8
    if y == 13: return 8 if s < 0.6 else 13
    if y <= 35: return 13 if s < 0.42 else 8
    return 13
def base_lit(s, y):       # lit side (-X)
    if y <= 4: return 24 if s < 0.6 else 23
    if y <= 12: return 23 if s < 0.45 else (21 if s < 0.85 else 13)
    if y == 13: return 13 if s < 0.6 else 21
    if y in (17, 18) and s < 0.3: return 13                       # pec underside, like the drawn line
    if y <= 24: return 23 if s < 0.3 else (21 if s < 0.62 - 0.01 * (y - 18) else 13)
    return 21 if s < 0.5 else 13
def side_code(th, y, z):
    s = (abs(th) - 55) / 70.0
    return base_lit(s, y) if th < 0 else base_dark(s, y)
def back_code(x, y, cx, a):
    u = (x + 0.5 - cx) / a; off = x + 0.5 - cx
    c = 21 if u < -0.35 else 13                                   # lit from the -X side
    if y <= 4: c = 23 if u < 0.4 else 21                          # shoulder tops
    elif y <= 7 and abs(u) < 0.5: c = shift(c, 1)                 # traps
    if u > 0.8 and y > 4: c = shift(c, -1)
    for sgn in (-1, 1):                                           # shoulder blades: lighter lobes, dark under edge
        bx, by = sgn * 11.5 * (W / 52.0), 12.0; q = (off - bx) / 6.5, (y + 0.5 - by) / 5.5
        if q[0] ** 2 + q[1] ** 2 <= 1.0 and y <= 16: c = shift(c, 1)
        if 15 <= y <= 17 and abs(off - bx) <= 6: c = shift(c, -1) if y >= 16 else c
    if 18 <= y <= 31 and abs(u) > 0.62: c = shift(c, -1)          # lats edge
    if 6 <= y <= 34 and abs(off) <= 1.0: c = shift(c, -1)         # spine groove, 2 px wide
    if y >= 35: c = shift(c, -1) if y == 35 else 13
    return c
PIV = 0.0
def code_of(face, x, y, z):
    cx, cz, a, d = V[(x, y, z)]
    if face == '+y':
        return shift(pick(x, y), 1)
    if face == '-y': return pick(x, y)
    th = math.degrees(math.atan2((x + 0.5 - cx) / a, (z + 0.5 - cz) / d))
    if abs(th) <= 55 or (face == '+z' and abs(th) < 125): return pick(x, y)      # the flat front of a wide slice is front art, whatever its slice angle
    if abs(th) >= 125: return back_code(x, y + YOFF, cx, a)
    return side_code(th, y + YOFF, z)
def code_m(face, x, y, z):   # flat / light modes: the cloth in ONE mid tone (21); features as drawn: ink, skin at the neck, the vest edge lines (8) on the chest / shoulder tops
    if face in ('+y', '-y'): return 21
    cx, cz, a, d = V[(x, y, z)]
    th = math.degrees(math.atan2((x + 0.5 - cx) / a, (z + 0.5 - cz) / d))
    if abs(th) <= 55 or (face == '+z' and abs(th) < 125):
        c = pick(x, y)
        return c if (c in (0, 256) or (c == 8 and y <= 13)) else 21
    return 21
CODE = code_of if SHADE_MODE == 'drawn' else code_m
def P3(x, y, z): return (x + TX0 - 84, -z, -(y + TY0))
Q = {'+z': [(0, 1, 1), (1, 1, 1), (1, 0, 1), (0, 0, 1)], '-z': [(1, 1, 0), (0, 1, 0), (0, 0, 0), (1, 0, 0)],
     '-x': [(0, 1, 0), (0, 1, 1), (0, 0, 1), (0, 0, 0)], '+x': [(1, 1, 1), (1, 1, 0), (1, 0, 0), (1, 0, 1)],
     '+y': [(0, 0, 1), (1, 0, 1), (1, 0, 0), (0, 0, 0)], '-y': [(0, 1, 0), (1, 1, 0), (1, 1, 1), (0, 1, 1)]}
NB = {'+z': (0, 0, 1), '-z': (0, 0, -1), '-x': (-1, 0, 0), '+x': (1, 0, 0), '+y': (0, -1, 0), '-y': (0, 1, 0)}
SHADE = {'+y': 1.0, '+z': 1.0, '-z': 1.0, '-x': 1.0, '+x': 1.0, '-y': 0.7}
if SHADE_MODE in ('flat', 'lightdetail'):       # drawn colours split into DETAIL (thin marks + features) and SHADE (big painted areas): light_render.classify_detail
    SURF = {}
    for (x, y, z) in V:
        rep = next((f for f in ('+z', '-x', '+x', '-z') if (x + NB[f][0], y, z + NB[f][2]) not in V), None)
        if rep is None: continue
        cx, cz, a, d = V[(x, y, z)]; SURF[(x, y, z)] = (code_of(rep, x, y, z), math.degrees(math.atan2((x + 0.5 - cx) / a, (z + 0.5 - cz) / d)))
    DET = LR.detail_report('torso', SURF, lambda c: LAD.index(c) if c in LAD else None, os.path.join(OUTD, 'lost_torso.png'))
    print('DETAIL torso: detail %d texels, shade %d texels' % (len(DET), len(SURF) - len(DET)))
    LR.debug_picture(os.path.join(OUTD, 'detail_torso.png'), SURF, DET, lambda c: tuple(rgb[c >> 8][c & 255] or (255, 0, 255)))
    def code_ld(face, x, y, z):
        cm = code_m(face, x, y, z)
        if face in ('+y', '-y') or cm != 21: return cm
        return code_of(face, x, y, z) if (x, y, z) in DET else cm
    CODE = code_ld
verts, faces, cols = [], [], []
fdirs, vlat, frow = [], [], []
for (x, y, z) in sorted(V):
    for f, (dx, dy, dz) in NB.items():
        if (x + dx, y + dy, z + dz) in V: continue
        i = len(verts)
        for (a, b, c) in Q[f]: verts.append(P3(x + a, y + b, z + c))
        faces.append((i, i + 1, i + 2, i + 3)); fdirs.append((dx, dy, dz)); frow.append(y); vlat.extend((x + a, y + b, z + c) for (a, b, c) in Q[f])
        r, g, b, _ = colour(CODE(f, x, y, z)); s = SHADE[f]
        cols.append((r * s, g * s, b * s, 1.0))
if SHADE_MODE in ('light', 'lightdetail'): faces, VN = LR.prep_light_mesh(LR.NormalField(V), LR.mat_from(P3), verts, faces, fdirs, vlat)
if SPLIT:   # ---- torso split (ANSWERS-TORSO.md): normals + DETAIL split were computed on the WHOLE torso above, now the same faces are dealt out to blocks ----
    M3 = LR.mat_from(P3); MID = colour(21); sjson = {}
    ROW = {}
    for (x, y, z) in V: ROW.setdefault(y, set()).add((x, z))
    MAXY = max(ROW)
    def erode(S): return {(x, z) for (x, z) in S if (x - 1, z) in S and (x + 1, z) in S and (x, z - 1) in S and (x, z + 1) in S}
    class ClampField:      # the normal of a neighbouring row: the hidden neck copies the tube it grows from
        def __init__(s, f, lo=None, hi=None): s.f, s.lo, s.hi = f, lo, hi
        def at(s, p):
            y = p[1]
            if s.lo is not None: y = max(y, s.lo)
            if s.hi is not None: y = min(y, s.hi)
            return s.f.at((p[0], y, p[2]))
    class NoField:
        def at(s, p): return None
    FIELD = LR.NormalField(V)
    def extra(items, field_of):    # items: [(x, y, z, face)] -> (verts, faces, VN, cols); caps and necks: mid cloth, no marks
        vs, fs, vn_all, fl = [], [], [], []
        for fi, (x, y, z, f) in enumerate(items):
            v4 = [P3(x + a, y + b, z + c) for (a, b, c) in Q[f]]; l4 = [(x + a, y + b, z + c) for (a, b, c) in Q[f]]
            sub, vn = LR.prep_light_mesh(field_of(f), M3, v4, [(0, 1, 2, 3)], [NB[f]], l4)
            vs.extend(v4); vn_all.extend(vn); fs.append(tuple(4 * fi + k for k in sub[0]))
        return vs, fs, vn_all, [MID] * len(fs)
    def exposed(S, skip):
        return [(x, y, z, f) for (x, y, z) in sorted(S) for f, (dx, dy, dz) in NB.items() if (x + dx, y + dy, z + dz) not in S and not skip((x, y, z), f)]
    def neck_up(src, y0, y1):           # rows y0..y1 above row src: the src row's shape, 1 px in, and 1 px inside the rows it hides in
        E = erode(ROW[src]); return {(x, y, z) for y in range(y0, y1 + 1) for (x, z) in E & erode(ROW[y])}
    SHC = set(map(tuple, json.load(open(os.path.join(OUTD, 'shorts_cells.json')))))     # the shorts' cells (dump_shorts.py), world cells (floor X, Y, Z)
    def in_shorts(x, y, z):             # torso voxel (x, y, z) -> world cell: X = x - 26, Y = -z - 1, Z = -y - TY0 - 1; 1 px inside the shorts (4 neighbours across the row)
        c = (x + TX0 - 84, -z - 1, -y - TY0 - 1)
        return all((c[0] + dx, c[1] + dy, c[2]) in SHC for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)))
    def neck_down(src, y0, y1):         # rows y0..y1 below row src: its shape 1 px in, and 1 px inside the shorts it hides in
        E = erode(ROW[src]); return {(x, y, z) for y in range(y0, y1 + 1) for (x, z) in E if in_shorts(x, y, z)}
    def nk(S, lo, hi, join):            # a neck: the face lying on the block it grows from is left out; lateral normals copy the source tube
        lat = ClampField(FIELD, lo, hi)
        return extra(exposed(S, lambda v, f: f == join[0] and v[1] == join[1]), lambda f: NoField() if f in ('+y', '-y') else lat)
    def caps(ra, rb, f):                # faces of voxels in row ra that face row rb (inside the whole torso, so not in the original mesh)
        return [(x, ra, z, f) for (x, z) in sorted(ROW[ra] & ROW[rb])]
    plain = lambda f: NoField()
    def ex(items): return extra(items, plain)
    def piece(name, rows, extras):
        keep = [fi for fi in range(len(faces)) if rows[0] <= frow[fi] <= rows[1]]
        vs, fs, vn, cs = [], [], [], []
        for fi in keep:
            i = len(vs); vs.extend(verts[4 * fi:4 * fi + 4]); vn.extend(VN[4 * fi:4 * fi + 4]); cs.append(cols[fi]); fs.append(tuple(i + (k - 4 * fi) for k in faces[fi]))
        for (ev, ef, evn, ec) in extras:
            i = len(vs); vs.extend(ev); vn.extend(evn); cs.extend(ec); fs.extend(tuple(i + k for k in f) for f in ef)
        return (name, vs, fs, vn, cs)
    PIECES = []; PIV_Z = lambda row: -(TY0 + row)         # pivot plane = top edge of picture row `row` (Z = -frame y)
    sjson['slabs'] = []
    if SPLIT == 'A':
        PIECES.append(piece('torso_whole', (0, 99), []))
    else:
        c = CUTROW      # the cut row (M04 25 = under the lowest abs row, 21 = under the middle one; the rule: skeleton metrics.cut_row)
        NUP, NDN = 7, 5      # hidden neck rows above the cut / below the belly (M04); the rule (SHAPE-RULE 5.1): ceil(max((B - 3) 0.70, (F + 3) 0.27, half width 0.27)) + 1 up; max(5, ceil((B - 3) 0.466) + 1) down
        if SHAPE:
            _t = SHAPE['torso'][min(c + CELL0, 68)]; NUP = int(math.ceil(max((_t[1] - 3) * 0.70, (_t[0] + 3) * 0.27, _t[2] / 2.0 * 0.27))) + 1
            _t = SHAPE['torso'][68]; NDN = max(5, int(math.ceil((_t[1] - 3) * 0.466)) + 1)
        PIECES.append(piece('torso_chest', (0, c), [ex(caps(c, c + 1, '-y'))]))
        if SPLIT == 'B':
            PIECES.append(piece('torso_belly', (c + 1, 99), [ex(caps(c + 1, c, '+y')), nk(neck_up(c + 1, c - NUP + 1, c), c + 1.5, None, ('-y', c)), nk(neck_down(MAXY, MAXY + 1, MAXY + NDN), None, MAXY + 0.5, ('+y', MAXY + 1))]))
        else:
            n = 4 if c == 25 else 6; nr = MAXY + 1 - (c + 1)
            starts = [c + 1 + int(round(i * nr / float(n))) for i in range(n)] + [MAXY + 1]          # from the top: slab i = rows starts[i] .. starts[i+1] - 1
            for i in range(n):
                a, b = starts[i], starts[i + 1]; k = n - 1 - i; E = [ex(caps(a, a - 1, '+y'))]
                if b <= MAXY: E.append(ex(caps(b - 1, b, '-y')))
                E.append(nk(neck_up(a, a - (7 if i == 0 else 3), a - 1), a + 0.5, None, ('-y', a - 1)))
                if i == n - 1: E.append(nk(neck_down(MAXY, MAXY + 1, MAXY + 5), None, MAXY + 0.5, ('+y', MAXY + 1)))
                PIECES.append(piece('torso_slab%d' % k, (a, b - 1), E))
                sjson['slabs'].append({'name': 'torso_slab%d' % k, 'rows': [a, b - 1], 'pivot_z': PIV_Z(b) if k >= 1 else None})
        sjson['chest_pivot_z'] = PIV_Z(c + 1); sjson['cut_row'] = c
    sjson['belt_pivot_z'] = -83.5; sjson['spine_y'] = 3.0; sjson['kind'] = SPLIT      # M04-DESIGNED: belt pivot Z -83.5 (frame row 83.5 = under the lowest abs row), spine axis Y 3.0
    sjson['limits'] = {'chest': {'fwd': 35, 'back': 15, 'side': 15, 'twist': 25}, 'belt': {'fwd': 25, 'back': 10, 'side': 12, 'twist': 10}}
    KEY = SPLIT + ('' if SPLIT == 'A' else str(CUTROW))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = bpy.data.materials.new('flat'); mat.use_nodes = True
    nt = mat.node_tree; nt.nodes.clear()
    vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'col'
    em = nt.nodes.new('ShaderNodeEmission'); out = nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(vc.outputs['Color'], em.inputs['Color']); nt.links.new(em.outputs['Emission'], out.inputs['Surface'])
    for (name, vs, fs, vn, cs) in PIECES:
        me = bpy.data.meshes.new(name); me.from_pydata(vs, [], fs); me.update(); LR.set_smooth_normals(me, vn)
        ca = me.color_attributes.new('col', 'FLOAT_COLOR', 'CORNER')
        for fi, f in enumerate(me.polygons):
            for li in f.loop_indices: ca.data[li].color = cs[fi]
        ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); me.materials.append(mat)
        print('piece', name, 'faces', len(fs))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUTD, 'torso_lightdetail_split%s.blend' % KEY))
    json.dump(sjson, open(os.path.join(OUTD, 'torso_split_%s.json' % KEY), 'w'), indent=1)
    sys.exit(0)
bpy.ops.wm.read_factory_settings(use_empty=True)
me = bpy.data.meshes.new('M04_torso'); me.from_pydata(verts, [], faces); me.update()
if SHADE_MODE in ('light', 'lightdetail'): LR.set_smooth_normals(me, VN)
ca = me.color_attributes.new('col', 'FLOAT_COLOR', 'CORNER')
for fi, f in enumerate(me.polygons):
    for li in f.loop_indices: ca.data[li].color = cols[fi]
ob = bpy.data.objects.new('M04_torso', me); bpy.context.scene.collection.objects.link(ob)
mat = bpy.data.materials.new('flat'); mat.use_nodes = True
nt = mat.node_tree; nt.nodes.clear()
vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'col'
em = nt.nodes.new('ShaderNodeEmission'); out = nt.nodes.new('ShaderNodeOutputMaterial')
nt.links.new(vc.outputs['Color'], em.inputs['Color']); nt.links.new(em.outputs['Emission'], out.inputs['Surface'])
me.materials.append(mat)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUTD, 'torso.blend' if SHADE_MODE == 'drawn' else 'torso_%s.blend' % SHADE_MODE))
# joints in the shared coordinates (X = frame x - 84 at the voxel edge convention, Z = -frame y, Y = -z). Pivots in lifter3d are pixel-centre values: +0.5.
pv = art['pivots']; sh = lambda k, dz=0.0: [round(pv[k][0] + 0.5 - 84, 2), round(-(pv[k][1] + 0.5), 2), round(dz, 2)]   # [X, Z, Y]
J = {'about': 'shared coords: X right, Z up (= -frame y), Y toward the back (= -z); the face looks to -Y. Lists are [X, Z, Y]. Torso picture col 0 / row 0 = frame (%d, %d).' % (TX0, TY0),
     'neck_base': [0.0, -(TY0 + NECK_ROWS[0]), round(-NECK_Z, 2)], 'neck_socket': {'radius': NECK_R, 'rows_frame_y': [TY0 + NECK_ROWS[0], TY0 + NECK_ROWS[1] + 1], 'centre_Y': round(-NECK_Z, 2)},
     'shoulder_L': sh('upperL'), 'shoulder_R': sh('upperR'), 'hip_L': sh('thighL'), 'hip_R': sh('thighR'), 'waist_pivot': sh('torso'),
     'torso_Z_range': [-(TY0 + H), -TY0], 'torso_X_range': [TX0 - 84, TX0 + W - 84]}
if SHADE_MODE == 'drawn': json.dump(J, open(os.path.join(OUTD, 'torso_joints.json'), 'w'), indent=1)
print('voxels', len(V), 'faces', len(faces), 'Y range', min(v[1] for v in verts), max(v[1] for v in verts))
