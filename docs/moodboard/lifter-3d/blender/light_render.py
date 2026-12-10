# light_render.py: shared by the lifter part scripts (head, torso, arms, legs). Real light, pixel-art look.
# The part .blend carries FLAT colours only (one mid tone per material + feature lines, built with --shade=light: same as flat, plus smooth normals).
# render_lit() renders three passes of the same scene at 1 voxel = 1 pixel:  A colour (emission, the flat colours), B light (white diffuse, a fixed world sun
# from top-front + a little soft ambient, cast shadows on), C up (world normal Z). Then in numpy, per pixel of a material's mid tone, the light value is
# quantised into 3 tones of that material's own ramp (dark / mid / light) + one highlight tone (only bright AND facing up); hard steps, no dither; a pixel whose
# 4 neighbours all share one other tone takes it. Palette codes stay codes: every output colour is a ramp colour.
# Use from a render script:  import light_render as LR;  LR.render_lit(blend, angles, out_dir, light_dir, rotate=[...], cam={'loc':..,'ortho':..}, res=(w, h), ramps=[...], ink=(r,g,b), poses=[(prefix, setter)])
# World frame = the lifter frame: X right, Y toward the back (face looks to -Y, camera at -Y), Z up. light_dir = unit vector FROM the surface TO the sun.
import bpy, math, os, time
import numpy as np
from mathutils import Vector

LIGHT_DIR = (-0.45, -0.75, 0.48)      # to the sun: from the front (-Y), above (+Z), and a bit from the lit side (-X, screen left); normalised below
AMBIENT = 0.20                        # soft ambient (white world); sun adds up to 0.80*cos -> light value 0..1
THRESH = (0.42, 0.84, 0.94)           # dark < 0.42 <= mid < 0.84 <= light ; highlight: value >= 0.94 AND surface facing up (normal Z >= UP_MIN)
UP_MIN = 0.35

# ---------------- smooth normals for the build scripts (non-drawn modes) ----------------
class NormalField:
    """Gaussian-blurred occupancy of the voxel set; the surface normal at a lattice corner = -gradient. cells = set of (x, y, z)."""
    def __init__(self, cells, sigma=2.2):
        c = np.array(sorted(cells)); pad = int(math.ceil(3 * sigma)) + 2
        self.lo = c.min(0) - pad; shape = tuple(c.max(0) - self.lo + pad + 1)
        A = np.zeros(shape, np.float32); i = c - self.lo; A[i[:, 0], i[:, 1], i[:, 2]] = 1.0
        r = int(math.ceil(3 * sigma)); k = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2); k /= k.sum()
        for ax in range(3): A = np.apply_along_axis(lambda m: np.convolve(m, k, 'same'), ax, A)
        self.g = np.gradient(A)
    def at(self, p):
        i = [int(p[a] - self.lo[a]) for a in range(3)]
        sl = tuple(slice(i[a] - 1, i[a] + 1) for a in range(3))
        v = -np.array([self.g[a][sl].mean() for a in range(3)]); n = float(np.linalg.norm(v))
        return v / n if n > 1e-6 else None

def mat_from(P3):
    """3x3 matrix taking lattice vectors (x, row-down y, z) to Blender, from the part's own lattice->Blender point function."""
    o = np.array(P3(0, 0, 0), float)
    return np.array([np.array(P3(*e), float) - o for e in ((1, 0, 0), (0, 1, 0), (0, 0, 1))]).T

