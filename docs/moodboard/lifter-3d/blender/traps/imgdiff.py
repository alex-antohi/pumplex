# traps/imgdiff.py: blender -b -P traps/imgdiff.py -- dirA dirB : pixel diff of every same-named png
import bpy, os, sys
import numpy as np
a, b = sys.argv[sys.argv.index('--') + 1:][:2]
def load(p):
    im = bpy.data.images.load(p); w, h = im.size; x = np.array(im.pixels[:], np.float32).reshape(h, w, 4); bpy.data.images.remove(im); return np.rint(x * 255).astype(np.uint8)
tot = 0
for f in sorted(os.listdir(a)):
    if f.endswith('.png') and os.path.exists(os.path.join(b, f)) and not f.startswith('_'):
        A, B = load(os.path.join(a, f)), load(os.path.join(b, f)); d = np.any(A != B, axis=2); s = 4 if A.shape[0] > 600 else 1
        ys, xs = np.nonzero(d); tot += int(d.sum()); print('DIFF', f, int(d.sum()), 'px', ('bbox x %d..%d y %d..%d' % (xs.min(), xs.max(), ys.min(), ys.max())) if d.any() else '')
print('DIFFTOTAL', tot)
