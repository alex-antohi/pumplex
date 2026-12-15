"""Dumps the front faces of method 1's 8 corner bodies, with their colours, into measure/m1_front.json. It reads the pilot .blend files; run it again only when method 1 changes:
    blender -b --python-exit-code 1 -P measure/dump_m1_front.py     (from style_rule/)
For each part (torso_chest, torso_belly, shorts, thigh_L, shin_L, M04_head) and each cell (x, z) the face that is most to the front (smallest y): {"x,z": [y, "rrggbb"]}.
Frame: the skeleton frame of method 1 (X right, Y back, Z up, the sole at z -142). Method 1 body code = sex, fat, muscle."""
import json
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
PILOT = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'blender', 'pilot')
BODIES = {'M00': 'M00_FLAT', 'M04': 'M04', 'M40': 'M40_FLAT', 'M44': 'M44_FLAT', 'F00': 'F00_FLAT', 'F04': 'F04_FLAT', 'F40': 'F40_FLAT', 'F44': 'F44_FLAT'}
LIMBS = '--limbs' in sys.argv                      # --limbs: the arm parts, into m1_front_limbs.json
PARTS = ('shoulder_L', 'trap_L', 'upper_L', 'fore_L', 'hand_L') if LIMBS else ('torso_chest', 'torso_belly', 'shorts', 'thigh_L', 'shin_L', 'M04_head')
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
        cells = {}
        for p in me.polygons:
            n = mw.to_3x3() @ p.normal
            if n.y > -0.5:
                continue
            c = mw @ p.center
            key = '%d,%d' % (int(math.floor(c.x)), int(math.floor(c.z)))
            if key not in cells or c.y < cells[key][0]:
                cells[key] = [round(c.y, 2), hexc(col.data[p.loop_start].color)]
        out[body][part] = cells
with open(os.path.join(HERE, 'm1_front_limbs.json' if LIMBS else 'm1_front.json'), 'w', encoding='utf-8', newline='\n') as fh:
    json.dump(out, fh, separators=(',', ':'))
print('m1_front.json written')
