# check_trunk.py: crack check of the torso split on the TRUNK ONLY (chest, belly / slabs + hidden pieces, shorts; head, arms, legs hidden), so arm gaps do not count.
# Run: blender -b -P check_trunk.py -- KEY [KEY ...]     poses = split_poses.POSES, angles 0 45 90 135 (the 4 angles of the test page), 1 art px = 1 render px, emission, no light.
# A crack = a transparent px (a) enclosed by the trunk silhouette, or (b) with trunk px above AND below it within 12 px in its column (a wedge that opened between two blocks and is open to the outside),
# or (c) the same left / right in its row. Only pixels in the JOINT ZONES count (within 30 px sideways and 12 px up / down of the screen position of each spine joint: belt, fan joints, chest), so the neck socket
# (head hidden) and the shape of the figure itself do not. The brief: no transparent pixel inside the silhouette.
import bpy, os, sys, math, json
import numpy as np
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
import split_poses as SP
HIDE = ('M04_head', 'upper_', 'fore_', 'hand_', 'shoulder_', 'thigh_', 'shin_', 'shoe_')
def holes(a):
    free = ~a; seen = np.zeros_like(free); st = [(0, 0)]; seen[0, 0] = True
    while st:
        y, x = st.pop()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            Y, X = y + dy, x + dx
            if 0 <= Y < free.shape[0] and 0 <= X < free.shape[1] and free[Y, X] and not seen[Y, X]: seen[Y, X] = True; st.append((Y, X))
    return free & ~seen
def sandwich(a, k=12, axis=0):
    s = a if axis == 0 else a.T; out = np.zeros_like(s)
    for x in range(s.shape[1]):
        c = s[:, x]; ys = np.where(c)[0]
        if len(ys) < 2: continue
        for y0, y1 in zip(ys[:-1], ys[1:]):
            if 1 < y1 - y0 <= k + 1: out[y0 + 1:y1, x] = True
    return out if axis == 0 else out.T
def run(key):
    bpy.ops.wm.open_mainfile(filepath=os.path.join(here, 'lifter_lightdetail_L16_U2_F0_split%s.blend' % key))
    sc = bpy.context.scene
    for o in bpy.data.objects:
        if o.name.startswith(HIDE): o.hide_render = True
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 1; sc.cycles.use_denoising = False; sc.render.filter_size = 0.0
    sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = 160; sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'; sc.view_settings.view_transform = 'Standard'; sc.display_settings.display_device = 'sRGB'
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = 160; cam.location = (0, -300, -73); cam.rotation_euler = (math.pi / 2, 0, 0); cam.data.clip_start = 1; cam.data.clip_end = 600
    tmp = os.path.join(here, '_trunk_%s.png' % key); sc.render.filepath = tmp; res = {}
    for pose, _ in SP.POSES:
        SP.apply(bpy, pose, key[0])
        for ang in (0, 45, 90, 135):
            bpy.data.objects['M04_torso'].rotation_euler = (0, 0, math.radians(ang))
            bpy.ops.render.render(write_still=True)
            img = bpy.data.images.load(tmp); a = np.array(img.pixels[:], dtype=np.float32).reshape(160, 160, 4)[::-1][..., 3] > 0.5; bpy.data.images.remove(img)
            bpy.context.view_layer.update(); zone = np.zeros_like(a)
            for o in bpy.data.objects:
                if o.name in ('j_belt', 'j_chest') or o.name.startswith('j_slab'):
                    p = o.matrix_world.translation; c, r = int(round(80 + p.x)), int(round(80 - (p.z + 73)))
                    zone[max(r - 12, 0):r + 13, max(c - 30, 0):c + 31] = True
            h = holes(a) & zone; v = sandwich(a, axis=0) & ~a & zone; hz = sandwich(a, axis=1) & ~a & zone
            if os.environ.get('TRUNK_DEBUG') and '%s_%d' % (pose, ang) in os.environ['TRUNK_DEBUG'].split(','):     # picture: grey = trunk, red = crack px, blue = zone edge
                vis = np.full((160, 160, 4), 255, np.uint8); vis[a] = (150, 150, 150, 255); vis[(v | hz | h)] = (255, 0, 0, 255)
                im2 = bpy.data.images.new('d', 160, 160, alpha=True); im2.pixels = (vis[::-1].astype(np.float32) / 255).ravel(); im2.file_format = 'PNG'; im2.filepath_raw = os.path.join(here, '_t', 'tr_%s_%s_%03d.png' % (key, pose, ang)); im2.save()
            res[(pose, ang)] = (int(h.sum()), int(v.sum()), int(hz.sum()), int(a.sum()))
    os.remove(tmp); return res
for key in sys.argv[sys.argv.index('--') + 1:]:
    r = run(key); bad = {'%s_%03d' % k: v[:3] for k, v in r.items() if any(v[:3])}
    print('TRUNK %s cracks (enclosed, vertical sandwich, horizontal sandwich) px, poses with any: %s' % (key, bad if bad else 'NONE'))
    print('TRUNK %s total crack px %d' % (key, sum(sum(v[:3]) for v in r.values())))
