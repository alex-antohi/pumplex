# engine/live/ref_render.py: Blender's own LIGHT + DETAILS frames for the test poses (poses.json), via light_render.render_lit, 1 art px = 1 render px (160 x 160).
# Run: blender -b -P ref_render.py   (does not need the base open: render_lit opens lifter_base3.blend itself). Writes ref/<name>_<angle>.png and ref/times.json
import bpy, json, os, sys, time
import numpy as np
from mathutils import Matrix
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(os.path.dirname(HERE)); sys.path.insert(0, BLD)
import light_render as LR
meta = json.load(open(os.path.join(HERE, 'M04_voxels.json'))); look = meta['look']; poses = json.load(open(os.path.join(HERE, 'poses.json')))
LADS = [{'ladder': [tuple(c) for c in L['ladder']], 'mid': L['mid'], 'tone_idx': L['tone_idx']} for L in look['ladders']]
os.makedirs(os.path.join(HERE, 'ref'), exist_ok=True); times = {}
def make_setter(t):
    def setter(b):
        b.context.view_layer.update(); root = b.data.objects['M04_torso']; W0 = {}
        for p in meta['parts']: o = b.data.objects[p['blend_object']]; W0[p['name']] = (o, np.array(o.matrix_world))
        M = {p['name']: np.array(t['parts'][p['fk_part']]) for p in meta['parts']}
        for name, (o, W) in W0.items():
            o.parent = None; o.matrix_world = Matrix((M[name] @ W).tolist())
        b.context.view_layer.update()
        for name, (o, W) in W0.items():
            o.parent = root; o.matrix_parent_inverse = root.matrix_world.inverted()
        b.context.view_layer.update()
    return setter
for t in poses:
    t0 = time.time()
    LR.render_lit(os.path.join(BLD, 'lifter_base3.blend'), [t['angle']], os.path.join(HERE, 'ref'), rotate=['M04_torso'], cam={'loc': (0, -300, -73), 'ortho': 160}, res=(160, 160), ramps=[], ink=tuple(look['ink']),
                  ladders=LADS, poses=[(t['name'], make_setter(t))], scale=1)
    times[t['name']] = time.time() - t0; print('REF', t['name'], 'seconds', round(times[t['name']], 1))
json.dump(times, open(os.path.join(HERE, 'ref', 'times.json'), 'w'))
