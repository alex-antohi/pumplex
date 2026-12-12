# make_legs2.py: LEG LOOK variants B / C / D (A = today's lifter_base2.blend, not rebuilt). Default writes ONLY into legs2/; --out=<dir> --body=<key> (default M04) = a pilot body: legs_art.json is read from <dir> and the files are written there.
# Run: blender -b -P legs2/make_legs2.py -- --variant=B|C|D
# Same method as make_legs.py (voxel stacks of superellipse slices, lightdetail colours: flat tones + DETAIL marks from the drawn front art), but the leg shape is driven by
# per-row tables instead of the drawn silhouette: inner side tapers (gap), knee bump / hollow, calf bulge, narrow ankle, two separate narrower shoes.
#   B = gap, hips unchanged (10.5)   C = B with the legs 2 px further apart per side (hips 12.5, shorts hem 2 px wider)   D = B with thighs / calves about 15 % thinner
# Frame: X = cell x - 52, Z = -(cell y + 16) (+16 lift when assembled), Y = -z (face looks to -Y). 1 lattice step = 1 unit = 1 art px. Chain: hip_X > thigh_X > shin_X > shoe_X (+ shorts).
import bpy, json, os, math, sys
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
def arg(n, d): return next((a.split("=", 1)[1] for a in ARGV if a.startswith("--" + n + "=")), d)
VAR = arg("variant", "B"); assert VAR in ("B", "C", "D")
LEN = 16; EXT = round(LEN * 0.55); EXS = LEN - EXT      # M04-DESIGNED: the owner's leg length choice L16 and its 55/45 thigh/shin split
SHIFT = 2.0 if VAR == 'C' else 0.0                  # M04-DESIGNED (owner choice C, hips +-12.5): legs this much further apart per side
THIN = VAR == 'D'
here_out = os.path.dirname(os.path.abspath(__file__)); here = os.path.dirname(here_out)
BODY = arg('body', 'M04'); OUTD = arg('out', None); ART_DIR = OUTD or here
if OUTD: os.makedirs(OUTD, exist_ok=True); here_out = OUTD
sys.path.insert(0, here); import light_render as LR
art = json.load(open(os.path.join(ART_DIR, 'legs_art.json')))
SHAPE = None; SHOE = arg('shoe', None)      # M04 keeps its designed tables below (identical); every other body: the SHAPE RULE (pilot/shape_rule.py), --shape=FLAT|MEDIUM|ROUND, --shoe=<length scale> (default: the rule's 0.5 + 0.5 x drawn shoe width / 26)
if BODY != 'M04':
    sys.path.insert(0, os.path.join(here, 'pilot')); import shape_rule as SR; SHAPE = SR.shape(BODY, SR.VARIANTS[arg('shape', 'FLAT')])
if SHAPE: QL_SHAPE = (SR.BODIES[BODY][2] / 4.0) * (1 - SR.BODIES[BODY][1] / 4.0) >= 0.25
rgb = {int(g): v for g, v in art['rgb'].items()}
def lin(c): c /= 255.0; return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def colour(code):
    c = rgb[code >> 8][code & 255] or rgb[0][0]
    return (lin(c[0]), lin(c[1]), lin(c[2]), 1.0)
AX, OY = 52, 16      # cell geometry (same for all bodies)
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
for k in ('thighL', 'thighR', 'shinL', 'shinR', 'shoeL', 'shoeR', 'shorts'): COMP.update(CORE[k])
def ext(k, y):
    xs = [x for (x, yy) in CORE[k] if yy == y]
    return (min(xs), max(xs) + 1) if xs else None
def ext_c(k, y):
    ys = [yy for (x, yy) in CORE[k]]; return ext(k, min(max(y, min(ys)), max(ys)))
