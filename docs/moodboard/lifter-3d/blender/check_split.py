# check_split.py: checks of the torso split frames. Run: blender -b -P check_split.py -- KEY [KEY ...]
# 1. rest pose vs frames_lifter_lightdetail_base/stand_<ang>.png (all angles found): differing px
# 2. holes: transparent px enclosed by the silhouette (not reachable from the frame border) in every pose / angle
import bpy, os, sys, glob
import numpy as np
here = os.path.dirname(os.path.abspath(__file__))
def load(p):
    img = bpy.data.images.load(p); w, h = img.size; a = np.rint(np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1] * 255).astype(np.uint8); bpy.data.images.remove(img); return a
def holes(a):
    free = a[..., 3] == 0; seen = np.zeros_like(free); st = [(0, 0)]; seen[0, 0] = True
    while st:
        y, x = st.pop()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            Y, X = y + dy, x + dx
            if 0 <= Y < free.shape[0] and 0 <= X < free.shape[1] and free[Y, X] and not seen[Y, X]: seen[Y, X] = True; st.append((Y, X))
    return int(np.sum(free & ~seen))
for key in [a for a in sys.argv[sys.argv.index('--') + 1:]]:
    d = os.path.join(here, 'frames_lifter_split_' + key); files = sorted(glob.glob(os.path.join(d, '*.png')))
    diff = {}; hl = {}
    for f in files:
        n = os.path.basename(f)[:-4]; pose, ang = n.rsplit('_', 1)
        a = load(f)
        sm = a[2::4, 2::4]                      # the 4x nearest scale-up -> 1 px per art px
        h = holes(sm)
        if h: hl[n] = h
        if pose == 'rest':
            b = os.path.join(here, 'frames_lifter_lightdetail_base', 'stand_%s.png' % ang)
            if os.path.exists(b): diff[ang] = int(np.any(a != load(b), axis=2).sum() // 16)
    print('CHECK %s frames %d' % (key, len(files)))
    print('CHECK %s rest vs base, differing art px per angle:' % key, {k: v for k, v in diff.items()}, 'TOTAL', sum(diff.values()))
    base = {n.split('_')[1]: v for n, v in hl.items() if n.startswith('rest_')}      # holes the rest pose already has (gap between arm and torso): not cracks
    net = {n: v - base.get(n.split('_')[1], 0) for n, v in hl.items() if v - base.get(n.split('_')[1], 0) > 0}
    print('CHECK %s enclosed holes (art px), all poses/angles:' % key, 'rest-pose holes %s' % base, 'NEW holes in poses: %s' % (net if net else 'none'))
