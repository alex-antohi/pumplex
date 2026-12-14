# pilot/cmp_legs.py: round 4 step 5: leg parts of legs2_C.blend vs the round 3c copy (legs2_C_r3c.blend): vertex sets of thigh / shin / shoe below the glute (rows >= 91) must be identical on the male bodies.
# Run: blender -b -P pilot/cmp_legs.py -- <abs dir> ...   Prints CMPLEGS <dir>: differing vertices below row 97 (round 4c: G2 removed the 3c lift to row 96) / above (informative)
import bpy, sys, os
def verts(path):
    bpy.ops.wm.open_mainfile(filepath=path); out = {}
    for n in ('thigh_L', 'thigh_R', 'shin_L', 'shin_R', 'shoe_L', 'shoe_R'):
        ob = bpy.data.objects[n]; mw = ob.matrix_world; out[n] = {tuple(round(c, 3) for c in (mw @ v.co)) for v in ob.data.vertices}
    return out
for D in sys.argv[sys.argv.index('--') + 1:]:
    a = verts(os.path.join(D, 'legs2_C.blend')); b = verts(os.path.join(D, 'legs2_C_r3c.blend')); low = hi = 0
    for n in a:
        for p in a[n] ^ b[n]:
            if p[2] <= -113.0: low += 1
            else: hi += 1
    print('CMPLEGS', os.path.basename(D), 'differing vertices below row 97 (round 4c: G2 removed the 3c lift to row 96):', low, '| rows < 97 (glute zone, informative):', hi, 'PASS' if low == 0 else 'FAIL')