QL_ON = QL_SHAPE if SHAPE else True      # round 3 L3: the quad-edge line (the tone drop at art rows 91-92) is drawn at strength muscle x (1 - fat); under 0.25 those rows take the tones of the row above. M04: always
def pick(x, y):
    if not QL_ON and y in (91, 92): y = 90
    for dy in (0, -1, 1, -2, 2, -3, 3):
        for dx in range(60):
            for xx in (x - dx, x + dx):
                if (xx, y + dy) in COMP: return COMP[(xx, y + dy)]
    return 256 + 2
LADS = [[0x06, 0x09, 0x0a, 0x10, 0x14], [256, 257, 258, 259, 260], [0x03, 0x05, 0x07, 0x0c, 0x11], [0x0f, 0x19, 0x1a]]
def shift(code, k):
    for L in LADS:
        if code in L: return L[min(len(L) - 1, max(0, L.index(code) + k))]
    return code
lighter = lambda c: shift(c, 1)
def dark(c, k=1): return shift(c, -k)
def ell(x0, x1, zb, zf, nF=2.4, nB=2.2, sx=1.0, sz=1.0, g=None):
    cx, a = (x0 + x1) / 2.0, (x1 - x0) / 2.0 * sx; cz, d = (zb + zf) / 2.0, (zf - zb) / 2.0 * sz
    out = {}
    if a <= 0.3 or d <= 0.3: return out
    for x in range(int(math.floor(cx - a)) - 1, int(math.ceil(cx + a)) + 1):
        for z in range(int(math.floor(cz - d)) - 1, int(math.ceil(cz + d)) + 1):
            v = (z + 0.5 - cz) / d; aa = a * (g((v + 1) / 2) if g else 1.0); u = abs(x + 0.5 - cx) / aa; n = nF if v > 0 else nB
            if u ** n + abs(v) ** n <= 1.0: out[(x, z)] = (cx, cz, a, d)
    return out
def lerp(a, b, t): return a + (b - a) * t
def cap(y, yc, R):
    dy = (y + 0.5) - yc
    if dy <= 0: return 1.0
    return None if dy >= R else math.sqrt(1 - (dy / R) ** 2)
def capup(y, yc, R):
    dy = yc - (y + 0.5)
    if dy <= 0: return 1.0
    return None if dy >= R else math.sqrt(1 - (dy / R) ** 2)
def tab(y, pts):
    if y <= pts[0][0]: return pts[0][1]
    for (y0, v0), (y1, v1) in zip(pts, pts[1:]):
        if y <= y1: return lerp(v0, v1, (y - y0) / float(y1 - y0))
    return pts[-1][1]
KNEE0, ANK0, HIP = 95.5, 107.5, 85.5      # M04-DESIGNED: joint rows of M04's art
KNEE_N, ANK_N = KNEE0 + EXT, ANK0 + LEN        # 104.5, 123.5
# ---------- M04-DESIGNED: ALL the per-row shape tables below (T_THIGH, T_SHIN, F_THIGH, F_SHIN, SHOE_O, SHOE_G, shorts ZB / ZF / FB, row ranges 80..112 / 97..128 / 105..125 / 68..83, the toe Z 141.0 and the toe Y -20.5, the colour functions' row numbers): the leg look chosen by the owner for M04; a fat / muscle rule replaces them ----------
# ---------- shape tables (final lattice rows y; distances in px from the body axis, L leg; depth z: forward +) ----------
# O = outer edge, G = inner edge (negative = past the axis, i.e. the legs overlap, as today: -1)
T_THIGH = dict(
    O=[(80, 22), (96, 21.8), (104, 21.2), (112, 21)],
    G=[(80, -1), (88, -1), (95, 0.1), (104, 1.5), (112, 1.5)],                          # gap opens from mid thigh, 3 px at the knee
    ZB=[(80, -10.5), (91, -10), (97, -9), (101, -8), (104, -7.4), (112, -7.2)],         # glute, hamstring, then the hollow behind the knee
    ZF=[(80, 9), (84, 9), (91, 9.8), (97, 9.2), (101, 8.4), (104, 9.4), (108, 9.0), (112, 8.5)])   # quad, a dip above the knee, the knee cap
