# make_legs.py: a body's shorts + legs + shoes as voxel meshes (--body=M04 default, --out=<dir> default = this folder: legs_art.json in, blends / json / debug pictures out), 1 art pixel = 1 cube. Run: blender -b -P make_legs.py
# Same method as make_head.py: stacks of round horizontal slices (superellipse), colour by hemisphere (front = the drawn front art by column,
# back = the same ladder one step darker + designed bits), top-facing faces one step lighter.
# Coordinates: X = cell_x - 52 (right), Y = -forward (face looks to -Y), Z = -(cell_y + 16) (up). One lattice step = 1 unit. Chain per leg:
#   hip_L (empty) -> thigh_L -> shin_L -> shoe_L, each mesh built round its own joint. shorts hangs off the root. Same for _R.
import bpy, json, os, math, sys
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
def arg(n, d): return next((a.split("=", 1)[1] for a in ARGV if a.startswith("--" + n + "=")), d)
LEN = int(arg("length", "0")); SHADE = arg("shade", "drawn")     # extra art px for the legs (0, 8, 16); drawn | flat | light | lightdetail (see make_head.py / light_render.py)
LITE = SHADE in ("light", "lightdetail")
EXT = round(LEN * 0.55); EXS = LEN - EXT                          # thigh / shin share
TAG = "L%d_%s" % (LEN, SHADE)
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here); import light_render as LR
BODY = arg('body', 'M04'); OUTD = arg('out', here); os.makedirs(OUTD, exist_ok=True)
art = json.load(open(os.path.join(OUTD, 'legs_art.json')))
rgb = {int(g): v for g, v in art['rgb'].items()}
def lin(c): c /= 255.0; return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def colour(code):
    c = rgb[code >> 8][code & 255] or rgb[0][0]
    return (lin(c[0]), lin(c[1]), lin(c[2]), 1.0)
AX, OY = 52, 16                      # M04-DESIGNED (cell geometry, same for all bodies): body axis (cell x) and the frame's y margin
# ---------- the drawn parts: cores (silhouette ink stripped) and the composite front ----------
def core_of(p):
    w, h, a = p['w'], p['h'], p['a']; o = [False] * (w * h); st = []
    def empty(x, y): return x < 0 or y < 0 or x >= w or y >= h or a[y * w + x] < 0
    for y in range(h):
        for x in range(w):
            if a[y * w + x] == 0 and (empty(x - 1, y) or empty(x + 1, y) or empty(x, y - 1) or empty(x, y + 1)): o[y * w + x] = True; st.append((x, y))
    while st:
        x, y = st.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            X, Y = x + dx, y + dy
            if 0 <= X < w and 0 <= Y < h and a[Y * w + X] == 0 and not o[Y * w + X]: o[Y * w + X] = True; st.append((X, Y))
    return {(p['x0'] + x, p['y0'] + y): a[y * w + x] for y in range(h) for x in range(w) if a[y * w + x] >= 0 and not o[y * w + x]}
CORE = {k: core_of(v) for k, v in art['parts'].items()}
COMP = {}
for k in ('thighL', 'thighR', 'shinL', 'shinR', 'shoeL', 'shoeR', 'shorts'): COMP.update(CORE[k])   # draw order of lifter3d: thigh, shin, shoe, shorts
def ext(k, y):
    xs = [x for (x, yy) in CORE[k] if yy == y]
    return (min(xs), max(xs) + 1) if xs else None
def pick(x, y):
    for dy in (0, -1, 1, -2, 2, -3, 3):
        for dx in range(60):
            for xx in (x - dx, x + dx):
                if (xx, y + dy) in COMP: return COMP[(xx, y + dy)]
    return 256 + 2
# tone ladders, dark -> light
LADS = [[0x06, 0x09, 0x0a, 0x10, 0x14], [256, 257, 258, 259, 260], [0x03, 0x05, 0x07, 0x0c, 0x11], [0x0f, 0x19, 0x1a]]
def shift(code, k):
    for L in LADS:
        if code in L: return L[min(len(L) - 1, max(0, L.index(code) + k))]
    return code
