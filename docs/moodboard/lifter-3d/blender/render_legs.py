# render_legs.py: renders legs.blend 24 angles (1 voxel = 1 px, 64 x 64) + the bent-knee test pose at 90 (96 x 96), 1-px outline, 5x, checks. Run: blender -b -P render_legs.py
import bpy, json, math, os, time, sys
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
def arg(n, d): return next((a.split("=", 1)[1] for a in ARGV if a.startswith("--" + n + "=")), d)
LEN = int(arg("length", "0")); SHADE = arg("shade", "drawn"); TAG = "L%d_%s" % (LEN, SHADE)
import numpy as np
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
art = json.load(open(os.path.join(here, 'legs_art.json')))
if SHADE in ('light', 'lightdetail'):      # real light at render time: shared module light_render.py (the blend carries flat colours + smooth normals; lightdetail adds the drawn DETAIL marks)
    import light_render as LR
    g = lambda gr, ids: [tuple(art['rgb'][str(gr)][i]) for i in ids]
    LADS = [{'ladder': g(0, (0x06, 0x09, 0x0a, 0x10, 0x14)), 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': g(1, range(256 - 256, 5)), 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
            {'ladder': g(0, (0x03, 0x05, 0x07, 0x0c, 0x11)), 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]
    st = LR.render_lit(os.path.join(here, 'legs_%s.blend' % TAG), range(0, 360, 15), os.path.join(here, 'frames_legs_' + TAG), rotate=['legs'], cam={'loc': (0, -120, -113 - LEN / 2.0), 'ortho': max(64, 64 + LEN)},
                       res=(64, 64 + LEN), ramps=[], ink=tuple(art['rgb']['0'][0]), prefix='legs', ladders=LADS)
    print('LIGHT', st); sys.exit(0)
bpy.ops.wm.open_mainfile(filepath=os.path.join(here, 'legs_%s.blend' % TAG))
sc = bpy.context.scene; root = bpy.data.objects['legs']
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 1; sc.cycles.use_denoising = False
sc.render.filter_size = 0.0
sc.render.dither_intensity = 0.0; sc.render.film_transparent = True; sc.render.resolution_percentage = 100
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'; sc.display_settings.display_device = 'sRGB'
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.location = (0, -120, -113 - LEN / 2.0); cam.rotation_euler = (math.pi / 2, 0, 0); cam.data.clip_start = 1; cam.data.clip_end = 300
frames = os.path.join(here, 'frames_legs_' + TAG); os.makedirs(frames, exist_ok=True)
ink = art['rgb']['0'][0]
tmp = os.path.join(here, '_raw.png'); sc.render.filepath = tmp
def save(path, a):
    img = bpy.data.images.new('o', a.shape[1], a.shape[0], alpha=True, float_buffer=False)
    img.pixels = (a[::-1].astype(np.float32) / 255.0).ravel(); img.file_format = 'PNG'; img.filepath_raw = path; img.save(); bpy.data.images.remove(img)
def load(path):
    img = bpy.data.images.load(path); w, h = img.size; a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]
    bpy.data.images.remove(img); return np.rint(a * 255).astype(np.uint8)
def shot(R, ang, name, H=None):
    H = H or R; sc.render.resolution_x = R; sc.render.resolution_y = H; cam.data.ortho_scale = max(R, H); root.rotation_euler = (0, 0, math.radians(ang))
    bpy.ops.render.render(write_still=True); a = load(tmp)
    a[a[..., 3] < 128] = 0; a[..., 3][a[..., 3] >= 128] = 255
    op = a[..., 3] > 0; grow = np.zeros_like(op)
    grow[1:] |= op[:-1]; grow[:-1] |= op[1:]; grow[:, 1:] |= op[:, :-1]; grow[:, :-1] |= op[:, 1:]
    a[grow & ~op] = (ink[0], ink[1], ink[2], 255)
    save(os.path.join(frames, name), np.repeat(np.repeat(a, 5, 0), 5, 1)); return a
raw = {}; times = []
for k in range(24):
    t0 = time.time(); raw[k * 15] = shot(64, k * 15, 'legs_%03d.png' % (k * 15), 64 + LEN); times.append(time.time() - t0)
# bent-knee pose at 90: thigh forward 45 (negative X), knee bent 90 (positive X on the shin), both legs
for s in 'LR':
    bpy.data.objects['thigh_' + s].rotation_euler = (math.radians(-45), 0, 0); bpy.data.objects['shin_' + s].rotation_euler = (math.radians(90), 0, 0)
pose = {a: shot(96 + LEN, a, 'legs_pose_%03d.png' % a) for a in (90, 0, 45)}
os.remove(tmp)
# ---- checks ----
CHK = (LEN == 0 and SHADE == 'drawn')
rgb = {int(g): v for g, v in art['rgb'].items()}
ref = np.load(os.path.join(here, '_ref.npy')); rx0, ry0 = json.load(open(os.path.join(here, '_ref.json')))
H, W = ref.shape; R0 = np.zeros((H, W, 4), np.uint8)
for y in range(H):
    for x in range(W):
        c = ref[y, x]
        if c >= 0: R0[y, x] = (*rgb[c >> 8][c & 255], 255)
full = np.zeros((64, 64, 4), np.uint8)
full[ry0 - 65:ry0 - 65 + H, rx0 - 20:rx0 - 20 + W] = R0     # cell (x, y) -> image (x - 20, y - 65)
op = full[..., 3] > 0; grow = np.zeros_like(op)
grow[1:] |= op[:-1]; grow[:-1] |= op[1:]; grow[:, 1:] |= op[:, :-1]; grow[:, :-1] |= op[:, 1:]
full[grow & ~op] = (ink[0], ink[1], ink[2], 255)
if CHK:
    a0 = raw[0]; diff = np.any(a0 != full, axis=2)
    print('CHECK 0 front: differing px %d of %d (silhouette-only differences %d)' % (diff.sum(), int((full[..., 3] > 0).sum()), int(((a0[..., 3] > 0) != (full[..., 3] > 0)).sum())))
    np.save(os.path.join(here, '_diff.npy'), diff)
def holes(a):
    free = a[..., 3] == 0; seen = np.zeros_like(free); st = [(0, 0)]; seen[0, 0] = True
    while st:
        y, x = st.pop()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            Y, X = y + dy, x + dx
            if 0 <= Y < free.shape[0] and 0 <= X < free.shape[1] and free[Y, X] and not seen[Y, X]: seen[Y, X] = True; st.append((Y, X))
    return int(np.sum(free & ~seen))
hl = {a: holes(raw[a]) for a in raw}
print('CHECK holes per angle', {a: n for a, n in hl.items() if n}, 'total', sum(hl.values()), '| pose holes', {a: holes(p) for a, p in pose.items()})
print('CHECK time per render (s): mean %.3f total %.2f' % (np.mean(times), sum(times)))
