# make_lifter.py: assembles M04 from the four parts (appended, never changed) into ONE coordinate system. Run: blender -b -P make_lifter.py [-- --shade=drawn|flat|light --length=0|8|16]
# --body=<key> (default M04, only a label here) --dir=<dir> (NOT --out: that one is the output file name): the part files are read from <dir> (not from snap_lightdetail/) and the result is written there (pilot/<body>/); no --dir = today's behaviour, files in this folder.
# Default (no args = drawn, length 0) writes lifter.blend exactly as before; every run also writes lifter_<shade>_L<len>.blend.
# One system = the torso's = the lifter3d frame: X = frame x - 84 (axis x = 0), Z = -frame y, Y = -z (face looks to -Y). Frame y = cell y + 16, frame x = cell x + 32.
#   torso   : already in it (root, origin = the body axis at world 0)
#   head    : its own Z = 31 - row, row 0 = frame y 20      -> shift Z by -51; X = x - 15 already equals frame x - 84 (head box x0 = 69); Y set so the neck sits in the socket
#   arms    : X = cell x - 52 (= frame x - 84), Z = 35 - cell y -> shift Z by -51 (35 - (frame y - 16) = 51 - frame y)
#   legs    : X = cell x - 52, Z = -(cell y + 16) = -frame y -> identity (the "torso uses cell_x - 51.5" note in legs_joints.json is the pixel-centre pivot, not an offset)
# Tree: torso (root) > head | arms_root > shoulder_X > upper_X > fore_X > hand_X | legs > shorts, hip_X > thigh_X > shin_X > shoe_X
# Shades: drawn = today's art parts; flat = the flat parts; light = flat colours + smooth normals (head/torso/arms *_light.blend, legs = the flat legs with normals made here from
#   their voxels), shaded at render time by light_render.render_lit (render_lifter.py).
# Length L (legs 0|8|16, legs_L<L>_<drawn|flat>.blend): the legs file already hangs L px lower from the same hips (shorts, hips, torso unchanged). To keep the ground at the same
#   level the whole assembly (torso root, so head, arms, shorts and legs) is raised by L: the upper body is lifted by L, the feet stay where they were.
import bpy, os, json, math, sys
here = os.path.dirname(os.path.abspath(__file__))
ARGV = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
def arg(n, d): return next((a.split('=', 1)[1] for a in ARGV if a.startswith('--' + n + '=')), d)
SPLIT = arg('split', '')     # --split=A|B25|B21|C25|C21 (lightdetail only): the torso as torso_lightdetail_split<KEY>.blend (make_torso.py --split) + joints j_hips > j_belt > (j_s<k> ...) > j_chest; written to lifter_lightdetail_L<len>[_arms]_split<KEY>.blend
BODY = arg('body', 'M04'); OUTD = arg('dir', None); PDIR = OUTD or here     # PDIR = where the part files (torso split, head, arms, legs, torso_joints.json, torso_split_*.json) are read from; the result goes there too
SHADE = arg('shade', 'drawn'); LEN = int(arg('length', '0')); OUT = arg('out', None); ARMS = arg('arms', '')     # --arms=U2_F0: the landmark-fix arms (arms_U2_F0*.blend); default = today's arms
assert SHADE in ('drawn', 'flat', 'light', 'lightdetail') and LEN in (0, 8, 16)
SUF = '' if SHADE == 'drawn' else '_' + SHADE
SNAP = 'snap_lightdetail/' if (SHADE == 'lightdetail' and not OUTD) else ''     # lightdetail is built from a frozen copy of the part files (snap_lightdetail/), the parts may change meanwhile
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
def append(blend):
    with bpy.data.libraries.load(os.path.join(PDIR, blend), link=False) as (src, dst): dst.objects = list(src.objects)
    objs = [o for o in dst.objects if o is not None]
    for o in objs: sc.collection.objects.link(o)
    return {o.name: o for o in objs}
legs_blend = 'legs.blend' if (SHADE == 'drawn' and LEN == 0) else 'legs_L%d_%s.blend' % (LEN, SHADE if SHADE in ('drawn', 'lightdetail') else ('flatplain' if SHADE == 'light' else 'flat'))
if arg('legs2', ''): legs_blend = 'legs2_%s.blend' % arg('legs2', '')      # --legs2=C: the legs C file of the folder (pilot bodies); no flag = the L16 legs file (M04's base2, then pilot/make_base3.py swaps in legs C)
arms_blend = ('arms_%s%s.blend' % (ARMS, SUF)) if ARMS else 'arms%s.blend' % SUF
T = append('torso_lightdetail_split%s.blend' % SPLIT if SPLIT else SNAP + 'torso%s.blend' % SUF); H = append(SNAP + 'M04_head%s.blend' % SUF); A = append(SNAP + arms_blend); G = append(SNAP + legs_blend)
torso = None if SPLIT else T['M04_torso']; head = H['M04_head']; arms = A['arms_root']; legs = G['legs']
DZ = -51.0      # M04-DESIGNED: the head / arms drop (cell geometry, same rows for every body)
# head: neck centre (rows 25..30 = local Z 0..6) onto the torso's socket centre Y 0.5
tj = json.load(open(os.path.join(PDIR, 'torso_joints.json')))
ys = [v.co.y for v in head.data.vertices if 0.0 <= v.co.z <= 5.0]
neck_cy = (min(ys) + max(ys)) / 2.0
DY = tj['neck_socket']['centre_Y'] - neck_cy
print('neck centre Y in the head file', neck_cy, '-> head Y shift', DY)