lighter = lambda c: shift(c, 1)
def dark(c, k=1): return shift(c, -k)
# ---------- slices ----------
def ell(x0, x1, zb, zf, nF=2.4, nB=2.2, sx=1.0, sz=1.0, g=None):
    """cells (x, z) -> (cx, cz, a, d) of a superellipse slice; x0..x1 columns, zb..zf depth (forward +), shrink sx, sz about the centre"""
    cx, a = (x0 + x1) / 2.0, (x1 - x0) / 2.0 * sx; cz, d = (zb + zf) / 2.0, (zf - zb) / 2.0 * sz
    out = {}
    if a <= 0.3 or d <= 0.3: return out
    for x in range(int(math.floor(cx - a)) - 1, int(math.ceil(cx + a)) + 1):
        for z in range(int(math.floor(cz - d)) - 1, int(math.ceil(cz + d)) + 1):
            v = (z + 0.5 - cz) / d; aa = a * (g((v + 1) / 2) if g else 1.0); u = abs(x + 0.5 - cx) / aa; n = nF if v > 0 else nB
            if u ** n + abs(v) ** n <= 1.0: out[(x, z)] = (cx, cz, a, d)
    return out
def lerp(a, b, t): return a + (b - a) * t
def cap(y, yc, R):   # rows below the joint centre yc shrink like a sphere of radius R; None beyond
    dy = (y + 0.5) - yc
    if dy <= 0: return 1.0
    return None if dy >= R else math.sqrt(1 - (dy / R) ** 2)
def capup(y, yc, R):
    dy = yc - (y + 0.5)
    if dy <= 0: return 1.0
    return None if dy >= R else math.sqrt(1 - (dy / R) ** 2)
KNEE0, ANK0, HIP = 95.5, 107.5, 85.5   # M04-DESIGNED: joint rows of the drawn art (cell y, continuous)
KNEE, ANK = KNEE0, ANK0                # source rows used by the part builders; the lattice joints move by EXT, LEN (KNEE_N, ANK_N)
KNEE_N, ANK_N = KNEE0 + EXT, ANK0 + LEN
# ---------- parts: each returns {y: {(x,z): ctx}} ----------
def shorts_rows():
    rows = {}
    ZB = {68: -9, 69: -10, 70: -10, 71: -11, 72: -11, 73: -12, 74: -12, 75: -13, 76: -13, 77: -13, 78: -13, 79: -12.5, 80: -12, 81: -11.5, 82: -11, 83: -10.5}      # M04-DESIGNED: shorts depth tables, rows 68..83
    ZF = {68: 8, 69: 9, 70: 9.5}      # M04-DESIGNED
    FB = {78: .85, 79: .7, 80: .55, 81: .4, 82: .25, 83: 0}      # M04-DESIGNED
    for y in range(68, 84):
        x0, x1 = ext('shorts', y); cells = {}
        f = FB.get(y, 1.0)
        if f > 0: cells.update(ell(x0, x1, ZB[y], ZF.get(y, 10), 3.0, 2.2, sz=f))
        if y >= 78:
            for s in 'LR':
                e = ext('thigh' + s, 84); t0, t1 = max(e[0], x0), min(e[1], x1)
                for k, c in ell(e[0], e[1], -10.5, 9.5, 2.4, 2.2).items():
                    if t0 <= k[0] < t1 and k not in cells: cells[k] = c
        rows[y] = cells
    return rows
def thigh_rows(s):      # M04-DESIGNED (rows 80..101, depth lerps 9 -> 7.5 / -10 -> -8, 0.93 squash from row 94)
    rows = {}; nm = 'thigh' + s
    for y in range(80, 102):
        if y <= 83: e = ext(nm, 84); k = capup(y, HIP, 6.0)
        elif y <= 96: e = ext(nm, y); k = 1.0
        else: e = ext(nm, 96); k = cap(y, KNEE, 7.0)
        if k is None: continue
        t = min(1.0, max(0, (y - 84) / 11.0)); zf, zb = lerp(9, 7.5, t), lerp(-10, -8, t)
        sz = k * (0.93 if y >= 94 else 1.0)
        rows[y] = ell(e[0], e[1], zb, zf, 2.3, 2.3, sx=k, sz=sz)
    return rows
