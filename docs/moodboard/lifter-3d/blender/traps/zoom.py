# traps/zoom.py: blender -b -P traps/zoom.py -- out.png name x0 x1 y0 y1 factor : base3 | base4 crop of a 560 px frame, nearest-enlarged
import bpy, os, sys
import numpy as np
A = sys.argv[sys.argv.index('--') + 1:]; out, name = A[0], A[1]; x0, x1, y0, y1, f = [int(t) for t in A[2:7]]; here = os.path.dirname(os.path.abspath(__file__))
def load(p):
    im = bpy.data.images.load(p); w, h = im.size; x = np.array(im.pixels[:], np.float32).reshape(h, w, 4)[::-1]; bpy.data.images.remove(im); return x
a = load(os.path.join(here, 'frames_base3', name + '.png'))[y0:y1, x0:x1]; b = load(os.path.join(here, 'frames_base4', name + '.png'))[y0:y1, x0:x1]
img = np.concatenate([a, np.zeros((y1 - y0, 4, 4), np.float32) + [0, 0, 0, 1], b], 1); img = np.repeat(np.repeat(img, f, 0), f, 1); h, w = img.shape[:2]
im = bpy.data.images.new('o', w, h, alpha=True); im.pixels = img[::-1].ravel(); im.file_format = 'PNG'; im.filepath_raw = out; im.save()
