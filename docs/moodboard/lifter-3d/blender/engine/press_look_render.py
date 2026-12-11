# engine/press_look_render.py: renders one press look job (variant + body) from tracks_look/<variant>_<body>.json on lifter_base3.blend, LIGHT + DETAILS like lift_render.py. Every part of the M04 mesh is stretched
# to the part box of the body (per part, per axis) and posed with fk.py's matrices of that body. Angles 0, 45, 90; 24 frames. Output engine/frames_look/<variant>_<body>/f<frame>_<angle>.png
# Run: blender -b -P engine/press_look_render.py -- bar M44
import bpy, json, math, os, sys, time
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(HERE); sys.path.insert(0, HERE); sys.path.insert(0, BLD)
import fk, checks, gear, light_render as LR
_a = sys.argv[sys.argv.index('--') + 1:]; var, body = _a[:2]
art = json.load(open(os.path.join(BLD, 'art.json'))); rgbc = lambda g, i: tuple(art['rgb'][str(g)][i]); ink = rgbc(0, 0)
ANGLES = tuple(int(x) for x in _a[2].split(',')) if len(_a) > 2 else (0, 45, 90); R = 176; ZC = -73; SC = 4
LADS = [{'ladder': [rgbc(1, i) for i in range(5)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(2, i) for i in range(4)], 'mid': 2, 'tone_idx': [1, 2, 3, 3]},
        {'ladder': [rgbc(0, i) for i in (8, 13, 21, 23, 24)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(0, i) for i in (0x06, 0x09, 0x0a, 0x10, 0x14)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [rgbc(0, i) for i in (0x03, 0x05, 0x07, 0x0c, 0x11)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [(84, 90, 108), (122, 128, 146), gear.STEEL, (212, 216, 226), (240, 242, 248)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [(30, 30, 40), (44, 44, 58), gear.PLATE, (88, 88, 106), (120, 120, 140)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]
sk04 = fk.load_skeleton('M04'); skb = fk.load_skeleton(body); PM = checks.partmap('base3')
tr = json.load(open(os.path.join(HERE, 'tracks_look', var + '_' + body + '.json'))); gtype = 'bar' if tr['implement'] in ('bar', 'bar_short') else 'dumbbell'
import solve
poses = [solve.track_pose(f) for f in tr['frames']]
def mat(M):
    from mathutils import Matrix
    return Matrix([list(r) for r in M])
def box(sk, name, side):
    p = sk['parts'][name]; b = p.get('mesh_box', p['box']); lo = np.array([b['x'][0], b['y'][0], b['z'][0]], float); hi = np.array([b['x'][1], b['y'][1], b['z'][1]], float)
    if side == 'R' and p['sides'] == 2: lo, hi = np.array([-hi[0], lo[1], lo[2]]), np.array([-lo[0], hi[1], hi[2]])
    return lo, hi
def stretch(k):
    name, side = (k[:-2], k[-1]) if k[-2:] in ('_L', '_R') else (k, 'L'); a0, a1 = box(sk04, name, side); b0, b1 = box(skb, name, side)
    s = (b1 - b0) / np.maximum(a1 - a0, 1e-6); A = np.eye(4); A[:3, :3] = np.diag(s); A[:3, 3] = (b0 + b1) / 2 - s * (a0 + a1) / 2; return A
st = {}
def setter(b):
    O = bpy.data.objects
    if not st:
        turn = bpy.data.objects.new('turn', None); bpy.context.scene.collection.objects.link(turn); st['turn'] = turn; bpy.context.view_layer.update()
        st['rest'] = {k: np.array(O[o].matrix_world) for k, o in PM.items()}; st['A'] = {k: stretch(k) for k in PM}
        for k, o in PM.items(): O[o].parent = None; O[o].matrix_world = mat(st['rest'][k]); O[o].parent = turn
        st['gear'] = {n: f() for n, f in (('bar', gear.make_barbell), ('db_L', lambda: gear.make_dumbbell('db_L')), ('db_R', lambda: gear.make_dumbbell('db_R')))}
        for g in st['gear'].values(): g.parent = turn
    i = st.get('i', 0); st['i'] = i + 1; Rk = fk.fk(skb, poses[i], limits='off')
    for k, o in PM.items(): O[o].matrix_basis = mat(Rk['parts'][k] @ st['A'][k] @ st['rest'][k])
    for n, g in st['gear'].items(): g.hide_render = g.hide_viewport = True
    if gtype == 'bar':
        M, _ = checks.place_bar(Rk['fist']['L'], Rk['fist']['R']); g = st['gear']['bar']; g.matrix_basis = mat(M); g.hide_render = g.hide_viewport = False
    else:
        for s in 'LR':
            g = st['gear']['db_' + s]; g.matrix_basis = mat(Rk['hand_frame'][s] @ fk.trans(skb['J']['wrist_' + s] + checks.GRIPS[s])); g.hide_render = g.hide_viewport = False
    bpy.context.view_layer.update()
out = os.path.join(HERE, 'frames_look', var + '_' + body); os.makedirs(out, exist_ok=True); t0 = time.time()
stt = LR.render_lit(os.path.join(BLD, 'lifter_base3.blend'), ANGLES, out, rotate=['turn'], cam={'loc': (0, -300, ZC + 10.0), 'ortho': R}, res=(R, R), ramps=[], ink=ink, ladders=LADS,
                    poses=[('f%02d' % i, setter) for i in range(len(poses))], scale=SC)
print('RENDER %-8s %s %.1f s for %d frames' % (var, body, time.time() - t0, stt['frames']), flush=True)