def shin_rows(s):      # M04-DESIGNED (rows 89..112, depth lerps, calf bulge 2.6)
    rows = {}; nm = 'shin' + s
    for y in range(89, 113):
        if y < 96: e = ext(nm, 93); k = capup(y, KNEE, 7.0)
        elif y <= 106: e = ext(nm, y); k = 1.0
        else: e = ext(nm, 106); k = cap(y, ANK, 6.0)
        if k is None: continue
        t = min(1.0, max(0.0, (y - 95) / 9.0)); zf = lerp(7.5, 6.0, min(1, (y - 95) / 11.0)); zb = lerp(-8, -6.5, min(1, (y - 95) / 11.0)) - 2.6 * math.sin(math.pi * t)
        rows[y] = ell(e[0], e[1], zb, zf, 2.3, 2.3, sx=k, sz=k)
    return rows
ZBS = {107: -6.5, 108: -7.5, 109: -8.5}      # M04-DESIGNED: shoe back / front depth by row (107..115, then -9 / 20.5)
ZFS = {107: 7, 108: 9, 109: 12, 110: 14.5, 111: 16.5, 112: 18, 113: 19, 114: 19.5, 115: 20}      # M04-DESIGNED
def shoe_rows(s):
    rows = {}; nm = 'shoe' + s
    gfn = lambda t: 0.78 + 0.22 * math.sin(math.pi / 2 * min(1.0, t / 0.5))
    for y in range(105, 125):
        e = ext(nm, y)
        if y <= 106: rows[y] = ell(e[0], e[1], -5.5, 5.5, 2.3, 2.3); continue
        zb = ZBS.get(y, -9 if y >= 122 else -8.5); zf = ZFS.get(y, 20.5)
        rows[y] = ell(e[0], e[1], zb, zf, 2.6, 2.4, g=gfn)
    return rows
