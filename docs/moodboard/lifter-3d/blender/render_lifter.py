# (render_lifter.py: --split=KEY renders the torso-split test poses (split_poses.py) to frames_lifter_split_KEY/; --angles=0,45,90 and --only=rest,crunch pick subsets)
# render_lifter.py: renders lifter*.blend, STAND and CURL, 24 angles each, 1 art px = 1 render px, 1-px outline, nearest scale-up. Run: blender -b -P render_lifter.py [-- --shade=drawn|flat|light --length=0|8|16]
# No args = the first round exactly (lifter.blend -> frames_lifter/, 144 x 144 px, 5x, checked at 0 degrees against ref_front.png).
# With args: lifter_<shade>_L<len>.blend -> frames_lifter_<shade>_L<len>/, 160 x 160 px (the same canvas for every variant), 4x. light = light_render.render_lit, ONE sun for the whole
# figure (cast shadows between the parts: arm on torso, head on neck, torso on shorts ...); drawn / flat = the emission render with the part colours.
import bpy, json, math, os, time, sys
import numpy as np
here = os.path.dirname(os.path.abspath(__file__))
ARGV = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
def arg(n, d): return next((a.split('=', 1)[1] for a in ARGV if a.startswith('--' + n + '=')), d)
SHADE = arg('shade', None); LEN = int(arg('length', '0')); ARMS = arg('arms', ''); TAG = arg('tag', ''); SPLIT = arg('split', ''); ANGLES = [int(a) for a in arg('angles', '').split(',') if a]; ONLY = [a for a in arg('only', '').split(',') if a]; OUTDIR = arg('outdir', ''); BASE2 = arg('base', '') == '1'; DEFAULT = SHADE is None; SHADE = SHADE or 'drawn'   # --split=KEY --base=1 --outdir=frames_lifter_base2: STAND + CURL of the split body, spine joints locked
assert SHADE in ('drawn', 'flat', 'light', 'lightdetail') and LEN in (0, 8, 16)
art = json.load(open(os.path.join(here, 'art.json'))); rgbc = lambda g, i: tuple(art['rgb'][str(g)][i])
ink = rgbc(0, 0)
if DEFAULT: R, ZC, SC, BLEND, OUTD = 144, -81, 5, 'lifter.blend', 'frames_lifter'     # render col c = frame x - 12, row r = frame y - 9
else: R, ZC, SC, BLEND, OUTD = 160, -73, 4, 'lifter_%s_L%d%s%s.blend' % (SHADE, LEN, ('_' + ARMS) if ARMS else '', ('_split' + SPLIT) if SPLIT else ''), OUTDIR if OUTDIR else ('frames_lifter_split_%s' % SPLIT) if SPLIT else ('frames_lifter_%s_%s' % (SHADE, TAG)) if TAG else 'frames_lifter_%s_L%d' % (SHADE, LEN)   # figure Z -4 .. -142 even at +16: top edge 7, bottom -153
frames = os.path.join(here, OUTD); os.makedirs(frames, exist_ok=True)
def pose_curl(b, on): [setattr(b.data.objects['fore_' + s], 'rotation_euler', (math.radians(-90) if on else 0.0, 0, 0)) for s in 'LR']   # both elbows 90, forearms forward (-Y)
T0 = time.time()
if SHADE in ('light', 'lightdetail'):
    sys.path.insert(0, here)
    import light_render as LR
    SKIN = [rgbc(1, i) for i in range(5)]
    LADS = [{'ladder': SKIN, 'mid': 2, 'tone_idx': [1, 2, 3, 4]},                                   # skin: head, arms, legs
            {'ladder': [rgbc(2, i) for i in range(4)], 'mid': 2, 'tone_idx': [1, 2, 3, 3]},         # hair
            {'ladder': [rgbc(0, i) for i in (8, 13, 21, 23, 24)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},   # vest
            {'ladder': [rgbc(0, i) for i in (0x06, 0x09, 0x0a, 0x10, 0x14)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},   # shorts
            {'ladder': [rgbc(0, i) for i in (0x03, 0x05, 0x07, 0x0c, 0x11)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]   # shoes
    ramps = [[rgbc(1, 1), rgbc(1, 2), rgbc(1, 3), rgbc(1, 4)],        # skin: head, arms, legs
             [rgbc(2, 1), rgbc(2, 2), rgbc(2, 3), rgbc(2, 3)],        # hair
             [rgbc(0, 13), rgbc(0, 21), rgbc(0, 23), rgbc(0, 24)],    # vest
             [rgbc(0, 9), rgbc(0, 10), rgbc(0, 16), rgbc(0, 20)],     # shorts
             [rgbc(0, 5), rgbc(0, 7), rgbc(0, 12), rgbc(0, 17)]]      # shoes
    if SPLIT and BASE2: import split_poses as SP; POSES = [(n, (lambda b, c=(n == 'curl'): (SP.apply(b, 'rest', SPLIT), pose_curl(b, c)))) for n in ('stand', 'curl')]
    elif SPLIT: import split_poses as SP; POSES = [(n, (lambda b, n=n: SP.apply(b, n, SPLIT))) for n, _ in SP.POSES if not ONLY or n in ONLY]
    else: POSES = [('stand', lambda b: pose_curl(b, False)), ('curl', lambda b: pose_curl(b, True))]
    st = LR.render_lit(os.path.join(here, BLEND), ANGLES or range(0, 360, 15), frames, rotate=['M04_torso'], cam={'loc': (0, -300, ZC), 'ortho': R}, res=(R, R), ramps=ramps, ink=ink, ladders=LADS if SHADE == 'lightdetail' else None,
                       poses=POSES, scale=SC)
    print('LIGHT', st); print('CHECK render time %.1f s for %d frames (%.2f s/frame)' % (time.time() - T0, st['frames'], (time.time() - T0) / st['frames'])); sys.exit(0)
bpy.ops.wm.open_mainfile(filepath=os.path.join(here, BLEND))
sc = bpy.context.scene; root = bpy.data.objects['M04_torso']
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 1; sc.cycles.use_denoising = False
sc.render.filter_size = 0.0
sc.render.dither_intensity = 0.0; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = R; sc.render.resolution_percentage = 100
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'; sc.display_settings.display_device = 'sRGB'
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = R; cam.location = (0, -300, ZC); cam.rotation_euler = (math.pi / 2, 0, 0)
cam.data.clip_start = 1; cam.data.clip_end = 600
tmp = os.path.join(here, '_rawl.png'); sc.render.filepath = tmp
def save(path, a):
    img = bpy.data.images.new('o', a.shape[1], a.shape[0], alpha=True, float_buffer=False)
    img.pixels = (a[::-1].astype(np.float32) / 255.0).ravel(); img.file_format = 'PNG'; img.filepath_raw = path; img.save(); bpy.data.images.remove(img)
def load(path):
    img = bpy.data.images.load(path); w, h = img.size; a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]
    bpy.data.images.remove(img); return np.rint(a * 255).astype(np.uint8)
def shot(ang, name):
    root.rotation_euler = (0, 0, math.radians(ang))
    bpy.ops.render.render(write_still=True); a = load(tmp)
    a[a[..., 3] < 128] = 0; a[..., 3][a[..., 3] >= 128] = 255
    op = a[..., 3] > 0; grow = np.zeros_like(op)
    grow[1:] |= op[:-1]; grow[:-1] |= op[1:]; grow[:, 1:] |= op[:, :-1]; grow[:, :-1] |= op[:, 1:]
    a[grow & ~op] = (ink[0], ink[1], ink[2], 255)
    save(os.path.join(frames, name), np.repeat(np.repeat(a, SC, 0), SC, 1)); return a
raw = {}; times = []
for pose in ('stand', 'curl'):
    pose_curl(bpy, pose == 'curl')
    for k in range(24):
        t0 = time.time(); raw[(pose, k * 15)] = shot(k * 15, '%s_%03d.png' % (pose, k * 15)); times.append(time.time() - t0)
os.remove(tmp)
def holes(a):
    free = a[..., 3] == 0; seen = np.zeros_like(free); st = [(0, 0)]; seen[0, 0] = True
    while st:
        y, x = st.pop()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            Y, X = y + dy, x + dx
            if 0 <= Y < free.shape[0] and 0 <= X < free.shape[1] and free[Y, X] and not seen[Y, X]: seen[Y, X] = True; st.append((Y, X))
    return int(np.sum(free & ~seen))
hl = {k: holes(v) for k, v in raw.items()}
print('CHECK holes', {'%s%d' % k: n for k, n in hl.items() if n}, 'total', sum(hl.values()))
print('CHECK time per render (s): mean %.3f total %.2f' % (np.mean(times), sum(times)))
if DEFAULT:   # ---- check: stand at 0 against the 2D front art of the whole figure ----
    ref = load(os.path.join(here, 'ref_front.png')); assert ref.shape[:2] == (144, 168), ref.shape
    r144 = np.zeros((R, R, 4), np.uint8); r144[:135] = ref[9:144, 12:156]
    r144[r144[..., 3] < 128] = 0
    a0 = raw[('stand', 0)]
    diff = np.any(a0 != r144, axis=2); sil = (a0[..., 3] > 0) != (r144[..., 3] > 0)
    print('CHECK 0 front: differing px %d of %d art px (silhouette-only %d, colour-only %d)' % (diff.sum(), int((r144[..., 3] > 0).sum()), sil.sum(), (diff & ~sil).sum()))
    bands = [('head', 20, 52), ('torso+arms', 52, 85), ('shorts/hands', 85, 102), ('legs', 102, 126), ('shoes', 126, 144)]
    for n, y0, y1 in bands:
        m = diff[y0 - 9:y1 - 9]; s_ = sil[y0 - 9:y1 - 9]
        cols = np.where(m.any(axis=0))[0]
        print('CHECK band %-12s frame y %d-%d: differing %d (silhouette %d)' % (n, y0, y1, m.sum(), s_.sum()), 'x %d..%d' % (cols.min() + 12, cols.max() + 12) if len(cols) else '')
    vis = np.zeros((R, R, 4), np.uint8); vis[..., :3] = 235; vis[..., 3] = 255
    vis[r144[..., 3] > 0] = (150, 150, 150, 255); vis[a0[..., 3] > 0] = (150, 150, 150, 255)
    vis[diff & (a0[..., 3] > 0) & (r144[..., 3] == 0)] = (230, 40, 40, 255); vis[diff & (a0[..., 3] == 0) & (r144[..., 3] > 0)] = (40, 80, 230, 255)
    vis[diff & (a0[..., 3] > 0) & (r144[..., 3] > 0)] = (240, 200, 0, 255)
    save(os.path.join(here, 'check_lifter_diff.png'), np.repeat(np.repeat(vis, 4, 0), 4, 1))

