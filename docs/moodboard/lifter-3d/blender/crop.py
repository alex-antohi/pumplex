# crop.py: blender -b -P crop.py -- out x0 y0 x1 y1 zoom img1 img2 ...   (px of the 640 frames; side by side)
import bpy, sys, numpy as np
def load(p):
    img = bpy.data.images.load(p); w, h = img.size; a = np.rint(np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1] * 255).astype(np.uint8); bpy.data.images.remove(img); return a
A = sys.argv[sys.argv.index('--') + 1:]; out = A[0]; x0, y0, x1, y1, z = map(int, A[1:6])
o = np.concatenate([np.repeat(np.repeat(load(p)[y0:y1, x0:x1], z, 0), z, 1) for p in A[6:]], axis=1)
o[o[..., 3] == 0] = (246, 242, 250, 255)
img = bpy.data.images.new('o', o.shape[1], o.shape[0], alpha=True); img.pixels = (o[::-1].astype(np.float32) / 255).ravel(); img.file_format = 'PNG'; img.filepath_raw = out; img.save()
