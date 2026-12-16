"""Dumps the cube extents of method 1's two middle bodies M22 and F22 (muscle 2, fat 2) into measure/m1_rows_middle.json, the same way dump_m1.py does for the corners. The rules are NEVER fitted to this file: only tests/test_middle_bodies.py reads it.
    blender -b --python-exit-code 1 -P measure/dump_m1_middle.py     (from style_rule/)
Frame: the skeleton frame of method 1 (X right, Y back, Z up, the sole at z -142). A row is {z: [xmin, xmax, ymin, ymax]} of the cubes whose z is the row (they fill z..z+1)."""
import json
import math
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
PILOT = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'blender', 'pilot')
# method 1 body code = sex, fat, muscle
BODIES = {'M22': 'M22_FLAT', 'F22': 'F22_FLAT'}
PARTS = ('torso_chest', 'torso_belly', 'shorts', 'thigh_L', 'shin_L', 'upper_L', 'shoulder_L', 'trap_L', 'blade_L')


def cells(ob):
    """the cubes inside the faces of the mesh that face +-X (parity scan along X, as pilot/shape_report.py does)"""
    mw, scan = ob.matrix_world, {}
    for p in ob.data.polygons:
        if abs((mw.to_3x3() @ p.normal).x) < 0.5:
            continue
        c = mw @ p.center
        scan.setdefault((int(math.floor(c.y)), int(math.floor(c.z))), []).append(int(round(c.x)))
    for (y, z), xs in scan.items():
        xs.sort()
        for i in range(0, len(xs) - 1, 2):
            for x in range(xs[i], xs[i + 1]):
                yield x, y, z


out = {}
for body, folder in BODIES.items():
    bpy.ops.wm.open_mainfile(filepath=os.path.join(PILOT, folder, 'lifter_base4_%s.blend' % body))
    bpy.context.view_layer.update()
    out[body] = {}
    for part in PARTS:
        rows = {}
        for x, y, z in cells(bpy.data.objects[part]):
            r = rows.setdefault(z, [x, x + 1, y, y + 1])
            rows[z] = [min(r[0], x), max(r[1], x + 1), min(r[2], y), max(r[3], y + 1)]
        out[body][part] = {str(z): rows[z] for z in sorted(rows)}
with open(os.path.join(HERE, 'm1_rows_middle.json'), 'w', encoding='utf-8', newline='\n') as fh:
    json.dump(out, fh, separators=(',', ':'))
print('m1_rows_middle.json written')
