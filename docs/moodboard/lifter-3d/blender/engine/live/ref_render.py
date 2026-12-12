# engine/live/ref_render.py: Blender's own LIGHT + DETAILS frames for the reference poses (poses_ref.json, made by make_ref_poses.mjs), via light_render.render_lit, 1 art px = 1 render px (160 x 160).
# Run (ONE Blender at a time):  blender -b -P ref_render.py [-- poses_file [name_filter]]
# Writes ref/<name>_<angle>.png (the final look) and ref/dump/<name>_<angle>_{lig,up}.f32 (the raw Cycles light / up passes, red channel) + _col.u8 (the flat colour pass, rgba) for diagnosing the live renderer. ref/times.json.
import bpy, json, os, sys, time
import numpy as np
from mathutils import Matrix
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(os.path.dirname(HERE)); sys.path.insert(0, BLD)
import light_render as LR
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
pfile = args[0] if args else 'poses_ref.json'; filt = args[1] if len(args) > 1 else ''
meta = json.load(open(os.path.join(HERE, 'M04_voxels.json'))); look = meta['look']; poses = json.load(open(os.path.join(HERE, pfile)))
LADS = [{'ladder': [tuple(c) for c in L['ladder']], 'mid': L['mid'], 'tone_idx': L['tone_idx']} for L in look['ladders']]
REFDIR = os.environ.get('REF_DIR', 'ref'); SAMPLES = int(os.environ.get('REF_SAMPLES', '24')); SEED = int(os.environ.get('REF_SEED', '0'))      # the real reference is 24 samples, seed 0; the others measure Cycles' own noise
os.makedirs(os.path.join(HERE, REFDIR, 'dump'), exist_ok=True); times = {}
def make_setter(t):
    def setter(b):
        b.context.scene.cycles.seed = SEED; b.context.view_layer.update(); root = b.data.objects['M04_torso']; W0 = {}
        for p in meta['parts']: o = b.data.objects[p['blend_object']]; W0[p['name']] = (o, np.array(o.matrix_world))
        M = {p['name']: np.array(t['parts'][p['fk_part']]) for p in meta['parts']}
        for name, (o, W) in W0.items():
            o.parent = None; o.matrix_world = Matrix((M[name] @ W).tolist())
        b.context.view_layer.update()
        for name, (o, W) in W0.items():
            o.parent = root; o.matrix_parent_inverse = root.matrix_world.inverted()
        b.context.view_layer.update()
    return setter
rec = []; _old = LR._load
def _l(p): a = _old(p); rec.append(a); return a
LR._load = _l
for t in poses:
    if filt and filt not in t['name']: continue
    t0 = time.time(); del rec[:]
    LR.render_lit(os.path.join(BLD, 'lifter_base3.blend'), [t['angle']], os.path.join(HERE, REFDIR), rotate=['M04_torso'], cam={'loc': (0, -300, -73), 'ortho': 160}, res=(160, 160), ramps=[], ink=tuple(look['ink']),
                  ladders=LADS, poses=[(t['name'], make_setter(t))], scale=1, samples=SAMPLES)
    tag = '%s_%03d' % (t['name'], t['angle']); d = os.path.join(HERE, REFDIR, 'dump', tag)
    np.asarray(rec[1][..., 0], np.float32).tofile(d + '_lig.f32'); np.asarray(rec[2][..., 0], np.float32).tofile(d + '_up.f32'); np.rint(rec[0] * 255).astype(np.uint8).tofile(d + '_col.u8')
    times[tag] = time.time() - t0; print('REF', tag, 'seconds', round(times[tag], 1))
json.dump(times, open(os.path.join(HERE, REFDIR, 'times.json'), 'w'))
