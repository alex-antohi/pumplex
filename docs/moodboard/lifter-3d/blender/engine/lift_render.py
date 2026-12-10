# engine/lift_render.py: STEP 0.5. Renders engine tracks (engine/tracks/<key>_M04.json) on lifter_base3.blend in LIGHT + DETAILS (light_render.render_lit with ladders, as render_lifter.py / animate.py),
# 24 frames per rep at 0, 45, 90, 135 degrees, 176 x 176 px, 4x. Parts are posed with fk.py's part matrices (no old rig). Output: engine/frames/<key>/f<frame 00..11>_<angle 000>.png
# Run: blender -b -P engine/lift_render.py -- key [key ...]
import bpy, json, math, os, sys, time
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(HERE); sys.path.insert(0, HERE); sys.path.insert(0, BLD)
import fk, solve, checks, gear, light_render as LR
keys = sys.argv[sys.argv.index('--') + 1:]
art = json.load(open(os.path.join(BLD, 'art.json'))); rgbc = lambda g, i: tuple(art['rgb'][str(g)][i]); ink = rgbc(0, 0)
ANGLES = (0, 45, 90, 135); R = 176; ZC = -73; SC = 4
LADS = [{'ladder': [rgbc(1, i) for i in range(5)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(2, i) for i in range(4)], 'mid': 2, 'tone_idx': [1, 2, 3, 3]},
        {'ladder': [rgbc(0, i) for i in (8, 13, 21, 23, 24)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(0, i) for i in (0x06, 0x09, 0x0a, 0x10, 0x14)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [rgbc(0, i) for i in (0x03, 0x05, 0x07, 0x0c, 0x11)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [(84, 90, 108), (122, 128, 146), gear.STEEL, (212, 216, 226), (240, 242, 248)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [(30, 30, 40), (44, 44, 58), gear.PLATE, (88, 88, 106), (120, 120, 140)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]
sk = fk.load_skeleton('M04'); PM = checks.partmap('base3')
def mat(M):
    from mathutils import Matrix
    return Matrix([list(r) for r in M])
st = {}
def make_setter(poses, gtype):
    def setter(b):
        O = bpy.data.objects
        if not st:
            turn = bpy.data.objects.new('turn', None); bpy.context.scene.collection.objects.link(turn); st['turn'] = turn; bpy.context.view_layer.update()
            st['rest'] = {k: np.array(O[o].matrix_world) for k, o in PM.items()}
            for k, o in PM.items(): O[o].parent = None; O[o].matrix_world = mat(st['rest'][k]); O[o].parent = turn
            st['gear'] = {n: f() for n, f in (('bar', gear.make_barbell), ('bar_short', gear.make_bar_short), ('db_L', lambda: gear.make_dumbbell('db_L')), ('db_R', lambda: gear.make_dumbbell('db_R')))}
            for g in st['gear'].values(): g.parent = turn
        i = st.get('i', 0); R_ = poses[i]; st['i'] = i + 1; Rk = fk.fk(sk, R_, limits='off')
        for k, o in PM.items(): O[o].matrix_basis = mat(Rk['parts'][k] @ st['rest'][k])
        for n, g in st['gear'].items(): g.hide_render = g.hide_viewport = True
        if gtype in ('bar', 'bar_short'):
            M, _ = checks.place_bar(Rk['fist']['L'], Rk['fist']['R']); g = st['gear'][gtype]; g.matrix_basis = mat(M); g.hide_render = g.hide_viewport = False
        else:
            for s in 'LR':
                g = st['gear']['db_' + s]; g.matrix_basis = mat(Rk['parts']['hand_' + s] @ fk.trans(sk['J']['wrist_' + s] + checks.GRIPS[s])); g.hide_render = g.hide_viewport = False
        bpy.context.view_layer.update()
    return setter
for key in keys:
    tr = json.load(open(os.path.join(HERE, 'tracks', key + '_M04.json')))
    lift = solve.load_lift(os.path.join(solve.LIFTS_DIR, tr['lift'] + '.json'), tr.get('variant'))
    poses = [solve.track_pose(f) for f in tr['frames']]; out = os.path.join(HERE, 'frames', key); os.makedirs(out, exist_ok=True); st.clear(); t0 = time.time()
    stt = LR.render_lit(os.path.join(BLD, 'lifter_base3.blend'), ANGLES, out, rotate=['turn'], cam={'loc': (0, -300, ZC + float(tr.get('checks', {}).get('frame_shift_px', 0.0))), 'ortho': R}, res=(R, R), ramps=[], ink=ink, ladders=LADS,
                        poses=[('f%02d' % i, make_setter(poses, lift['implement']['type'])) for i in range(len(poses))], scale=SC)
    print('RENDER %-14s %.1f s for %d frames' % (key, time.time() - t0, stt['frames']), flush=True)
