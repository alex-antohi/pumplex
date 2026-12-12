# render_head.py: renders M04_head.blend 24 angles at 1 voxel = 1 pixel, adds a 1-px outline, scales 5x, checks. Run: blender -b -P render_head.py
import bpy, json, math, os, time
import numpy as np
here = os.path.dirname(os.path.abspath(__file__))
import sys
_a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
SHADE_MODE = next((x.split('=')[1] for x in _a if x.startswith('--shade=')), 'drawn')   # drawn | flat | light (see make_*.py)
assert SHADE_MODE in ('drawn', 'flat', 'light', 'lightdetail')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
art = json.load(open(os.path.join(here, 'art.json')))
rgbc = lambda g, i: tuple(art['rgb'][str(g)][i])
SUF = '' if SHADE_MODE == 'drawn' else '_' + SHADE_MODE
FR = os.path.join(here, 'frames' if SHADE_MODE == 'drawn' else 'frames_head_' + SHADE_MODE)
LADS = [{'ladder': [rgbc(1, i) for i in range(5)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(2, i) for i in range(4)], 'mid': 2, 'tone_idx': [1, 2, 3, 3]}]   # lightdetail: full tone ladders (skin, hair)
if SHADE_MODE in ('light', 'lightdetail'):      # real light at render time: shared module light_render.py
    import light_render as LR
    st = LR.render_lit(os.path.join(here, 'M04_head_%s.blend' % SHADE_MODE), range(0, 360, 15), FR, rotate=['M04_head'], cam={'loc': (0, -80, 16), 'ortho': 48}, res=(48, 48),
                       ramps=[[rgbc(1, 1), rgbc(1, 2), rgbc(1, 3), rgbc(1, 4)], [rgbc(2, 1), rgbc(2, 2), rgbc(2, 3), rgbc(2, 3)]], ink=rgbc(0, 0), ladders=LADS if SHADE_MODE == 'lightdetail' else None, prefix='head')
    print('LIGHT', st); sys.exit(0)
bpy.ops.wm.open_mainfile(filepath=os.path.join(here, 'M04_head%s.blend' % SUF))
sc = bpy.context.scene; ob = bpy.data.objects['M04_head']
R = 48                                            # 48 x 48 px, 1 voxel = 1 px
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 1; sc.cycles.use_denoising = False
sc.render.filter_size = 0.0
sc.render.dither_intensity = 0.0; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = R; sc.render.resolution_percentage = 100
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'; sc.display_settings.display_device = 'sRGB'
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = R; cam.location = (0, -80, 16); cam.rotation_euler = (math.pi / 2, 0, 0)
cam.data.clip_start = 1; cam.data.clip_end = 200
frames = FR; os.makedirs(frames, exist_ok=True)
def lin(c): c /= 255.0; return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
ink = art['rgb']['0'][0]
tmp = os.path.join(here, '_raw.png'); sc.render.filepath = tmp
def save(path, a):   # a: H x W x 4 uint8, top row first
    img = bpy.data.images.new('o', a.shape[1], a.shape[0], alpha=True, float_buffer=False)
    img.pixels = (a[::-1].astype(np.float32) / 255.0).ravel(); img.file_format = 'PNG'; img.filepath_raw = path; img.save(); bpy.data.images.remove(img)
def load(path):
    img = bpy.data.images.load(path); w, h = img.size; a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]
    bpy.data.images.remove(img); return np.rint(a * 255).astype(np.uint8)
raw = {}; times = []
for k in range(24):
    ang = k * 15; ob.rotation_euler = (0, 0, math.radians(ang))
    t0 = time.time(); bpy.ops.render.render(write_still=True); a = load(tmp); times.append(time.time() - t0)
    a[a[..., 3] < 128] = 0; a[..., 3][a[..., 3] >= 128] = 255; raw[ang] = a.copy()   # hard alpha
    op = a[..., 3] > 0; grow = np.zeros_like(op)
    grow[1:] |= op[:-1]; grow[:-1] |= op[1:]; grow[:, 1:] |= op[:, :-1]; grow[:, :-1] |= op[:, 1:]
    edge = grow & ~op; a[edge] = (ink[0], ink[1], ink[2], 255)
    raw[ang] = a
    big = np.repeat(np.repeat(a, 5, 0), 5, 1)
    save(os.path.join(frames, 'head_%03d.png' % ang), big)
    np.save(os.path.join(here, '_f%03d.npy' % ang), a)
os.remove(tmp)
# ---- checks: frame (outline added) against the art picture ----
rgb = {int(g): v for g, v in art['rgb'].items()}
def pic_rgba(p, flip=False, mirror=False):
    w, h = p['w'], p['h']; o = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        for x in range(w):
            c = p['a'][y * w + x]
            if c >= 0: o[y, x] = (*(rgb[c >> 8][c & 255] or (255, 0, 255)), 255)
    if mirror: o = o[:, ::-1]
    return o
def compare(ang, p, **kw):
    ref = pic_rgba(p, **kw); h, w = ref.shape[:2]; a = np.load(os.path.join(here, '_f%03d.npy' % ang))
    # picture column 0 at render column (R-w)/2 ; row 0 at render row 9
    c0 = (R - w) // 2; sub = a[9:9 + h, c0:c0 + w]
    diff = int(np.sum(np.any(sub != ref, axis=2)))
    outside = int(np.sum(a[..., 3] > 0) - np.sum(sub[..., 3] > 0))
    return diff, outside, int(np.sum(ref[..., 3] > 0))
res = {}
for ang, name, p, kw in [(0, 'front', art['front'], {}), (90, 'side', art['side'], {}), (180, 'back', art['back'], {}), (270, 'side-mirrored', art['side'], {'mirror': True})]:
    res[ang] = compare(ang, p, **kw); print('CHECK', ang, name, 'differing px %d, px outside the picture %d, picture px %d' % res[ang])
# holes: transparent pixels enclosed by opaque ones (not reachable from the border)
def holes(a):
    free = a[..., 3] == 0; seen = np.zeros_like(free); st = [(0, 0)]; seen[0, 0] = True
    while st:
        y, x = st.pop()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            Y, X = y + dy, x + dx
            if 0 <= Y < free.shape[0] and 0 <= X < free.shape[1] and free[Y, X] and not seen[Y, X]: seen[Y, X] = True; st.append((Y, X))
    return int(np.sum(free & ~seen))
hl = {ang: holes(np.load(os.path.join(here, '_f%03d.npy' % ang))) for ang in range(0, 360, 15)}
print('CHECK holes per angle', {a: n for a, n in hl.items() if n}, 'total', sum(hl.values()))
print('CHECK time per render (s): mean %.3f min %.3f max %.3f first %.3f total %.2f' % (np.mean(times), min(times), max(times), times[0], sum(times)))
for ang in range(0, 360, 15): os.remove(os.path.join(here, '_f%03d.npy' % ang))
