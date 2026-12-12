# make_arms.py: a body's two arms as voxel meshes (--body=M04 default, --out=<dir> default = this folder: arms_art.json in, blends / json / debug pictures out), 1 art pixel = 1 cube, same origin / axes as make_head.py. Run: blender -b -P make_arms.py
# Front = today's 2D art (arms_art.json, from dump_arms.mjs). Each row of the arm is a round slice (superellipse): half-width from the front silhouette,
# depth from a designed profile (bicep / tricep bulge, narrow elbow and wrist, flat hand). Colour by angle round the slice, hard switch like make_head.py.
# Parts (separate objects, chain shoulder -> upper -> fore -> hand, origin = the joint): the elbow and wrist are CYLINDERS along x that belong to both
# neighbours (so a bend leaves no crack), the shoulder is a ball. Left arm built, right arm = its mirror (shape), colours: front from the right arm's own art.
import bpy, json, os, math
import sys
_a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
SHADE_MODE = next((x.split('=')[1] for x in _a if x.startswith('--shade=')), 'drawn')   # drawn (today's art) | lightdetail (as light, but the drawn thin marks / features stay as DETAIL on top of the lit SHADE areas) | flat (one mid tone per material, feature lines) | light (flat colours + smooth normals; shaded at render time by light_render.py)
assert SHADE_MODE in ('drawn', 'flat', 'light', 'lightdetail')
# --upper=N --fore=N: N slices added (or removed, |N| <= 7) in the middle of the upper arm (source rows 50..56) / forearm (rows 65..71); the shoulder cap, elbow, wrist and hand are not stretched, only moved
UPPER = int(next((x.split('=')[1] for x in _a if x.startswith('--upper=')), '0')); FORE = int(next((x.split('=')[1] for x in _a if x.startswith('--fore=')), '0'))
assert -7 <= UPPER <= 40 and -7 <= FORE <= 40
TAGA = '' if (UPPER == 0 and FORE == 0) else '_U%d_F%d' % (UPPER, FORE)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import light_render as LR
here = os.path.dirname(os.path.abspath(__file__))
BODY = next((x.split('=')[1] for x in _a if x.startswith('--body=')), 'M04'); OUTD = next((x.split('=', 1)[1] for x in _a if x.startswith('--out=')), here); os.makedirs(OUTD, exist_ok=True)
art = json.load(open(os.path.join(OUTD, 'arms_art.json')))
rgb = {int(g): v for g, v in art['rgb'].items()}
AX, ZTOP = 52, 35          # M04-DESIGNED (the 2D lifter cell geometry, same for all bodies): body axis at cell x = 52 (edge coords); Blender Z = 35 - cell y (same as the head: its row 0 = cell y 4 = Z 31)
MIR = 103                  # M04-DESIGNED (mirror column of M04's cell): R art pixel x = MIR - L art pixel x
SHAPE = None; VARIANT = next((x.split('=')[1] for x in _a if x.startswith('--shape=')), 'FLAT')      # M04 keeps its designed tables (identical); every other body: the SHAPE RULE (pilot/shape_rule.py)
if BODY != 'M04':
    sys.path.insert(0, os.path.join(here, 'pilot')); import shape_rule as SR; SHAPE = SR.shape(BODY, SR.VARIANTS[VARIANT])
SHO, ELB, WRI = int(art['pivots']['upperL'][1]), 59, 76 # joint rows (parts.json pivots; the shoulder row is 39 / 42 / 44 by body, elbow and wrist are the same in all 50)
CAP_END, HAND0, END = SHO + 3, 76, 87      # end row of the shoulder cap (SHO + 3), start of the hand, end of the fingers
def lin(c): c /= 255.0; return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def colour(code):
    c = rgb[code >> 8][code & 255] or rgb[code >> 8][2]
    return (lin(c[0]), lin(c[1]), lin(c[2]), 1.0)
def lighter(code):
    g, s = code >> 8, code & 255
    return code if g == 0 or s + 1 >= len(rgb[g]) or rgb[g][s + 1] is None else (g << 8) | (s + 1)

