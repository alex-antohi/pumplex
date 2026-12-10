# render_arms.py: renders arms.blend, rest pose and a bent-elbow test pose, 24 angles each, 1 voxel = 1 pixel, 1-px outline, 5x nearest. Run: blender -b -P render_arms.py
import bpy, json, math, os, time
import numpy as np
here = os.path.dirname(os.path.abspath(__file__))
import sys
_a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
SHADE_MODE = next((x.split('=')[1] for x in _a if x.startswith('--shade=')), 'drawn')   # drawn | flat | light (see make_*.py)
assert SHADE_MODE in ('drawn', 'flat', 'light', 'lightdetail')
UPPER = int(next((x.split('=')[1] for x in _a if x.startswith('--upper=')), '0')); FORE = int(next((x.split('=')[1] for x in _a if x.startswith('--fore=')), '0'))
TAGA = '' if (UPPER == 0 and FORE == 0) else '_U%d_F%d' % (UPPER, FORE)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
art = json.load(open(os.path.join(here, 'arms_art.json')))
rgb = {int(g): v for g, v in art['rgb'].items()}
rgbc = lambda g, i: tuple(art['rgb'][str(g)][i])
SUF = TAGA + ('' if SHADE_MODE == 'drawn' else '_' + SHADE_MODE)
FR = os.path.join(here, 'frames_arms' + SUF)
LADS = [{'ladder': [rgbc(1, i) for i in range(5)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]   # lightdetail: the skin ladder
if SHADE_MODE in ('light', 'lightdetail'):      # real light at render time: shared module light_render.py
    import light_render as LR
    st = LR.render_lit(os.path.join(here, 'arms%s.blend' % SUF), range(0, 360, 15), FR, rotate=['arms_root'], cam={'loc': (0, -80, -24), 'ortho': 112}, res=(112, 64),
                       ramps=[[rgbc(1, 1), rgbc(1, 2), rgbc(1, 3), rgbc(1, 4)]], ink=rgbc(0, 0), ladders=LADS if SHADE_MODE == 'lightdetail' else None,
                       poses=[('arms', lambda b: [setattr(b.data.objects['fore_' + q], 'rotation_euler', (0, 0, 0)) for q in 'LR']), ('bent', lambda b: [setattr(b.data.objects['fore_' + q], 'rotation_euler', (math.radians(-90), 0, 0)) for q in 'LR'])])
    print('LIGHT', st); sys.exit(0)
bpy.ops.wm.open_mainfile(filepath=os.path.join(here, 'arms%s.blend' % SUF))
sc = bpy.context.scene; root = bpy.data.objects['arms_root']
RW, RH = 112, 64                                  # 112 x 64 px; camera centre x 0, Z -24: pixel col = cell x + 4, row = cell y - 27
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 1; sc.cycles.use_denoising = False
sc.render.filter_size = 0.0
sc.render.dither_intensity = 0.0; sc.render.film_transparent = True; sc.render.resolution_x = RW; sc.render.resolution_y = RH; sc.render.resolution_percentage = 100
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'; sc.display_settings.display_device = 'sRGB'
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = RW; cam.location = (0, -80, -24); cam.rotation_euler = (math.pi / 2, 0, 0)
cam.data.clip_start = 1; cam.data.clip_end = 200
frames = FR; os.makedirs(frames, exist_ok=True)
ink = rgb[0][0]
tmp = os.path.join(here, '_raw_arms.png'); sc.render.filepath = tmp
def save(path, a):
    img = bpy.data.images.new('o', a.shape[1], a.shape[0], alpha=True, float_buffer=False)
    img.pixels = (a[::-1].astype(np.float32) / 255.0).ravel(); img.file_format = 'PNG'; img.filepath_raw = path; img.save(); bpy.data.images.remove(img)
def load(path):
    img = bpy.data.images.load(path); w, h = img.size; a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]
    bpy.data.images.remove(img); return np.rint(a * 255).astype(np.uint8)
def holes(a):
    free = a[..., 3] == 0; seen = np.zeros_like(free); st = [(0, 0)]; seen[0, 0] = True
    while st:
        y, x = st.pop()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            Y, X = y + dy, x + dx
            if 0 <= Y < free.shape[0] and 0 <= X < free.shape[1] and free[Y, X] and not seen[Y, X]: seen[Y, X] = True; st.append((Y, X))
    return int(np.sum(free & ~seen))
POSES = {'arms': 0.0, 'bent': -90.0}
res = {}; times = []
for pose, bend in POSES.items():
    for s in 'LR': bpy.data.objects['fore_' + s].rotation_euler = (math.radians(bend), 0, 0)
    hl = {}
    for k in range(24):
        ang = k * 15; root.rotation_euler = (0, 0, math.radians(ang))
        t0 = time.time(); bpy.ops.render.render(write_still=True); a = load(tmp); times.append(time.time() - t0)
        a[a[..., 3] < 128] = 0; a[..., 3][a[..., 3] >= 128] = 255
        op = a[..., 3] > 0; grow = np.zeros_like(op)
        grow[1:] |= op[:-1]; grow[:-1] |= op[1:]; grow[:, 1:] |= op[:, :-1]; grow[:, :-1] |= op[:, 1:]
        a[grow & ~op] = (ink[0], ink[1], ink[2], 255)
        hl[ang] = holes(a); res[(pose, ang)] = a.copy()
        save(os.path.join(frames, '%s_%03d.png' % (pose, ang)), np.repeat(np.repeat(a, 5, 0), 5, 1))
    print('CHECK holes', pose, {a: n for a, n in hl.items() if n}, 'total', sum(hl.values()))
os.remove(tmp)
# ---- front check: the rest frame at 0 against the 2D art (both arms as drawn, outline included) ----
ref = np.zeros((RH, RW, 4), np.uint8)
for side in 'LR':
    F = {}
    for pid in ('upper', 'fore', 'hand'):
        p = art['parts'][pid + side]
        for i, c in enumerate(p['a']):
            if c >= 0 and p['shown'][i]: F[(p['x0'] + i % p['w'], p['y0'] + i // p['w'])] = c
    for pid in ('upper', 'fore', 'hand'):
        p = art['parts'][pid + side]
        for i, c in enumerate(p['a']):
            if c >= 0: F.setdefault((p['x0'] + i % p['w'], p['y0'] + i // p['w']), c)
    for (x, y), c in F.items(): ref[y - 27, x + 4] = (*(rgb[c >> 8][c & 255] or (255, 0, 255)), 255)
a0 = res[('arms', 0)]
diff = np.any(a0 != ref, axis=2); print('CHECK 0 deg vs front art: differing px %d, art px %d, render px %d, shape-only differing px %d' % (diff.sum(), (ref[..., 3] > 0).sum(), (a0[..., 3] > 0).sum(), ((a0[..., 3] > 0) != (ref[..., 3] > 0)).sum()))
for s, nm in ((slice(0, RW // 2), 'L half'), (slice(RW // 2, RW), 'R half')): print('  ', nm, 'differing px', int(diff[:, s].sum()))
Image = None
d = np.zeros((RH, RW, 4), np.uint8); d[..., 3] = 255; d[diff] = (255, 0, 0, 255); d[~diff & (a0[..., 3] > 0)] = (255, 255, 255, 255)
save(os.path.join(here, 'check_front_diff%s.png' % SUF), np.repeat(np.repeat(d, 5, 0), 5, 1))
print('CHECK time per render (s): mean %.3f max %.3f total %.1f' % (np.mean(times), max(times), sum(times)))
