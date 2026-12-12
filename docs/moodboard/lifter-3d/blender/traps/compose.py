# traps/compose.py: blender -b -P traps/compose.py -- out.png y0 y1 pose_angle [pose_angle ...] : rows = pose_angle, left base3, right base4 (crop y0..y1 of the 560 px frames)
import bpy, os, sys
import numpy as np
A = sys.argv[sys.argv.index('--') + 1:]; out, y0, y1 = A[0], int(A[1]), int(A[2]); here = os.path.dirname(os.path.abspath(__file__))
def load(p):
    im = bpy.data.images.load(p); w, h = im.size; x = np.array(im.pixels[:], np.float32).reshape(h, w, 4)[::-1]; bpy.data.images.remove(im); return x
rows = []
for k in A[3:]:
    a = load(os.path.join(here, 'frames_base3', k + '.png'))[y0:y1, 40:520]; b = load(os.path.join(here, 'frames_base4', k + '.png'))[y0:y1, 40:520]
    rows.append(np.concatenate([a, np.ones((y1 - y0, 6, 4), np.float32) * [0, 0, 0, 1], b], 1))
img = np.concatenate(rows, 0); h, w = img.shape[:2]
im = bpy.data.images.new('o', w, h, alpha=True); im.pixels = img[::-1].ravel(); im.file_format = 'PNG'; im.filepath_raw = out; im.save()