if SHADE == 'light':   # the flat legs carry no normals: smooth ones from their own voxels (same method as the other parts: blurred occupancy gradient)
    import numpy as np
    sys.path.insert(0, here)
    import light_render as LR
    bpy.context.view_layer.update()
    for ob in [o for o in G.values() if o.type == 'MESH']:
        me = ob.data; mw = ob.matrix_world
        W = [mw @ v.co for v in me.vertices]; cells = set()
        vol = 0.0; fcen = []
        for p in me.polygons:
            vs = [W[i] for i in p.vertices]; c = sum(vs, vs[0] * 0) / 4.0
            nrm = (vs[1] - vs[0]).cross(vs[2] - vs[0]); nrm.normalize(); vol += c.dot(nrm) * p.area; fcen.append((c, nrm))
        sgn = 1.0 if vol > 0 else -1.0       # winding of the whole mesh: outward or inward
        for c, nrm in fcen:
            q = c - nrm * (0.5 * sgn); cells.add((int(math.floor(q.x)), int(math.floor(q.y)), int(math.floor(q.z))))
        col = {}
        for (x, y, z) in cells:
            a = col.setdefault((x, y), [z, z]); a[0] = min(a[0], z); a[1] = max(a[1], z)
        for (x, y), (z0, z1) in col.items():
            for z in range(z0, z1 + 1): cells.add((x, y, z))
        field = LR.NormalField(cells)
        vn = []
        for k, p in enumerate(W):
            n = field.at((p.x, p.y, p.z))
            if n is None: n = fcen[k // 4][1] * sgn
            vn.append(tuple(float(t) for t in n))
        LR.set_smooth_normals(me, vn)
        print('normals', ob.name, len(cells), 'cells')

if SPLIT:
    assert SHADE == 'lightdetail'
    sj = json.load(open(os.path.join(PDIR, 'torso_split_%s.json' % SPLIT)))
    torso = bpy.data.objects.new('M04_torso', None); sc.collection.objects.link(torso)      # the turntable root: an empty at the body axis
    torso.location = (0.0, 0.0, float(LEN))
    for ob, loc in ((head, (0.0, DY, DZ)), (arms, (0.0, 0.0, DZ)), (legs, (0.0, 0.0, 0.0))):
        ob.parent = torso; ob.location = loc
    def mk_empty(name, y, z):        # world position of a joint (z given in the torso system, + LEN)
        e = bpy.data.objects.new(name, None); e.empty_display_size = 2; sc.collection.objects.link(e); e.location = (0.0, y, z + LEN); e.rotation_mode = 'XYZ'; return e
    def adopt(child, parent):        # re-parent, rest pose unchanged (parent inverse = inverse of the parent's rest matrix)
        bpy.context.view_layer.update(); M = child.matrix_world.copy()
        child.parent = parent; child.matrix_parent_inverse = parent.matrix_world.inverted(); child.matrix_basis = M
    for o_ in T.values(): o_.location = (0.0, 0.0, float(LEN))      # the torso blocks sit at the (raised) root, like the old torso mesh did
    SY = sj['spine_y']
    j_hips = mk_empty('j_hips', 0.0, -101.5); adopt(j_hips, torso)       # M04-DESIGNED (hip joint Z -101.5): pelvis = the shorts; the hips fold here, the thighs stay
    adopt(G['shorts'], j_hips)
    j_belt = mk_empty('j_belt', SY, sj['belt_pivot_z']); adopt(j_belt, j_hips)
    if SPLIT == 'A':
        adopt(T['torso_whole'], j_belt); top = j_belt
    else:
        last = j_belt
        if SPLIT[0] == 'B': adopt(T['torso_belly'], j_belt)
        else:
            for s_ in sorted(sj['slabs'], key=lambda s: s['name']):     # slab0 (lowest) first
                if s_['pivot_z'] is None: adopt(T[s_['name']], j_belt)
                else:
                    jk = mk_empty('j_' + s_['name'][6:], SY, s_['pivot_z']); adopt(jk, last); adopt(T[s_['name']], jk); last = jk
        j_chest = mk_empty('j_chest', SY, sj['chest_pivot_z']); adopt(j_chest, last); adopt(T['torso_chest'], j_chest); top = j_chest
    j_arms = mk_empty('j_arms', 0.0, -(json.load(open(os.path.join(PDIR, 'arms_art.json')))['pivots']['upperL'][1] + 16.5));      # the shoulder row + 16.5: -60.5 on M04 / M44, -58.5 F44, -55.5 M00 / F00
    adopt(j_arms, top); adopt(arms, j_arms)     # joint at the shoulders: lets a pose keep the arms hanging
    adopt(head, top)
else:
    for ob, loc in ((head, (0.0, DY, DZ)), (arms, (0.0, 0.0, DZ)), (legs, (0.0, 0.0, 0.0))):
        ob.parent = torso; ob.location = loc
    torso.rotation_mode = 'XYZ'; torso.location = (0.0, 0.0, float(LEN))
if OUT: bpy.ops.wm.save_as_mainfile(filepath=os.path.join(PDIR, OUT))
else:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(PDIR, 'lifter_%s_L%d%s%s.blend' % (SHADE, LEN, ('_' + ARMS) if ARMS else '', ('_split' + SPLIT) if SPLIT else '')))
    if SHADE == 'drawn' and LEN == 0 and not ARMS and not SPLIT: bpy.ops.wm.save_as_mainfile(filepath=os.path.join(PDIR, 'lifter.blend'))
print('objects', sorted(o.name for o in bpy.data.objects))