# ---------- front art: composite of the arm parts as drawn (top part wins), outline taken off the inside ----------
def composite(side):
    F, Hd = {}, {}
    for pid in ('upper', 'fore', 'hand'):
        p = art['parts'][pid + side]
        for i, c in enumerate(p['a']):
            if c < 0: continue
            k = (p['x0'] + i % p['w'], p['y0'] + i // p['w'])
            (F if p['shown'][i] else Hd)[k] = c
    for k, c in Hd.items(): F.setdefault(k, c)
    return F
NB4 = ((-1, 0), (1, 0), (0, 1), (0, -1))
def rim(F):
    seeds = {k for k, c in F.items() if c == 0 and any((k[0] + dx, k[1] + dy) not in F for dx, dy in NB4)}
    core = set(k for k in F if k not in seeds); inner = dict(F); ok = set(core); need = set(seeds)
    while need:
        got = {}
        for k in need:
            for dx, dy in NB4:
                j = (k[0] + dx, k[1] + dy)
                if j in ok: got[k] = inner[j]; break
        if not got: break
        for k, c in got.items(): inner[k] = c; ok.add(k); need.discard(k)
    return core, inner
FL, FR = composite('L'), composite('R')
coreL, innerL = rim(FL); coreR, innerR = rim(FR)
INNER = {'L': innerL, 'R': innerR}
rowext = {}
for y in range(34, END):      # M04-DESIGNED (rows 34..END)
    xs = [x for (x, yy) in coreL if yy == y]
    if xs: rowext[y] = ((min(xs) + max(xs) + 1) / 2.0, (max(xs) + 1 - min(xs)) / 2.0)   # centre, half-width (edge coords)
def pick(side, x, y):      # inner colour of the art at (x, y) (L lattice x; R reads the mirrored column); nearest texel on the row, then rows around
    I = INNER[side]
    for dy in (0, -1, 1, -2, 2, -3, 3):
        for dx in range(0, 30):
            for xx in (x - dx, x + dx):
                k = ((MIR - xx) if side == 'R' else xx, y + dy)
                if k in I: return I[k]
    return 0x102

# ---------- shape ----------
# M04-DESIGNED (the whole PROFILE table: depth by cell row, rows 33..88): half depth in front / behind the arm axis (pixels) at a row edge: dome, bicep / tricep, narrow elbow, forearm muscle, wrist, flat hand
PROFILE = [(33, 2.5, 2.5), (34, 3.5, 3.5), (36, 5.5, 5.5), (39, 7.2, 7.4), (44, 7.8, 7.6), (50, 7.8, 7.8), (55, 6.8, 7.2), (59, 5.4, 5.8),
           (62, 6.8, 5.8), (66, 6.9, 5.6), (71, 5.6, 5.0), (75, 4.4, 4.4), (76, 4.2, 4.0), (78, 5.0, 4.2), (81, 5.0, 4.2), (84, 3.8, 3.2), (86, 2.0, 2.0), (88, 1.5, 1.5)]
def prof(yc):
    if SHAPE:      # the rule, by row (rows 33..85; beyond: the last row); a row centre yc = y + 0.5 sits between the rows y and y + 1
        A = SHAPE['arm']; r = [A[min(max(t, min(A)), max(A))] for t in (int(yc - 0.5), int(yc + 0.5))]
        return sum(t[0] for t in r) / len(r), sum(t[1] for t in r) / len(r)
    for (y0, f0, b0), (y1, f1, b1) in zip(PROFILE, PROFILE[1:]):
        if y0 <= yc <= y1:
            t = (yc - y0) / float(y1 - y0); return f0 + (f1 - f0) * t, b0 + (b1 - b0) * t
    return PROFILE[-1][1:]
NE = 2.3                    # M04-DESIGNED: superellipse exponent: round
def env(x, y, z):
    if y not in rowext: return False
    cx, a = rowext[y]; zf, zb = prof(y + 0.5); zc = z + 0.5
    u = abs(x + 0.5 - cx) / a; v = zc / zf if zc >= 0 else -zc / zb
    return u ** NE + v ** NE <= 1.0
JX = {k: rowext[r][0] for k, r in (('sho', SHO), ('elb', ELB), ('wri', WRI))}
if SHAPE: _sj = SHAPE['skel']['joints']; JX = {'sho': AX + _sj['shoulder_L'][0], 'elb': AX + _sj['elbow_L'][0], 'wri': AX + _sj['wrist_L'][0]}      # the rule: joint X from the skeleton json, the mesh is built round it
R_ELB, R_WRI, R_SHO = 5.2, 3.9, 7.0      # elbow / wrist cylinder and shoulder ball radii (M04); the rule: R_SHO = min(f, b, a at the shoulder row) - 0.6, R_ELB = min(f, b at row 59) - 0.2, R_WRI = 0.886 min(f, b at row 75)
if SHAPE: R_ELB, R_WRI, R_SHO = SHAPE['joints']['R_ELB'], SHAPE['joints']['R_WRI'], SHAPE['joints']['R_SHO']
def in_cyl(x, y, z, row, r): return (y + 0.5 - row) ** 2 + (z + 0.5) ** 2 <= r * r          # cylinder along x through the joint (y, z centre)
def in_ball(x, y, z, cx, row, r): return (x + 0.5 - cx) ** 2 + (y + 0.5 - row) ** 2 + (z + 0.5) ** 2 <= r * r
TH_X, TH_Z, TH_R = 21.5, 4.2, (2.4, 2.9, 2.8)      # thumb ellipsoid (M04: x 21.5, row 80, z 4.2, radii 2.4 2.9 2.8); the rule: x = inner core edge of the hand - 1.5, z = f(row 80) - 0.8, radii x a / a04
if SHAPE:
    _cx, _a = rowext[80]; _s = _a / SR.arm_w(SR.widths(), 'M04', 80); TH_X = _cx + _a - 1.5; TH_Z = prof(80.5)[0] - 0.8; TH_R = tuple(r * _s for r in TH_R)
def in_thumb(x, y, z): return ((x + 0.5 - TH_X) / TH_R[0]) ** 2 + ((y + 0.5 - 80.0) / TH_R[1]) ** 2 + ((z + 0.5 - TH_Z) / TH_R[2]) ** 2 <= 1.0
ENV = set()
for y in rowext:
    cx, a = rowext[y]
    for x in range(int(cx - a) - 1, int(cx + a) + 2):
        for z in range(-10, 10):
            if env(x, y, z): ENV.add((x, y, z))
THUMB = {(x, y, z) for x in range(int(TH_X) - 3, int(TH_X) + 4) for y in range(74, 86) for z in range(0, 9) if in_thumb(x, y, z) and y in rowext}
ALL = ENV | THUMB
PARTS = {'cap': set(), 'upper': set(), 'fore': set(), 'hand': set()}
for v in ALL:
    x, y, z = v
    if y < CAP_END: PARTS['cap'].add(v)
    elif y < ELB: PARTS['upper'].add(v)
    elif y < HAND0: PARTS['fore'].add(v)
    else: PARTS['hand'].add(v)
    if v in ENV:
        if in_ball(x, y, z, JX['sho'], SHO, R_SHO): PARTS['cap'].add(v); PARTS['upper'].add(v)
        if in_cyl(x, y, z, ELB, R_ELB): PARTS['upper'].add(v); PARTS['fore'].add(v)
        if in_cyl(x, y, z, WRI, R_WRI): PARTS['fore'].add(v); PARTS['hand'].add(v)

# ---------- length: slices added / removed in the middle of the upper arm and forearm (no pixel stretching) ----------
ROWMAP = {}; _add = 0      # M04-DESIGNED: the stretch windows below (source rows 50..56 upper arm, 65..71 forearm, within rows 28..99)
for _y in range(28, 100):
    _extra = 0
    for (_a0, _b0, _k) in ((SHO + 6, SHO + 12, UPPER), (65, 71, FORE)):      # upper arm: the 7 rows below the shoulder (SHO 44 -> 50..56); forearm 65..71 in all bodies
        if _a0 <= _y <= _b0: _i = _y - _a0; _n = _b0 - _a0 + 1; _extra = ((_i + 1) * _k // _n) - (_i * _k // _n)
    ROWMAP[_y] = [_y + _add + j for j in range(1 + _extra)]; _add += _extra
YS = {Y: ys for ys, Ys in ROWMAP.items() for Y in Ys}       # lattice row -> source (art) row
def code_of(side, face, x, y, z): return code_of_src(side, face, x, YS.get(y, y), z)
if TAGA:
    def remap(S): return {(x, Y, z) for (x, y, z) in S for Y in ROWMAP[y]}
    PARTS = {k: remap(v) for k, v in PARTS.items()}; ALL = remap(ALL)
# ---------- colour ----------
def tone(th):    # M04-DESIGNED (light direction and thresholds): skin column 0..4 (4 = lightest) by angle round the arm, light from the left: front 0, + = toward the right side, 180 = back
    s = -0.65 * math.sin(math.radians(th)) + 0.45 * math.cos(math.radians(th))
    if abs(th) > 110: s += 0.3                                        # the back and the back-inner side not too heavy
    return 4 if s > 0.7 else 3 if s > 0.3 else 2 if s > -0.15 else 1 if s > -0.5 else 0
def YM(y):      # the M04 row a row of this body maps to (rule 1c); M04 itself: the row
    if not SHAPE: return y
    return int(round(33 + (y - 33) * 11.0 / (SHO - 33))) if y <= SHO else (int(round(44 + (y - SHO) * 15.0 / (59 - SHO))) if y < 59 else y)
def design(thT, outer, y, face):
    """M04-DESIGNED (every row / angle band in this function): side / back colour (true angle thT, outer = toward the arm's own outer side). Bands: deltoid, bicep / tricep, forearm belly, knuckles."""
    t = tone(thT); a = abs(thT); step = 0
    if y < 38: step += 1                                              # round top of the shoulder, one step lighter
    if 45 <= y <= 46 and 62 <= a <= 135: step -= 1                    # crease between deltoid and bicep (2 rows)
    if 47 <= y < ELB:
        if 100 < a <= 135: step -= 1                                  # tricep side a step darker than the bicep
        if 98 <= a <= 102 and 49 <= y <= 56: step -= 1                # bicep / tricep seam, 2 px wide
    if a >= 135 and y < ELB:
        if 40 <= y <= 50 and 135 <= a <= 165: step += 1               # tricep horseshoe, lit
        if 150 <= a <= 158 and 44 <= y <= 56: step -= 1               # the groove down the middle of the horseshoe
    if ELB <= y < HAND0:
        if 60 <= y <= 67 and 55 < a <= 115: step += 1                 # forearm muscle belly, lit
        if 102 <= a <= 108 and 62 <= y <= 72: step -= 1               # forearm seam
        if y >= 70: step -= 0 if a < 115 else 1                       # wrist side narrow, a touch darker at the back
    if y >= HAND0:
        if outer and 55 < a <= 125:
            if y == 78: step += 1                                     # knuckle ridge
            if 79 <= y <= 80: step -= 1                               # knuckle line (2 rows)
            if y >= 81 and 86 <= a <= 94: step -= 1                   # gap between the fingers
        elif not outer and a < 125: step -= 1                         # palm side in shade
    return (1 << 8) | max(0, min(4, t + step))
def code_of_src(side, face, x, y, z):
    cx, a = rowext[y]; zf, zb = prof(y + 0.5); zc = z + 0.5
    u = (x + 0.5 - cx) / a; v = zc / zf if zc >= 0 else zc / zb
    uT = -u if side == 'R' else u                                     # true (screen) side: + = right
    th = math.degrees(math.atan2(uT, v))
    if abs(th) <= 76: c = pick(side, x, y)
    else: c = design(th, u < 0, YM(y), face)      # design bands by the M04 row this row maps to
    return lighter(c) if face == 'up' else c
def code_m(side, face, x, y, z):   # flat / light modes: skin in ONE mid tone (258), no features
    return 0x102      # the arm art has no feature marks: one skin tone
CODE = code_of if SHADE_MODE == 'drawn' else code_m
Q = {'+z': [(0, 1, 1), (1, 1, 1), (1, 0, 1), (0, 0, 1)], '-z': [(1, 1, 0), (0, 1, 0), (0, 0, 0), (1, 0, 0)],
     '-x': [(0, 1, 0), (0, 1, 1), (0, 0, 1), (0, 0, 0)], '+x': [(1, 1, 1), (1, 1, 0), (1, 0, 0), (1, 0, 1)],
     'up': [(0, 0, 1), (1, 0, 1), (1, 0, 0), (0, 0, 0)], 'dn': [(0, 1, 0), (1, 1, 0), (1, 1, 1), (0, 1, 1)]}
NB = {'+z': (0, 0, 1), '-z': (0, 0, -1), '-x': (-1, 0, 0), '+x': (1, 0, 0), 'up': (0, -1, 0), 'dn': (0, 1, 0)}
SHADE = {'up': 1.0, '+z': 1.0, '-z': 1.0, '-x': 1.0, '+x': 1.0, 'dn': 0.7}

if SHADE_MODE in ('flat', 'lightdetail'):       # drawn colours split into DETAIL (thin marks + features) and SHADE (big painted areas): light_render.classify_detail (per arm side)
    DETS = {}
    for side in 'LR':
        SURF = {}
        for (x, y, z) in ALL:
            rep = next((f for f in ('+z', '-x', '+x', '-z') if (x + NB[f][0], y, z + NB[f][2]) not in ALL), None)
            if rep is None: continue
            cx, a = rowext[YS.get(y, y)]; zf, zb = prof(YS.get(y, y) + 0.5); zc = z + 0.5; u = (x + 0.5 - cx) / a; v = zc / zf if zc >= 0 else zc / zb
            SURF[(x, y, z)] = (code_of(side, rep, x, y, z), math.degrees(math.atan2(-u if side == 'R' else u, v)))
        DETS[side] = LR.detail_report('arm ' + side, SURF, lambda c: (c & 255) if c >> 8 == 1 else None, os.path.join(OUTD, 'lost_arms.png') if side == 'L' else None)
        print('DETAIL arm %s: detail %d texels, shade %d texels' % (side, len(DETS[side]), len(SURF) - len(DETS[side])))
        if side == 'L': LR.debug_picture(os.path.join(OUTD, 'detail_arms.png'), SURF, DETS[side], lambda c: tuple(rgb[c >> 8][c & 255] or (255, 0, 255)))
    def code_ld(side, face, x, y, z):
        if face in ('up', 'dn'): return 0x102
        return code_of(side, face, x, y, z) if (x, y, z) in DETS[side] else 0x102
    CODE = code_ld
bpy.ops.wm.read_factory_settings(use_empty=True)
mat = bpy.data.materials.new('flat'); mat.use_nodes = True
nt = mat.node_tree; nt.nodes.clear()
vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'col'
em = nt.nodes.new('ShaderNodeEmission'); out = nt.nodes.new('ShaderNodeOutputMaterial')
nt.links.new(vc.outputs['Color'], em.inputs['Color']); nt.links.new(em.outputs['Emission'], out.inputs['Surface'])
def blender_xyz(side, xe, ye, ze):          # lattice edge coords (L frame) -> Blender, R mirrored in x
    X = xe - AX; X = -X if side == 'R' else X
    return (X, -ze, ZTOP - ye)
def joint(side, key, row):
    p = blender_xyz(side, JX[key], row, 0); return p
J = {'sho': SHO, 'elb': ELB + UPPER, 'wri': WRI + UPPER + FORE}
ORIGIN = {'cap': 'sho', 'upper': 'sho', 'fore': 'elb', 'hand': 'wri'}
root = bpy.data.objects.new('arms_root', None); bpy.context.scene.collection.objects.link(root)
objs = {}; stats = {}
FIELD = LR.NormalField(ALL) if SHADE_MODE in ('light', 'lightdetail') else None
for side in ('L', 'R'):
    for pid in ('cap', 'upper', 'fore', 'hand'):
        o = joint(side, ORIGIN[pid], J[ORIGIN[pid]]); verts, faces, cols = [], [], []; fdirs, vlat = [], []
        for (x, y, z) in sorted(PARTS[pid]):
            for f, (dx, dy, dz) in NB.items():
                if (x + dx, y + dy, z + dz) in PARTS[pid]: continue
                i = len(verts); q = [blender_xyz(side, x + a, y + b, z + c) for (a, b, c) in Q[f]]
                for p in q: verts.append((p[0] - o[0], p[1] - o[1], p[2] - o[2]))
                faces.append((i, i + 1, i + 2, i + 3) if side == 'L' else (i + 3, i + 2, i + 1, i)); fdirs.append((dx, dy, dz)); vlat.extend((x + a, y + b, z + c) for (a, b, c) in Q[f])
                r, g, b, _ = colour(CODE(side, f, x, y, z)); s = SHADE[f]; cols.append((r * s, g * s, b * s, 1.0))
        name = {'cap': 'shoulder', 'upper': 'upper', 'fore': 'fore', 'hand': 'hand'}[pid] + '_' + side
        if SHADE_MODE in ('light', 'lightdetail'): faces, VN = LR.prep_light_mesh(FIELD, LR.mat_from(lambda a, b, c: blender_xyz(side, a, b, c)), verts, faces, fdirs, vlat)
        me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
        if SHADE_MODE in ('light', 'lightdetail'): LR.set_smooth_normals(me, VN)
        ca = me.color_attributes.new('col', 'FLOAT_COLOR', 'CORNER')
        for fi, f in enumerate(me.polygons):
            for li in f.loop_indices: ca.data[li].color = cols[fi]
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); objs[(side, pid)] = ob; ob.location = o
        stats[name] = (len(PARTS[pid]), len(faces))
    # chain: shoulder -> upper -> fore -> hand; children sit relative to the parent's origin
    chain = [objs[(side, p)] for p in ('cap', 'upper', 'fore', 'hand')]
    chain[0].parent = root
    for p, c in zip(chain, chain[1:]):
        c.parent = p
# locations relative to the parent, from the absolute joints
for side in ('L', 'R'):
    prev = None
    for pid in ('cap', 'upper', 'fore', 'hand'):
        ob = objs[(side, pid)]; o = joint(side, ORIGIN[pid], J[ORIGIN[pid]]); po = joint(side, ORIGIN[prev[1]], J[ORIGIN[prev[1]]]) if prev else (0, 0, 0)
        ob.location = (o[0] - po[0], o[1] - po[1], o[2] - po[2]); prev = (side, pid)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUTD, ('arms%s.blend' % TAGA) if SHADE_MODE == 'drawn' else 'arms%s_%s.blend' % (TAGA, SHADE_MODE)))
