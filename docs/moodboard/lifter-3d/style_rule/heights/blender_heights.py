# Blender side of make.py: blender -b -P blender_heights.py -- <key> [<key> ...]
# The scene, camera, light and outline are the check page's (../render/blender_render.py, imported, not copied); only the front view is rendered.
import os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(HERE), 'render'))

argv = sys.argv
sys.argv = argv[:argv.index('--') + 1]          # blender_render renders the keys after '--' on import: give it none
import blender_render as BR                     # noqa: E402
sys.argv = argv

for code in argv[argv.index('--') + 1:]:
    top = BR.build_scene(os.path.join(HERE, 'work', code + '.npz'))
    blend = os.path.join(HERE, 'work', code + '.blend')
    BR.bpy.ops.wm.save_as_mainfile(filepath=blend)
    extra = max(0, top + 2 - BR.CLIP_TOP)
    high = BR.SIZE + extra
    BR.LR.render_lit(blend, [0, 45, 90], os.path.join(HERE, 'frames', code), rotate=['root'], cam={'loc': (0, -300, BR.Z_CENTRE + extra / 2), 'ortho': high},
                     res=(BR.SIZE, high), ramps=None, ink=BR.rgb(0, 0), ladders=list(BR.LADDERS.values()), poses=[('stand', None)], scale=BR.SCALE)
    print('RENDERED', code, flush=True)
