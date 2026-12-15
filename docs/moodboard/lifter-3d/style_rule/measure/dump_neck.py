"""Dumps the outline of method 1's head and neck on the 8 corner bodies, per row, into measure/m1_neck.json (run it with Blender, as dump_m1.py):
    blender -b --python-exit-code 1 -P measure/dump_neck.py     (from style_rule/)
{body: {part: {z: [xmin, xmax, ymin, ymax]}}} for the head object and the torso pieces that reach the neck. Frame and rows as in m1_rows.json."""
import json
import math
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
PILOT = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'blender', 'pilot')
BODIES = {'M00': 'M00_FLAT', 'M04': 'M04', 'M40': 'M40_FLAT', 'M44': 'M44_FLAT', 'F00': 'F00_FLAT', 'F04': 'F04_FLAT', 'F40': 'F40_FLAT', 'F44': 'F44_FLAT'}
PARTS = ('M04_head', 'torso_chest', 'trap_L')


def cells(ob):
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
with open(os.path.join(HERE, 'm1_neck.json'), 'w', encoding='utf-8', newline='\n') as fh:
    json.dump(out, fh, separators=(',', ':'))
print('m1_neck.json written')