T_SHIN = dict(
    O=[(97, 21), (104, 21), (113, 21.3), (118, 20), (123, 18), (129, 18)],
    G=[(97, 1.5), (113, 1.5), (118, 1.7), (123, 2.0), (129, 2.0)],                      # shins 3 px apart, ankles 4
    ZB=[(97, -7.4), (101, -7.2), (104, -7.0), (108, -8.8), (112, -10.4), (115, -10.6), (119, -9.0), (123, -6.4), (129, -5.5)],   # hollow, calf bulge, achilles
    ZF=[(97, 8.4), (101, 8.4), (104, 9.4), (107, 9.0), (109, 8.0), (114, 7.2), (120, 6.4), (123, 6.0), (129, 5.5)])             # knee cap, shin, narrow ankle
F_THIGH = [(80, 1), (86, 1), (92, .86), (100, .85), (108, .9)] if THIN else [(80, 1), (112, 1)]
F_SHIN = [(97, .9), (104, .9), (110, .85), (116, .87), (122, 1)] if THIN else [(97, 1), (129, 1)]
def to_edges(s, O, G):
    O += SHIFT; G += SHIFT
    return (AX - O, AX - G) if s == 'L' else (AX + G, AX + O)
def src_rows():
    th = {Y: v[0] for Y, v in stretch({y: y for y in range(80, 102)}, 85, 93, EXT, 0).items()}
    sn = {Y: v[0] for Y, v in stretch({y: y for y in range(89, 113)}, 98, 104, EXS, EXT).items()}
    return (lambda y: th.get(y, 101 if y > 100 else 80)), (lambda y: sn.get(y, 89 if y < 98 else 112))