if SHADE_MODE == 'drawn' or TAGA: json.dump({
    'frame': 'cell coords (x right, y down, edge coordinates, the 2D lifter cell); Blender X = x - 52, Y = -z (face toward -Y), Z = 35 - y; the body axis x = 52, y = 0; same as the head',
    'rest_pose': 'standing, arms hanging; every part object has its origin at its joint; locations are relative to the parent',
    'chain': ['shoulder_X', 'upper_X', 'fore_X', 'hand_X'], 'parent_of_shoulder': 'arms_root (at the origin; the spin turns it)',
    'bend': 'rotate fore_X about its x axis: euler X = -90 degrees swings the forearm forward (toward the viewer, -Y), the curl direction',
    'joints_cell_full': {s: {k: [(JX[k] if s == 'L' else 104 - JX[k]), J[k]] for k in J} for s in ('L', 'R')},
    'joints_blender': {s: {k: list(joint(s, k, J[k])) for k in J} for s in ('L', 'R')},
    'part_rows': {'shoulder(cap)': [33, CAP_END], 'upper': [CAP_END, ELB + UPPER], 'fore': [ELB + UPPER, HAND0 + UPPER + FORE], 'hand': [HAND0 + UPPER + FORE, END + UPPER + FORE]},
    'length': {'upper_extra_slices': UPPER, 'fore_extra_slices': FORE, 'landmark_rows_cell': {'shoulder': SHO, 'elbow': ELB + UPPER, 'wrist': WRI + UPPER + FORE, 'fingertips': END + UPPER + FORE}},
    'joint_shapes': {'shoulder': 'ball r=%s (both shoulder and upper)' % R_SHO, 'elbow': 'cylinder along x r=%s (upper and fore)' % R_ELB, 'wrist': 'cylinder along x r=%s (fore and hand)' % R_WRI},
    'pivots_parts_json': art['pivots'], 'object_stats_voxels_faces': stats,
}, open(os.path.join(OUTD, 'arms_joints%s.json' % TAGA), 'w'), indent=1)
print('joints', JX, 'stats', stats)
print('LANDMARK rows (cell y) before -> after: shoulder %d -> %d, elbow %d -> %d, wrist %d -> %d, fingertips %d -> %d' % (SHO, SHO, ELB, ELB + UPPER, WRI, WRI + UPPER + FORE, END, END + UPPER + FORE))
