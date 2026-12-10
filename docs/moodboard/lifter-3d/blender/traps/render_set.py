# traps/render_set.py: renders a blend (lifter_base3.blend or lifter_base4.blend) in the 5 poses x angles with light_render.render_lit (LIGHT + DETAILS, the engine's ladders).
# Run: blender -b -P traps/render_set.py -- <blend name> <outdir name> <res> <zc> <scale> <angles a,b,c> [poses a,b]
# Parts are posed with fk.py's part matrices (as engine/lift_render.py). In base4 the two trap parts are SKINNED (trap_fk.py): chest matrix <-> scapula matrix by a per-vertex weight.
import bpy, json, math, os, sys, time
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(HERE); ENG = os.path.join(BLD, 'engine')
sys.path.insert(0, ENG); sys.path.insert(0, BLD); sys.path.insert(0, HERE)
import fk, checks, gear, light_render as LR, trap_fk, trap_poses
a = sys.argv[sys.argv.index('--') + 1:]
BLEND, OUT, RES, ZC, SC = a[0], a[1], int(a[2]), float(a[3]), int(a[4]); ANGLES = [int(t) for t in a[5].split(',')]
ONLY = a[6].split(',') if len(a) > 6 else [k for k, _ in trap_poses.POSE_NAMES]
art = json.load(open(os.path.join(BLD, 'art.json'))); rgbc = lambda g, i: tuple(art['rgb'][str(g)][i]); ink = rgbc(0, 0)
LADS = [{'ladder': [rgbc(1, i) for i in range(5)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(2, i) for i in range(4)], 'mid': 2, 'tone_idx': [1, 2, 3, 3]},
        {'ladder': [rgbc(0, i) for i in (8, 13, 21, 23, 24)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(0, i) for i in (0x06, 0x09, 0x0a, 0x10, 0x14)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [rgbc(0, i) for i in (0x03, 0x05, 0x07, 0x0c, 0x11)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]
sk = fk.load_skeleton('M04'); PM = checks.partmap('base3')
POSES = trap_poses.make_poses()
def mat(M):
    from mathutils import Matrix
    return Matrix([list(r) for r in M])
st = {}
def setter_for(key):
    def setter(b):
        O = bpy.data.objects
        if not st:
            turn = O.new('turn', None); bpy.context.scene.collection.objects.link(turn); st['turn'] = turn; bpy.context.view_layer.update()
            st['rest'] = {k: np.array(O[o].matrix_world) for k, o in PM.items()}
            st['trap'] = {}
            for s in 'LR':
                if 'trap_' + s in O:
                    ob = O['trap_' + s]; me = ob.data; n = len(me.vertices); v = np.zeros(n * 3); me.vertices.foreach_get('co', v); v = v.reshape(-1, 3)
                    M = np.array(ob.matrix_world); v = v @ M[:3, :3].T + M[:3, 3]
                    nn = np.array([list(c.vector) for c in me.corner_normals]); lv = np.array([l.vertex_index for l in me.loops]); vn = np.zeros((n, 3)); vn[lv] = nn
                    vn = vn @ M[:3, :3].T
                    st['trap'][s] = {'ob': ob, 'v': v, 'n': vn, 'prm': tuple(ob['trap_params'])}
            st["blade"] = {}
            for s in "LR":
                if "blade_" + s in O:
                    ob = O["blade_" + s]; me = ob.data; n = len(me.vertices); v = np.zeros(n * 3); me.vertices.foreach_get("co", v); v = v.reshape(-1, 3); M = np.array(ob.matrix_world); v = v @ M[:3, :3].T + M[:3, 3]
                    st["blade"][s] = {"ob": ob, "v": v, "w": np.array([d.value for d in me.attributes["blade_w"].data]), "g": np.array([d.value for d in me.attributes["blade_g"].data])}
            for k, o in PM.items(): O[o].parent = None; O[o].matrix_world = mat(st['rest'][k]); O[o].parent = turn
            for s, t in st["blade"].items(): t["ob"].parent = None; t["ob"].matrix_world = mat(np.eye(4)); t["ob"].parent = turn
            for s, t in st['trap'].items(): t['ob'].parent = None; t['ob'].matrix_world = mat(np.eye(4)); t['ob'].parent = turn
        Rk = fk.fk(sk, POSES[key], limits='off')
        for k, o in PM.items(): O[o].matrix_basis = mat(Rk['parts'][k] @ st['rest'][k])
        for s, t in st['trap'].items():
            sv = POSES[key].get('scapula_' + s, {}); e = sv.get('elevation_depression', 0.0)
            Mt = trap_fk.trap_bone(Rk['parts']['chest'], s, e, sv.get('protraction_retraction', 0.0), sv.get('upward_rotation', 0.0), sk['J']['scapula_' + s])
            v2, n2 = trap_fk.deform(t['v'], t['n'], t['prm'], Rk['parts']['chest'], Mt, e)
            me = t['ob'].data; me.vertices.foreach_set('co', v2.ravel()); me.update()
            lv = [l.vertex_index for l in me.loops]; me.normals_split_custom_set([tuple(n2[i]) for i in lv])
        for s, t in st["blade"].items():
            sv = POSES[key].get("scapula_" + s, {}); Mb, c = trap_fk.blade_bone(Rk["parts"]["chest"], s, sv.get("elevation_depression", 0.0), sv.get("protraction_retraction", 0.0), sv.get("upward_rotation", 0.0))
            v2 = trap_fk.blade_deform(t["v"], t["w"], t["g"], Rk["parts"]["chest"], Mb, c); t["ob"].data.vertices.foreach_set("co", v2.ravel()); t["ob"].data.update()
        bpy.context.view_layer.update()
    return setter
t0 = time.time()
stt = LR.render_lit(os.path.join(BLD, BLEND), ANGLES, os.path.join(BLD, 'traps', OUT), rotate=['turn'], cam={'loc': (0, -300, ZC), 'ortho': RES}, res=(RES, RES), ramps=[], ink=ink, ladders=LADS,
                    poses=[(k, setter_for(k)) for k in ONLY], scale=SC)
print('RENDER %s %.1f s %d frames' % (BLEND, time.time() - t0, stt['frames']), flush=True)
