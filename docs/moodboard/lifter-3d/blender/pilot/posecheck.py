# pilot/posecheck.py: crack check for posed lifter meshes (bpy). raster(objs, axes) projects every face of the given objects (world space, after the pose) onto 2 world axes, 1 px = 1 voxel,
# sampled 6 x 6 per face; returns (set of pixels, components (8-connected), holes (background pixels not reachable from the border = enclosed)).
# A crack at a bent joint shows as a 2nd component or an enclosed hole.  Used by test_step4 / 5 / 6 / 7.
import math
def raster(objs, ax=(1, 2), scale=1.0, proj=None):      # proj(vector) -> (u, v) overrides the axes (a view angle)
    P = set()
    for ob in objs:
        mw = ob.matrix_world; me = ob.data; V = [mw @ v.co for v in me.vertices]
        for p in me.polygons:
            q = [V[i] for i in p.vertices]
            if len(q) != 4: continue
            for i in range(7):
                for j in range(7):
                    a = i / 6.0; b = j / 6.0
                    pt = [(1 - a) * (1 - b) * q[0][t] + a * (1 - b) * q[1][t] + a * b * q[2][t] + (1 - a) * b * q[3][t] for t in range(3)]
                    uv = proj(pt) if proj else (pt[ax[0]], pt[ax[1]]); P.add((int(math.floor(uv[0] * scale)), int(math.floor(uv[1] * scale))))
    return P
LAST_HOLES = []
def holes_near(joints, r=3.0):      # enclosed holes of the last analyse() within r px of a joint (a crack at the hinge); the others are pockets where two parts of a folded limb touch
    return [h for h in LAST_HOLES if any(math.hypot(h[0] + .5 - j[0], h[1] + .5 - j[1]) <= r for j in joints)]
def analyse(P):
    if not P: return 0, 0
    # components of the filled silhouette: surface pixels are the shell, so first fill enclosed regions, then count 8-connected components
    xs = [p[0] for p in P]; ys = [p[1] for p in P]; x0, x1, y0, y1 = min(xs) - 1, max(xs) + 1, min(ys) - 1, max(ys) + 1
    out = set(); st = [(x0, y0)]; out.add((x0, y0))
    while st:
        x, y = st.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if x0 <= n[0] <= x1 and y0 <= n[1] <= y1 and n not in out and n not in P: out.add(n); st.append(n)
    HL = [(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1) if (x, y) not in out and (x, y) not in P]; global LAST_HOLES; LAST_HOLES = HL      # background pixels enclosed by the shell
    holes = len(HL)
    seen = set(); comps = 0
    for p in P:
        if p in seen: continue
        comps += 1; st = [p]; seen.add(p)
        while st:
            x, y = st.pop()
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    n = (x + dx, y + dy)
                    if n in P and n not in seen: seen.add(n); st.append(n)
    return comps, holes