def prep_light_mesh(field, M, verts, faces, face_dirs, vert_lat):
    """Turn the quad lists into (faces with outward winding, per-vertex smooth normals in Blender coords)."""
    vn = []
    for k, p in enumerate(vert_lat):
        n = field.at(p)
        if n is None: n = np.array(face_dirs[k // 4], float)
        vn.append(tuple(M @ n))
    out = []
    for fi, f in enumerate(faces):
        a, b, c = (Vector(verts[f[j]]) for j in range(3))
        want = Vector(tuple(M @ np.array(face_dirs[fi], float)))
        out.append(tuple(f) if (b - a).cross(c - a).dot(want) > 0 else tuple(reversed(f)))
    return out, vn

def set_smooth_normals(me, vn):
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    me.normals_split_custom_set([vn[l.vertex_index] for l in me.loops])

# ---------------- DETAIL / SHADE split of the drawn colours (lightdetail mode) ----------------
def _graph(vox, tol=10.0):
    """surface graph of the voxels: per row a loop sorted by angle (left / right neighbours), plus the nearest voxel in the row above / below. Returns (rows, nb) with nb[v] = list of neighbours."""
    import bisect
    rows = {}
    for v, (c, t) in vox.items(): rows.setdefault(v[1], []).append((t, v))
    for y in rows: rows[y].sort()
    ths = {y: [t for t, _ in r] for y, r in rows.items()}
    def near(y, t):
        r = rows.get(y)
        if not r: return None
        th = ths[y]; i = bisect.bisect_left(th, t); best = None
        for j in (i - 1, i, i + 1):
            jj = j % len(r); d = abs((th[jj] - t + 180) % 360 - 180)
            if d <= tol and (best is None or d < best[0]): best = (d, r[jj][1])
        return best[1] if best else None
    nb = {v: set() for v in vox}
    for y, r in rows.items():
        n = len(r)
        for i, (t, v) in enumerate(r):
            if n > 2:
                for j in (i - 1, i + 1): nb[v].add(r[j % n][1]); nb[r[j % n][1]].add(v)
            for dy in (-1, 1):
                u = near(y + dy, t)
                if u is not None: nb[v].add(u); nb[u].add(v)
    return rows, near, nb

def classify_detail(vox, rank, tol=10.0, wide=True, mid=2):
    """vox: {(x, y, z): (drawn code, theta_deg)} for the surface voxels (theta = angle round the slice, so a row's voxels sort into a loop).
    rank(code): position in its tone ladder (0 = darkest) for a fill-tone code (skin / hair / cloth), None for every other code (ink, visor, eyes, strap ...), which is DETAIL by itself.
    A ladder voxel is DETAIL when it is
      1. a thin mark: a run of the same code at most 2 (wide=False) or 4 (wide=True) voxels long round the slice or up the rows, that is a line: the codes on both
         sides of the run are equal, or the mark is darker / lighter than both sides (a step between two tones is a band edge: SHADE);
      2. (wide) a dark cluster, tone below the mid tone (rank < mid), of at most 40 connected voxels of one code that touches an ink / feature voxel (form shadows along
         muscle edges, under the pecs, creases, hair clumps, shoe panels);
      3. (wide) any voxel in the material's darkest tone (rank 0) that is not part of a big area (at most 12 connected voxels of that code).
    Big soft light / dark areas stay SHADE (the painted light the real light replaces). Returns the set of DETAIL voxels."""
    rows, near, nb = _graph(vox, tol)
    code = lambda v: vox[v][0]
    W = 4 if wide else 2; SC = W - 1
    def line(c, A, B):
        if A == B and A != c: return True
        ra, rb, rc = rank(A), rank(B), rank(c)
        return ra is not None and rb is not None and (rc < min(ra, rb) or rc > max(ra, rb))
    det = set()
    for y, r in rows.items():
        n = len(r)
        for i, (t, v) in enumerate(r):
            c = code(v)
            if rank(c) is None: det.add(v); continue
            a = 0
            while a < W and a < n - 1 and code(r[(i - a - 1) % n][1]) == c: a += 1
            b = 0
            while b < W and b < n - 1 and code(r[(i + b + 1) % n][1]) == c: b += 1
            if 1 + a + b <= W and n > 4 + W and line(c, code(r[(i - a - 1) % n][1]), code(r[(i + b + 1) % n][1])): det.add(v); continue
            def chain(dy):
                k = 0; cur = v
                while k < W:
                    nx = near(cur[1] + dy, vox[cur][1])
                    if nx is None or code(nx) != c: return k, nx
                    k += 1; cur = nx
                return k, None
            ku, nu = chain(-1); kd, nd = chain(1)
            if 1 + ku + kd <= W and nu is not None and nd is not None and line(c, code(nu), code(nd)): det.add(v)
    if wide:
        seen = set()
        for s0 in vox:
            if s0 in seen or rank(code(s0)) is None: continue
            c = code(s0); comp = [s0]; seen.add(s0); k = 0; touch = False
            while k < len(comp):
                for u in nb[comp[k]]:
                    if code(u) == c:
                        if u not in seen: seen.add(u); comp.append(u)
                    elif rank(code(u)) is None: touch = True
                k += 1
            rc = rank(c)
            if (rc == 0 and len(comp) <= 12) or (rc < mid and touch and len(comp) <= 40): det.update(comp)
    return det

def lost_marks(vox, det, tol=10.0):
    """drawn voxels classed SHADE whose code differs from the majority code of their neighbours (marks that stand out from their fill but are not kept as DETAIL)."""
    rows, near, nb = _graph(vox, tol); lost = set()
    for v in vox:
        if v in det: continue
        cs = [vox[u][0] for u in nb[v]]
        if len(cs) >= 3:
            maj = max(set(cs), key=cs.count)
            if maj != vox[v][0] and cs.count(maj) >= 3: lost.add(v)
    return lost

def detail_report(name, vox, rank, lost_path=None, mid=2):
    """the widened split; prints before (strict) / after (wide) detail counts and the lost marks, writes lost_<part>.png (red on grey) for the strict split. Returns the wide DETAIL set."""
    old = classify_detail(vox, rank, wide=False, mid=mid); new = classify_detail(vox, rank, wide=True, mid=mid)
    lo, ln = lost_marks(vox, old), lost_marks(vox, new)
    print('DETAIL %s: strict detail %d -> wide detail %d of %d surface texels; lost marks (differ from neighbours, classed shade) %d -> %d' % (name, len(old), len(new), len(vox), len(lo), len(ln)))
    if lost_path: debug_picture(lost_path, vox, lo, lambda c: (255, 0, 0))
    return new

def debug_picture(path, vox, det, rgb255, scale=6):
    """front / side / back views of the surface voxels: DETAIL in its drawn colour, SHADE in grey. vox as classify_detail; rgb255(code) -> (r, g, b)."""
    xs = [v[0] for v in vox]; ys = [v[1] for v in vox]; zs = [v[2] for v in vox]
    x0, x1, y0, y1, z0, z1 = min(xs), max(xs) + 1, min(ys), max(ys) + 1, min(zs), max(zs) + 1
    def view(axis, sign):
        if axis == 'z': Wd = x1 - x0
        else: Wd = z1 - z0
        img = np.full((y1 - y0, Wd, 3), 70, np.uint8); depth = {}
        for v in vox:
            u = (v[0] - x0) if axis == 'z' else (v[2] - z0); d = sign * (v[2] if axis == 'z' else v[0])
            k = (u, v[1] - y0)
            if k not in depth or d > depth[k][0]: depth[k] = (d, v)
        for (u, yy), (d, v) in depth.items():
            if sign < 0 and axis == 'z': u = Wd - 1 - u
            img[yy, u] = rgb255(vox[v][0]) if v in det else (150, 150, 150)
        return img
    vs = [view('z', 1), view('x', 1), view('z', -1)]
    H = max(v.shape[0] for v in vs); sheet = np.full((H, sum(v.shape[1] for v in vs) + 4, 3), 30, np.uint8); x = 0
    for v in vs: sheet[:v.shape[0], x:x + v.shape[1]] = v; x += v.shape[1] + 2
    big = np.repeat(np.repeat(sheet, scale, 0), scale, 1); a = np.dstack([big, np.full(big.shape[:2], 255, np.uint8)])
    _save(path, a)

# ---------------- render ----------------
def _smooth(v, m, passes=2):
    """mean of the light value over the 3x3 neighbourhood, counting only pixels of the same material mask m (kills the voxel-staircase speckle)."""
    v = np.where(m, v, 0.0).astype(np.float32); w = m.astype(np.float32)
    def box(x):
        p = np.pad(x, 1); return sum(p[1 + dy:1 + dy + x.shape[0], 1 + dx:1 + dx + x.shape[1]] for dy in (-1, 0, 1) for dx in (-1, 0, 1))
    for _ in range(passes): v = box(v) / np.maximum(box(w), 1e-6); v = np.where(m, v, 0.0)
    return v
def _save(path, a):
    img = bpy.data.images.new('o', a.shape[1], a.shape[0], alpha=True, float_buffer=False)
    img.pixels = (a[::-1].astype(np.float32) / 255.0).ravel(); img.file_format = 'PNG'; img.filepath_raw = path; img.save(); bpy.data.images.remove(img)
def _load(path):
    img = bpy.data.images.load(path); w, h = img.size; a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]
    bpy.data.images.remove(img); return a

def _pass_material(kind):
    m = bpy.data.materials.new('pass_' + kind); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    if kind == 'light':
        d = nt.nodes.new('ShaderNodeBsdfDiffuse'); d.inputs['Color'].default_value = (1, 1, 1, 1); nt.links.new(d.outputs['BSDF'], out.inputs['Surface'])
    else:   # up: world normal Z (Geometry normal is world space in Cycles)
        g = nt.nodes.new('ShaderNodeNewGeometry'); s = nt.nodes.new('ShaderNodeSeparateXYZ'); e = nt.nodes.new('ShaderNodeEmission')
        c = nt.nodes.new('ShaderNodeClamp'); nt.links.new(g.outputs['Normal'], s.inputs['Vector']); nt.links.new(s.outputs['Z'], c.inputs['Value'])
        nt.links.new(c.outputs['Result'], e.inputs['Color']); nt.links.new(e.outputs['Emission'], out.inputs['Surface'])
    return m

def render_lit(blend, angles, out_dir, light_dir=LIGHT_DIR, *, rotate, cam, res, ramps, ink, poses=None, name='part', thresh=THRESH, samples=24, scale=5, prefix=None, shadows=True, ladders=None):
    """Render `blend` lit by a fixed sun. angles: degrees of the turntable (z rotation of the objects named in `rotate`). cam: {'loc': (x, y, z), 'ortho': size}.
    res: (w, h) px. ramps: list of [dark, mid, light, highlight] RGB tuples (0..255); a pixel whose flat colour equals a ramp's mid tone is shaded with that ramp,
    every other colour (features, ink) is kept. poses: [(file prefix, setter(bpy) or None)]. Writes <prefix>_<ang>.png (x scale, 1-px ink outline) to out_dir.
    Returns {'frames': n, 'tones': counts, 'single_px_left': n}."""
    bpy.ops.wm.open_mainfile(filepath=blend)
    sc = bpy.context.scene; os.makedirs(out_dir, exist_ok=True)
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False; sc.render.filter_size = 0.0
    sc.render.dither_intensity = 0.0; sc.render.film_transparent = True; sc.render.resolution_x, sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
    sc.view_settings.look = 'None'; sc.display_settings.display_device = 'sRGB'; sc.cycles.max_bounces = 0
    c = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(c); sc.camera = c
    c.data.type = 'ORTHO'; c.data.ortho_scale = cam['ortho']; c.location = cam['loc']; c.rotation_euler = (math.pi / 2, 0, 0); c.data.clip_start = 1; c.data.clip_end = 400
    L = Vector(light_dir).normalized()
    sd = bpy.data.lights.new('sun', 'SUN'); sd.energy = 0.8 * math.pi; sd.angle = math.radians(2.0); sd.use_shadow = shadows
    so = bpy.data.objects.new('sun', sd); sc.collection.objects.link(so); so.rotation_euler = Vector((0, 0, -1)).rotation_difference(-L).to_euler()
    w = bpy.data.worlds.new('ambient'); w.use_nodes = True; bg = w.node_tree.nodes['Background']; bg.inputs['Color'].default_value = (1, 1, 1, 1); bg.inputs['Strength'].default_value = AMBIENT
    sc.world = w
    vl = bpy.context.view_layer; mats = {'light': _pass_material('light'), 'up': _pass_material('up')}
    tmp = os.path.join(out_dir, '_raw_pass.png'); sc.render.filepath = tmp
    def shoot(kind, ang):
        if kind == 'colour': vl.material_override = None; sc.view_settings.view_transform = 'Standard'; sc.cycles.samples = 1
        else:
            vl.material_override = mats[kind]; sc.view_settings.view_transform = 'Raw'; sc.cycles.samples = samples if kind == 'light' else 1
        bpy.ops.render.render(write_still=True); return _load(tmp)
    if ladders:    # lightdetail: ladders = [{'ladder': [rgb ...], 'mid': index, 'tone_idx': [dark, mid, light, highlight ladder indexes]}]; ramps derived from them
        ramps = [[l['ladder'][i] for i in l['tone_idx']] for l in ladders]
        lad_arr = [np.array(l['ladder'], np.uint8) for l in ladders]
    midmap = [(np.array(r[1], np.uint8), [np.array(t, np.uint8) for t in r]) for r in ramps]
    stats = {'frames': 0, 'tones': [0, 0, 0, 0], 'single_px_left': 0}
    for pfx, setter in (poses or [(prefix or name, None)]):
        if setter: setter(bpy)
        for ang in angles:
            for n in rotate: bpy.data.objects[n].rotation_euler = (0, 0, math.radians(ang))
            colr = np.rint(shoot('colour', ang) * 255).astype(np.uint8); lig = shoot('light', ang)[..., 0]; up = shoot('up', ang)[..., 0]
            a = colr.copy(); a[a[..., 3] < 128] = 0; a[..., 3][a[..., 3] >= 128] = 255
            H, W = a.shape[:2]; T = -np.ones((H, W), np.int8); R = -np.ones((H, W), np.int8); DK = -np.ones((H, W), np.int8)
            for ri, (mid, ramp) in enumerate(midmap):
                m = (a[..., 3] > 0) & np.all(a[..., :3] == mid, axis=2)
                if ladders:      # DETAIL pixels (another tone of the same ladder) are lit by the surface around them too
                    for k in range(len(lad_arr[ri])):
                        if k != ladders[ri]['mid']: dk = (a[..., 3] > 0) & np.all(a[..., :3] == lad_arr[ri][k], axis=2); DK[dk] = k; m = m | dk
                lv, uv = _smooth(lig, m), _smooth(up, m)
                t = (lv >= thresh[0]).astype(np.int8) + (lv >= thresh[1]).astype(np.int8)
                t = np.where((lv >= thresh[2]) & (uv >= UP_MIN), 3, t).astype(np.int8)
                T[m] = t[m]; R[m] = ri
            for _ in range(2):                         # cleanup: a pixel whose 4 neighbours all share one other tone takes it
                T0 = T.copy()
                for y in range(H):
                    for x in range(W):
                        if T0[y, x] < 0: continue
                        nb = []
                        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                            yy, xx = y + dy, x + dx
                            if 0 <= yy < H and 0 <= xx < W and R[yy, xx] == R[y, x] and T0[yy, xx] >= 0: nb.append(T0[yy, xx])
                        if len(nb) >= 3 and len(set(nb)) == 1 and nb[0] != T0[y, x]: T[y, x] = nb[0]
            for ri, (mid, ramp) in enumerate(midmap):
                for ti in range(4):
                    m = (R == ri) & (T == ti) & (DK < 0); a[m, :3] = ramp[ti]; stats['tones'][ti] += int(m.sum())
                if ladders:      # DETAIL marks: drawn tone, one step darker in the dark band (never above the surface), one step lighter in the highlight band
                    lad, ti_ = lad_arr[ri], ladders[ri]['tone_idx']
                    for ti in range(4):
                        for k in range(len(lad)):
                            m = (R == ri) & (T == ti) & (DK == k)
                            if not m.any(): continue
                            k2 = k - 1 if ti == 0 else (k + 1 if ti == 3 else k)
                            if ti == 0: k2 = min(k2, ti_[0])
                            a[m, :3] = lad[max(0, min(len(lad) - 1, k2))]; stats['detail_px'] = stats.get('detail_px', 0) + int(m.sum())
            op = a[..., 3] > 0; grow = np.zeros_like(op)
            grow[1:] |= op[:-1]; grow[:-1] |= op[1:]; grow[:, 1:] |= op[:, :-1]; grow[:, :-1] |= op[:, 1:]
            a[grow & ~op] = (ink[0], ink[1], ink[2], 255)
            _save(os.path.join(out_dir, '%s_%03d.png' % (pfx, ang)), np.repeat(np.repeat(a, scale, 0), scale, 1)); stats['frames'] += 1
    os.remove(tmp)
    return stats