# ---------- length: add slices in the middle of a segment (rows a..b of the drawn art get repeated), shift the rest ----------
def stretch(rows, a, b, k, shift):
    """{ysrc: cells} -> {Y: (ysrc, cells)}: k extra copies spread over source rows a..b, everything below moves down by the copies above it"""
    out = {}; n = b - a + 1; add = 0
    for y in sorted(rows):
        i = y - a; extra = ((i + 1) * k // n - i * k // n) if 0 <= i < n else 0
        for j in range(1 + extra): out[y + shift + add + j] = (y, rows[y])
        add += extra
    return out
# ---------- colours ----------
def col_shorts(f, x, y, z, c, top):      # M04-DESIGNED (row numbers in the colour functions col_shorts / col_skin / col_shoe / flat_*)
    cx, cz, a, d = c; u = (x + 0.5 - cx) / a; v = (z + 0.5 - cz) / d; b = pick(x, y)
    if top: return lighter(b)
    if v >= 0: return b
    if y <= 70: b = lighter(b)                                   # waistband, a step lighter
    elif y == 71: b = dark(b)                                    # the belt's shadow line
    if v < -0.5: b = dark(b)                                     # one band darker toward the back
    if y >= 79 and v < -0.25: b = dark(b)                        # the seat's shade band
    if abs(x + 0.5 - AX) <= 1.0 and y >= 71 and v < -0.5: b = 0x06   # back seam
    if abs(u) > 0.86 and y >= 69: b = dark(b)                    # side seam on the flank
    return b
def col_skin(part, f, x, y, z, c, top):
    cx, cz, a, d = c; u = (x + 0.5 - cx) / a; v = (z + 0.5 - cz) / d; b = pick(x, y)
    if top: return lighter(b)
    if v >= 0: return b
    if v < -0.5: b = dark(b)                                     # shade toward the back
    if part == 'thigh':
        if y in (84, 85) and v < -0.2: b = 256                   # the shorts' hem shadow
        if y in (94, 95, 96) and v < -0.4: b = 256 if abs(u) < 0.6 else dark(b)   # back of the knee
        if 90 <= y <= 93 and v < -0.4: b = dark(b)               # hamstring shade
    else:
        if y in (96, 97) and v < -0.4: b = dark(b)               # under the knee
        if 98 <= y <= 101 and v < -0.35 and abs(u) < 0.6: b = lighter(b)   # calf light
        if y >= 104 and v < -0.3 and abs(u) < 0.35: b = dark(b)  # achilles
    return b
def col_shoe(f, x, y, z, c, top):
    cx, cz, a, d = c; u = (x + 0.5 - cx) / a; v = (z + 0.5 - cz) / d; b = pick(x, y)
    if y <= 106: return col_skin('shin', f, x, y, z, c, top)
    if top:
        if y == 107 or (y == 108 and z < 8): return 0x11          # collar rim
        if z >= 16: return 0x11 if z < 18 else 0x0c               # toe cap: light spot, then body tone
        if abs(u) < 0.55 and z >= 5: return 0x11 if z % 2 == 0 else 0x0c   # laces
        return 0x07 if abs(u) >= 0.55 else 0x0c
    if v >= 0 or y >= 122: return b
    if v < -0.5: b = dark(b)
    if v < -0.8 and abs(u) < 0.3 and 108 <= y <= 113: b = 0x0c   # heel tab
    if 113 <= y <= 114 and abs(u) > 0.8 and v > -0.6: b = lighter(b)   # trim stripe on the heel half of the flank
    return b
# flat mode: one mid tone per material, only the feature lines stay (waistband, belt line, seams, shorts/skin and skin/shoe lines, sole stripe, heel tab)
def flat_shorts(f, x, y, z, c, top):
    cx, cz, a, d = c; u = (x + 0.5 - cx) / a; v = (z + 0.5 - cz) / d
    if y <= 70: return 0x10                                      # waistband
    if y == 71: return 0x09                                      # belt line
    if y >= 83: return 0x06                                      # hem line where shorts meet skin
    if abs(x + 0.5 - AX) <= 1.0 and v < -0.5: return 0x06        # back seam
    if abs(u) > 0.86: return 0x09                                # side seam
    return 0x0a
def flat_skin(part, f, x, y, z, c, top):
    if part == 'thigh' and y == 84: return 256                   # line under the shorts
    if part == 'shin' and y == 106: return 256                   # line where skin meets the shoe
    return 258
def flat_shoe(f, x, y, z, c, top):
    cx, cz, a, d = c; u = (x + 0.5 - cx) / a; v = (z + 0.5 - cz) / d
    if y <= 106: return flat_skin('shin', f, x, y, z, c, top)
    if y == 107: return 0x03                                     # collar line
    if y >= 122: return 0x03                                     # sole
    if y >= 120: return 0x19                                     # sole stripe
    if v < -0.8 and abs(u) < 0.3 and 108 <= y <= 113: return 0x0c   # heel tab
    return 0x07
# ---------- meshes ----------
Q = {'+z': [(0, 1, 1), (1, 1, 1), (1, 0, 1), (0, 0, 1)], '-z': [(1, 1, 0), (0, 1, 0), (0, 0, 0), (1, 0, 0)],
     '-x': [(0, 1, 0), (0, 1, 1), (0, 0, 1), (0, 0, 0)], '+x': [(1, 1, 1), (1, 1, 0), (1, 0, 0), (1, 0, 1)],
     '+y': [(0, 0, 1), (1, 0, 1), (1, 0, 0), (0, 0, 0)], '-y': [(0, 1, 0), (1, 1, 0), (1, 1, 1), (0, 1, 1)]}
NB = {'+z': (0, 0, 1), '-z': (0, 0, -1), '-x': (-1, 0, 0), '+x': (1, 0, 0), '+y': (0, -1, 0), '-y': (0, 1, 0)}
FSH = {'-y': 0.7} if SHADE == 'drawn' else {}
def world(x, y, z): return (x - AX, -z, -(y + OY))        # lattice corner -> Blender
JOINT = {}
LD_SURF, LD_DET = {}, set()      # lightdetail: all parts' surface voxels / DETAIL flags, for the debug picture (keys carry the part name)
MIDS = (0x0a, 258, 0x07)         # the flat mid tones of shorts, skin, shoe
def rank(c):
    for L in LADS[:3]:
        if c in L: return L.index(c)
    return None
def make_obj(name, rows, colfn, pivot, drawfn=None):
    V = {(x, y, z): (c, ys) for y, (ys, cs) in rows.items() for (x, z), c in cs.items()}
    verts, faces, cols = [], [], []
    fdirs, vlat = [], []
    DET = set()
    if SHADE in ('flat', 'lightdetail'):       # drawn colours split into DETAIL (thin marks + features) and SHADE: light_render.classify_detail
        SURF = {}
        for (x, y, z), (c, ys) in V.items():
            rep = next((f for f in ('+z', '-x', '+x', '-z') if (x + NB[f][0], y, z + NB[f][2]) not in V), None)
            if rep is None: continue
            cx, cz, a, d = c; SURF[(x, y, z)] = (drawfn(rep, x, ys, z, c, False), math.degrees(math.atan2((x + 0.5 - cx) / a, (z + 0.5 - cz) / d)))
        DET = LR.detail_report(name, SURF, rank, os.path.join(OUTD, 'lost_legs_%s_L%d.png' % (name, LEN)) if name in ('shorts', 'thigh_L', 'shin_L', 'shoe_L') else None)
        print(name, 'DETAIL: detail %d texels, shade %d texels' % (len(DET), len(SURF) - len(DET)))
        for k, v in SURF.items(): LD_SURF[(name,) + k] = v
        LD_DET.update((name,) + k for k in DET)
    for (x, y, z), (c, ys) in sorted(V.items()):
        for f, (dx, dy, dz) in NB.items():
            if (x + dx, y + dy, z + dz) in V: continue
            i = len(verts)
            for (a, b, cc) in Q[f]:
                w = world(x + a, y + b, z + cc); verts.append((w[0] - pivot[0], w[1] - pivot[1], w[2] - pivot[2]))
            faces.append((i, i + 1, i + 2, i + 3)); fdirs.append((dx, dy, dz)); vlat.extend((x + a, y + b, z + cc) for (a, b, cc) in Q[f])
            code = colfn(f, x, ys, z, c, f == '+y')
            if DET and (x, y, z) in DET and f != '+y' and code in MIDS: code = drawfn(f, x, ys, z, c, False)    # DETAIL mark: drawn colour on top of the lit flat tone
            r, g, bl, _ = colour(code); s = FSH.get(f, 1.0)
            cols.append((r * s, g * s, bl * s, 1.0))
    if LITE: faces, VN = LR.prep_light_mesh(LR.NormalField(set(V)), LR.mat_from(world), verts, faces, fdirs, vlat)
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    if LITE: LR.set_smooth_normals(me, VN)
    ca = me.color_attributes.new('col', 'FLOAT_COLOR', 'CORNER')
    for fi, pf in enumerate(me.polygons):
        for li in pf.loop_indices: ca.data[li].color = cols[fi]
    me.materials.append(MAT)
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    print(name, 'voxels', len(V), 'faces', len(faces)); return ob
bpy.ops.wm.read_factory_settings(use_empty=True)
MAT = bpy.data.materials.new('flat'); MAT.use_nodes = True
nt = MAT.node_tree; nt.nodes.clear()
vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'col'
em = nt.nodes.new('ShaderNodeEmission'); out = nt.nodes.new('ShaderNodeOutputMaterial')
nt.links.new(vc.outputs['Color'], em.inputs['Color']); nt.links.new(em.outputs['Emission'], out.inputs['Surface'])
CS, SKIN, CSHOE = (col_shorts, col_skin, col_shoe) if SHADE == 'drawn' else (flat_shorts, flat_skin, flat_shoe)
CSd, SKINd, CSHOEd = col_shorts, col_skin, col_shoe      # the drawn colour functions (DETAIL marks in lightdetail)
root = bpy.data.objects.new('legs', None); bpy.context.scene.collection.objects.link(root)
def Z(y): return -(y + OY)
sh = make_obj('shorts', {y: (y, c) for y, c in shorts_rows().items()}, CS, (0, 0, Z(76.5)), CSd); sh.parent = root; sh.location = (0, 0, Z(76.5))
JOINT['waist'] = [0.0, Z(76.5), 0.0]
for s in 'LR':
    t = [x for (x, yy) in CORE['thigh' + s] if yy == 90]; cxl = (min(t) + max(t) + 1) / 2.0 - AX     # limb centre
    s_ = [x for (x, yy) in CORE['shoe' + s] if yy == 108]; cxs = (min(s_) + max(s_) + 1) / 2.0 - AX
    hip = (cxl, 0, Z(HIP)); knee = (cxl, 0, Z(KNEE_N)); ank = (cxl, 0, Z(ANK_N))
    h = bpy.data.objects.new('hip_' + s, None); bpy.context.scene.collection.objects.link(h); h.parent = root; h.location = hip
    th = make_obj('thigh_' + s, stretch(thigh_rows(s), 85, 93, EXT, 0), lambda *a: SKIN('thigh', *a), hip, lambda *a: SKINd('thigh', *a)); th.parent = h
    sn = make_obj('shin_' + s, stretch(shin_rows(s), 98, 104, EXS, EXT), lambda *a: SKIN('shin', *a), knee, lambda *a: SKINd('shin', *a)); sn.parent = th; sn.location = (knee[0] - hip[0], 0, knee[2] - hip[2])
    so = make_obj('shoe_' + s, stretch(shoe_rows(s), 0, -1, 0, LEN), CSHOE, ank, CSHOEd); so.parent = sn; so.location = (0, 0, ank[2] - knee[2])
    JOINT['hip_' + s] = [hip[0], hip[2], 0.0]; JOINT['knee_' + s] = [knee[0], knee[2], 0.0]; JOINT['ankle_' + s] = [ank[0], ank[2], 0.0]
if SHADE in ('drawn', 'flat'): json.dump({'about': 'shared coords as torso_joints.json: X right, Z up (= -(cell y + 16)), Y toward the back; face looks to -Y. Lists are [X, Z, Y]. X here = cell_x - 52 (the torso uses cell_x - 51.5: add 0.5 to X). Pivots are on the limb centre; hinge = rotation about X: thigh forward = negative X rotation, knee bend = positive X rotation on the shin.',
           'joints': JOINT, 'chain': 'legs(root) > shorts | hip_L > thigh_L > shin_L > shoe_L | hip_R > thigh_R > shin_R > shoe_R',
           'length': LEN, 'shade': SHADE, 'Z_range': [Z(126 + LEN), Z(67)], 'shoe_Y_range': [-21, 10]}, open(os.path.join(OUTD, 'legs_joints_L%d.json' % LEN), 'w'), indent=1)
if LEN == 0 and SHADE == 'drawn': import shutil; shutil.copy(os.path.join(OUTD, 'legs_joints_L0.json'), os.path.join(OUTD, 'legs_joints.json'))
if SHADE in ('flat', 'lightdetail'):
    print('DETAIL legs L%d: detail %d texels, shade %d texels' % (LEN, len(LD_DET), len(LD_SURF) - len(LD_DET)))
    LR.debug_picture(os.path.join(OUTD, 'detail_legs_L%d.png' % LEN), {k[1:]: v for k, v in LD_SURF.items() if k[0].endswith('L') or k[0] == 'shorts'}, {k[1:] for k in LD_DET if k[0].endswith('L') or k[0] == 'shorts'}, lambda c: tuple(rgb[c >> 8][c & 255] or (255, 0, 255)))
# reference for the render check: composite codes
import numpy as np
x0 = min(k[0] for k in COMP); x1 = max(k[0] for k in COMP) + 1; y0 = min(k[1] for k in COMP); y1 = max(k[1] for k in COMP) + 1
ref = np.full((y1 - y0, x1 - x0), -1, np.int32)
for (x, y), c in COMP.items(): ref[y - y0, x - x0] = c
np.save(os.path.join(OUTD, '_ref.npy'), ref); json.dump([x0, y0], open(os.path.join(OUTD, '_ref.json'), 'w'))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUTD, 'legs_%s.blend' % TAG))
if LEN == 0 and SHADE == 'drawn': bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUTD, 'legs.blend'), copy=True)
