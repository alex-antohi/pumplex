# engine/grip_render.py (round 5 G5): render one look of the grip page: blender -b -P grip_render.py -- gl_<mode>_<key> M04 <angles>. The mode is read from the variant name and set in memory (grip_modes), then press_look_render.py runs.
import os, sys, runpy
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import grip_modes
var = sys.argv[sys.argv.index('--') + 1]; grip_modes.apply(var.split('_')[1]); runpy.run_path(os.path.join(HERE, 'press_look_render.py'), run_name='__main__')
