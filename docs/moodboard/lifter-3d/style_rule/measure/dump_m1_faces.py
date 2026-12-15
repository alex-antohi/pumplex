"""Dumps every vertical face of method 1's trunk, shorts and left leg (front F, back B, left side L, right side R) with its colour code, into measure/m1_faces.json. Run again only
when method 1 changes:   blender -b --python-exit-code 1 -P measure/dump_m1_faces.py     (from style_rule/)
For each body, part and direction the outermost face of each cell: F and B by (x, z) with the depth y, L and R by (y, z) with the depth x.
{body: {part: {dir: {"a,z": [depth, "rrggbb"]}}}}. Frame: the skeleton frame of method 1 (X right, Y back, Z up, the sole at z -142). The side L is the face that looks to -X."""
import json
import math
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
PILOT = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'blender', 'pilot')
BODIES = {'M00': 'M00_FLAT', 'M04': 'M04', 'M40': 'M40_FLAT', 'M44': 'M44_FLAT', 'F00': 'F00_FLAT', 'F04': 'F04_FLAT', 'F40': 'F40_FLAT', 'F44': 'F44_FLAT'}
PARTS = ('torso_chest', 'torso_belly', 'shorts', 'thigh_L', 'shin_L')
hexc = lambda c: '%02x%02x%02x' % tuple(int(round(max(0.0, min(1.0, ((v * 12.92) if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055))) * 255)) for v in c[:3])

out = {}
for body, folder in BODIES.items():
    bpy.ops.wm.open_mainfile(filepath=os.path.join(PILOT, folder, 'lifter_base4_%s.blend' % body))
    bpy.context.view_layer.update()
    out[body] = {}
    for part in PARTS:
        ob = bpy.data.objects[part]
        mw, me = ob.matrix_world, ob.data
        col = me.color_attributes['col']
        dirs = {'F': {}, 'B': {}, 'L': {}, 'R': {}}
        for p in me.polygons:
            n = mw.to_3x3() @ p.normal
            c = mw @ p.center
            if n.y < -0.5:
                d, a, depth, better = 'F', c.x, c.y, lambda new, old: new < old
            elif n.y > 0.5:
                d, a, depth, better = 'B', c.x, c.y, lambda new, old: new > old
            elif n.x < -0.5:
                d, a, depth, better = 'L', c.y, c.x, lambda new, old: new < old
            elif n.x > 0.5:
                d, a, depth, better = 'R', c.y, c.x, lambda new, old: new > old
            else:
                continue
            key = '%d,%d' % (int(math.floor(a)), int(math.floor(c.z)))
            if key not in dirs[d] or better(depth, dirs[d][key][0]):
                dirs[d][key] = [round(depth, 2), hexc(col.data[p.loop_start].color)]
        out[body][part] = dirs
with open(os.path.join(HERE, 'm1_faces.json'), 'w', encoding='utf-8', newline='\n') as fh:
    json.dump(out, fh, separators=(',', ':'))
print('m1_faces.json written')