def stretch(rows, a, b, k, shift):
    out = {}; n = b - a + 1; add = 0
    for y in sorted(rows):
        i = y - a; extra = ((i + 1) * k // n - i * k // n) if 0 <= i < n else 0
        for j in range(1 + extra): out[y + shift + add + j] = (y, rows[y])
        add += extra
    return out
YS_TH, YS_SN = src_rows()
if SHAPE:      # centre lines through the skeleton's hip / knee / ankle X (the mesh is built round the joints), widths and depths from the rule
    SJ = SHAPE['skel']['joints']; CD = [(85.5, abs(SJ['hip_L'][0])), (104.5, abs(SJ['knee_L'][0])), (123.5, abs(SJ['ankle_L'][0]))]
    LS = float(SHOE) if SHOE else SHAPE['shoe']['length_scale']; SW = SHAPE['shoe']['width_scale']; RJ = SHAPE['joints']; FATU = SHAPE['exp']['shorts_front']
    def edges_c(s, y, w, sh=0.0): c = AX - (tab(y, CD) - sh) if s == 'L' else AX + (tab(y, CD) - sh); return (c - w / 2.0, c + w / 2.0)      # sh = round 2 (R3): the leg centre moves in by sh (the fat width is taken off the OUTER side), the part origins stay on the skeleton
else: LS = 1.0
def leg_cells(part, s, ys, x0, x1, zb, zf, k, f, nF=2.3, nB=2.3, g=None):
    a0, a1 = ext_c(part + s, ys)
    return {kk: c + (x0, x1, a0, a1) for kk, c in ell(x0, x1, zb, zf, nF, nB, sx=k * f, sz=k * f, g=g).items()}
def thigh_rows(s):
    rows = {}
    for y in range(80, 113):
        k = capup(y, HIP, RJ['cap_hip'] if SHAPE else 6.0) if y + 0.5 < HIP else 1.0
        if y + 0.5 > KNEE_N: k = cap(y, KNEE_N, RJ['cap_knee'] if SHAPE else 8.0)
        if k is None: continue
        if SHAPE: T = SHAPE['thigh'][y]; x0, x1 = edges_c(s, y, T[2], T[3]); zb, zf = -T[1], T[0]
        else: x0, x1 = to_edges(s, tab(y, T_THIGH['O']), tab(y, T_THIGH['G'])); zb, zf = tab(y, T_THIGH['ZB']), tab(y, T_THIGH['ZF'])
        rows[y] = (YS_TH(y), leg_cells('thigh', s, YS_TH(y), x0, x1, zb, zf, k, tab(y, F_THIGH)))
    return rows
def shin_rows(s):
    rows = {}
    for y in range(97, 129):
        k = capup(y, KNEE_N, RJ['cap_knee'] if SHAPE else 8.0) if y + 0.5 < KNEE_N else 1.0
        if y + 0.5 > ANK_N: k = cap(y, ANK_N, RJ['cap_ankle'] if SHAPE else 5.5)
        if k is None: continue
        if SHAPE: T = SHAPE['shin'][y]; x0, x1 = edges_c(s, y, T[2], T[3]); zb, zf = -T[1], T[0]
        else: x0, x1 = to_edges(s, tab(y, T_SHIN['O']), tab(y, T_SHIN['G'])); zb, zf = tab(y, T_SHIN['ZB']), tab(y, T_SHIN['ZF'])
        rows[y] = (YS_SN(y), leg_cells('shin', s, YS_SN(y), x0, x1, zb, zf, k, tab(y, F_SHIN)))
    return rows
ZBS = {107: -6.5, 108: -7.5, 109: -8.5}
ZFS = {107: 7, 108: 9, 109: 12, 110: 14.5, 111: 16.5, 112: 18, 113: 19, 114: 19.5, 115: 20}
SHOE_O = [(106, 18.0), (107, 19.8), (109, 20.3), (113, 20.6), (125, 20.6)]    # two narrow shoes, centred under the ankles; art rows
SHOE_G = 1.25                                                                 # 2.5 px between the shoes
def shoe_rows(s):
    rows = {}; nm = 'shoe' + s
    gfn = lambda t: 0.78 + 0.22 * math.sin(math.pi / 2 * min(1.0, t / 0.5))
    for ya in range(105, 126):
        y = ya + LEN
        if ya <= 106:     # collar rows: the ankle shape, coloured as skin
            x0, x1 = edges_c(s, y, SHAPE['shin'][y][2]) if SHAPE else to_edges(s, tab(y, T_SHIN['O']), tab(y, T_SHIN['G'])); cells = leg_cells('shoe', s, ya, x0, x1, -5.5, 5.5, 1.0, 1.0)
        else:
            x0, x1 = edges_c(s, 123.5, (tab(ya, SHOE_O) - SHOE_G) * SW) if SHAPE else to_edges(s, tab(ya, SHOE_O), SHOE_G)      # the rule: width x drawn shoe width / 26, centred under the skeleton ankle
            zb = ZBS.get(ya, -9 if ya >= 122 else -8.5) * LS; zf = ZFS.get(ya, 20.5) * LS      # the rule: length x LS (M04 1.0)
            cells = leg_cells('shoe', s, ya, x0, x1, zb, zf, 1.0, 1.0, 2.6, 2.4, g=gfn)
        rows[y] = (ya, cells)
    return rows
def shorts_rows():
    rows = {}
    ZB = {68: -9, 69: -10, 70: -10, 71: -11, 72: -11, 73: -12, 74: -12, 75: -13, 76: -13, 77: -13, 78: -13, 79: -12.5, 80: -12, 81: -11.5, 82: -11, 83: -10.5}
    ZF = {68: 8, 69: 9, 70: 9.5}
    FB = {78: .85, 79: .7, 80: .55, 81: .4, 82: .25, 83: 0}
    for y in range(68, 84):
        x0, x1 = ext('shorts', y); cells = {}
        if SHAPE: ZB[y], ZF[y] = -SHAPE['shorts'][y][1], SHAPE['shorts'][y][0]      # the rule (front / back reach by row)
        wid = min(SHIFT, max(0.0, (y - 75) * 1.0)) if SHIFT else 0.0
        x0 -= wid; x1 += wid
        if SHAPE: x0, x1 = AX - SHAPE['shorts'][y][2] / 2.0, AX + SHAPE['shorts'][y][2] / 2.0      # round 3 H1: the hips hold the legs (waist -> thigh span by M04's hip curve), the rule's width replaces the drawn one
        f = FB.get(y, 1.0)
        if SHAPE: f = 1.0 if y < 83 else 0.0      # round 2: the rule's rows (smoothed, R1) are the hem; M04's FB closing ramp made a 2 px step at row 78 on the fat bodies
        if f > 0: cells.update(ell(x0, x1, ZB[y], ZF.get(y, 10), FATU if SHAPE else 3.0, 2.2, sz=f))
        if y >= 78:
            for s in 'LR':
                e = ext('thigh' + s, 84); sh = -SHIFT if s == 'L' else SHIFT; e = (e[0] + sh, e[1] + sh)
                t0, t1 = max(e[0], x0), min(e[1], x1)
                if SHAPE: e = edges_c(s, 84, SHAPE['thigh'][84][2], SHAPE['thigh'][84][3]); sb, sf = -SHAPE['thigh'][84][1], SHAPE['thigh'][84][0]      # the sleeve wraps THIS body's thigh (row 84), not clipped to the hem columns
                else: sb, sf = -10.5, 9.5
                for k, c in ell(e[0], e[1], sb, sf, 2.4, 2.2).items():
                    if SHAPE or (t0 <= k[0] < t1 and k not in cells): cells.setdefault(k, c)
        rows[y] = cells
    return rows
# ---------- colours ----------
def px(x, c):
    if len(c) > 4:
        x0, x1, a0, a1 = c[4:8]; return int(min(a1 - 1, max(a0, a0 + (x + 0.5 - x0) / max(x1 - x0, 1e-6) * (a1 - a0))))
    return x
def col_shorts(f, x, y, z, c, top):
    cx, cz, a, d = c[:4]; u = (x + 0.5 - cx) / a; v = (z + 0.5 - cz) / d; b = pick(x, y)
    if top: return lighter(b)
    if v >= 0: return b
    if y <= 70: b = lighter(b)
    elif y == 71: b = dark(b)
    if v < -0.5: b = dark(b)
    if y >= 79 and v < -0.25: b = dark(b)
    if abs(x + 0.5 - AX) <= 1.0 and y >= 71 and v < -0.5: b = 0x06
    if abs(u) > 0.86 and y >= 69: b = dark(b)
    return b
def col_skin(part, f, x, y, z, c, top):
    cx, cz, a, d = c[:4]; u = (x + 0.5 - cx) / a; v = (z + 0.5 - cz) / d; b = pick(px(x, c), y)
    if top: return lighter(b)
    if v >= 0: return b
    if v < -0.5: b = dark(b)
    if part == 'thigh':
        if y in (84, 85) and v < -0.2: b = 256
        if y in (94, 95, 96) and v < -0.4: b = 256 if abs(u) < 0.6 else dark(b)
        if 90 <= y <= 93 and v < -0.4: b = dark(b)
    else:
        if y in (96, 97) and v < -0.4: b = dark(b)
        if 98 <= y <= 101 and v < -0.35 and abs(u) < 0.6: b = lighter(b)
        if y >= 104 and v < -0.3 and abs(u) < 0.35: b = dark(b)
    return b
def col_shoe(f, x, y, z, c, top):
    cx, cz, a, d = c[:4]; u = (x + 0.5 - cx) / a; v = (z + 0.5 - cz) / d; b = pick(px(x, c), y)
    if y <= 106: return col_skin('shin', f, x, y, z, c, top)
    if top:
        if y == 107 or (y == 108 and z < 8): return 0x11
        if z >= 16: return 0x11 if z < 18 else 0x0c
        if abs(u) < 0.55 and z >= 5: return 0x11 if z % 2 == 0 else 0x0c
        return 0x07 if abs(u) >= 0.55 else 0x0c
    if v >= 0 or y >= 122: return b
    if v < -0.5: b = dark(b)
    if v < -0.8 and abs(u) < 0.3 and 108 <= y <= 113: b = 0x0c
    if 113 <= y <= 114 and abs(u) > 0.8 and v > -0.6: b = lighter(b)
    return b
def flat_shorts(f, x, y, z, c, top):
    cx, cz, a, d = c[:4]; u = (x + 0.5 - cx) / a; v = (z + 0.5 - cz) / d
    if y <= 70: return 0x10
    if y == 71: return 0x09
    if y >= 83: return 0x06
    if abs(x + 0.5 - AX) <= 1.0 and v < -0.5: return 0x06
    if abs(u) > 0.86: return 0x09
    return 0x0a
def flat_skin(part, f, x, y, z, c, top):
    if part == 'thigh' and y == 84: return 256
    if part == 'shin' and y == 106: return 256
    return 258
def flat_shoe(f, x, y, z, c, top):
    cx, cz, a, d = c[:4]; u = (x + 0.5 - cx) / a; v = (z + 0.5 - cz) / d
    if y <= 106: return flat_skin('shin', f, x, y, z, c, top)
    if top:
        if y == 107 or (y == 108 and z < 8): return 0x11
        if z >= 16: return 0x11 if z < 18 else 0x0c
        if abs(u) < 0.55 and z >= 5: return 0x11 if z % 2 == 0 else 0x0c
        return 0x07
    if y == 107: return 0x03
    if y >= 122: return 0x03
    if y >= 120: return 0x19
    if v > 0.45 and z >= 14 and 113 <= y <= 119: return 0x0c        # toe cap, lighter: breaks up the dark front of the shoe
    if v > 0.45 and z >= 14 and y == 112: return 0x03               # the seam above the toe cap
    if v < -0.8 and abs(u) < 0.3 and 108 <= y <= 113: return 0x0c
    return 0x07
# ---------- meshes ----------
Q = {'+z': [(0, 1, 1), (1, 1, 1), (1, 0, 1), (0, 0, 1)], '-z': [(1, 1, 0), (0, 1, 0), (0, 0, 0), (1, 0, 0)],
     '-x': [(0, 1, 0), (0, 1, 1), (0, 0, 1), (0, 0, 0)], '+x': [(1, 1, 1), (1, 1, 0), (1, 0, 0), (1, 0, 1)],
     '+y': [(0, 0, 1), (1, 0, 1), (1, 0, 0), (0, 0, 0)], '-y': [(0, 1, 0), (1, 1, 0), (1, 1, 1), (0, 1, 1)]}
NB = {'+z': (0, 0, 1), '-z': (0, 0, -1), '-x': (-1, 0, 0), '+x': (1, 0, 0), '+y': (0, -1, 0), '-y': (0, 1, 0)}
def world(x, y, z): return (x - AX, -z, -(y + OY))
MIDS = (0x0a, 258, 0x07)
def rank(c):
    for L in LADS[:3]:
        if c in L: return L.index(c)
    return None
def make_obj(name, rows, colfn, pivot, drawfn):
    V = {(x, y, z): (c, ys) for y, (ys, cs) in rows.items() for (x, z), c in cs.items()}
    verts, faces, cols, fdirs, vlat = [], [], [], [], []
    SURF = {}
    for (x, y, z), (c, ys) in V.items():
        rep = next((f for f in ('+z', '-x', '+x', '-z') if (x + NB[f][0], y, z + NB[f][2]) not in V), None)
        if rep is None: continue
        cx, cz, a, d = c[:4]; SURF[(x, y, z)] = (drawfn(rep, x, ys, z, c, False), math.degrees(math.atan2((x + 0.5 - cx) / a, (z + 0.5 - cz) / d)))
    DET = LR.detail_report(name, SURF, rank, None)
    for (x, y, z), (c, ys) in sorted(V.items()):
        for f, (dx, dy, dz) in NB.items():
            if (x + dx, y + dy, z + dz) in V: continue
            i = len(verts)
            for (a, b, cc) in Q[f]:
                w = world(x + a, y + b, z + cc); verts.append((w[0] - pivot[0], w[1] - pivot[1], w[2] - pivot[2]))
            faces.append((i, i + 1, i + 2, i + 3)); fdirs.append((dx, dy, dz)); vlat.extend((x + a, y + b, z + cc) for (a, b, cc) in Q[f])
            code = colfn(f, x, ys, z, c, f == '+y')
            if (x, y, z) in DET and f != '+y' and code in MIDS: code = drawfn(f, x, ys, z, c, False)
            r, g, bl, _ = colour(code); cols.append((r, g, bl, 1.0))
    faces, VN = LR.prep_light_mesh(LR.NormalField(set(V)), LR.mat_from(world), verts, faces, fdirs, vlat)
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    LR.set_smooth_normals(me, VN)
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
root = bpy.data.objects.new('legs', None); bpy.context.scene.collection.objects.link(root)
def Z(y): return -(y + OY)
sh = make_obj('shorts', {y: (y, c) for y, c in shorts_rows().items()}, flat_shorts, (0, 0, Z(76.5)), col_shorts); sh.parent = root; sh.location = (0, 0, Z(76.5))
J = {}
hx = (tab(HIP, T_THIGH['O']) + tab(HIP, T_THIGH['G'])) / 2.0 + SHIFT
kx = (tab(KNEE_N, T_SHIN['O']) + tab(KNEE_N, T_SHIN['G'])) / 2.0 + SHIFT
ax = (tab(ANK_N, T_SHIN['O']) + tab(ANK_N, T_SHIN['G'])) / 2.0 + SHIFT
sx_toe = (tab(118, SHOE_O) + SHOE_G) / 2.0 + SHIFT
if SHAPE: hx, kx, ax = CD[0][1], CD[1][1], CD[2][1]; sx_toe = ax
for s in 'LR':
    sg = -1.0 if s == 'L' else 1.0
    hip = (sg * hx, 0, Z(HIP)); knee = (sg * kx, 0, Z(KNEE_N)); ank = (sg * ax, 0, Z(ANK_N))
    h = bpy.data.objects.new('hip_' + s, None); bpy.context.scene.collection.objects.link(h); h.parent = root; h.location = hip
    th = make_obj('thigh_' + s, thigh_rows(s), lambda *a: flat_skin('thigh', *a), hip, lambda *a: col_skin('thigh', *a)); th.parent = h
    sn = make_obj('shin_' + s, shin_rows(s), lambda *a: flat_skin('shin', *a), knee, lambda *a: col_skin('shin', *a)); sn.parent = th; sn.location = (knee[0] - hip[0], 0, knee[2] - hip[2])
    so = make_obj('shoe_' + s, shoe_rows(s), flat_shoe, ank, col_shoe); so.parent = sn; so.location = (ank[0] - knee[0], 0, ank[2] - knee[2])
    J[s] = {'hip': [hip[0], 0.0, hip[2] + LEN], 'knee': [knee[0], 0.0, knee[2] + LEN], 'ankle': [ank[0], 0.0, ank[2] + LEN], 'toe': [sg * sx_toe, -20.5 * LS, Z(141.0) + LEN]}
names = {'B': 'GAP (hips unchanged)', 'C': 'GAP + hips 2 px wider per side', 'D': 'SLIMMER (gap, thighs and calves about 15 percent thinner)'}
json.dump({'variant': VAR, 'about': 'World [X, Y, Z] of the assembled lifter (incl. the +16 length lift); face looks to -Y, X right (L leg is -X), Z up. Hinge = rotation about X: thigh forward = negative, knee bend = positive on the shin. Toe = tip of the shoe at the ground (toe Y = front of the shoe, Z = about one px above the sole). R = mirrored L.',
           'name': names[VAR], 'hip_to_hip_px': 2 * hx, 'L': J['L'], 'R': J['R']}, open(os.path.join(here_out, 'joints_%s.json' % VAR), 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(here_out, 'legs2_%s.blend' % VAR))
