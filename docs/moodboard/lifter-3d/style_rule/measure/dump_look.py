"""Dumps method 1's forearm, hand (fist) and shoe cubes of the 8 corner bodies, with a colour per cube, into measure/m1_look.json
(ticket 09). It reads the pilot .blend files; run it again only when method 1 changes:
    blender -b --python-exit-code 1 -P measure/dump_look.py     (from style_rule/)
Per body (method 1 body code = sex, fat, muscle) and part (fore_L, hand_L, shoe_L, shoe_R): a list of [x, y, z, hex]. Frame: X right, Y back, Z up, sole at z -142.
The cubes are the cubes inside the faces that face +-X (parity scan along X, as dump_m1.py does), so the part is solid. The cube colour is the colour of the
face that points most to the front (-Y), else to the side (+-X), else up; a cube inside the part (no face) is plain skin (a boot: the colour of the end of its run along X)."""
import json
import math
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
PILOT = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'blender', 'pilot')
BODIES = {'M00': 'M00_FLAT', 'M04': 'M04', 'M40': 'M40_FLAT', 'M44': 'M44_FLAT', 'F00': 'F00_FLAT', 'F04': 'F04_FLAT', 'F40': 'F40_FLAT', 'F44': 'F44_FLAT'}
PARTS = ('fore_L', 'hand_L', 'shoe_L', 'shoe_R')
hexc = lambda c: '%02x%02x%02x' % tuple(int(round(max(0.0, min(1.0, ((v * 12.92) if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055))) * 255)) for v in c[:3])
PRIORITY = {(0, -1, 0): 0, (1, 0, 0): 1, (-1, 0, 0): 1, (0, 0, 1): 2, (0, 1, 0): 3, (0, 0, -1): 4}

out = {}
for body, folder in BODIES.items():
    bpy.ops.wm.open_mainfile(filepath=os.path.join(PILOT, folder, 'lifter_base4_%s.blend' % body))
    bpy.context.view_layer.update()
    out[body] = {}
    for part in PARTS:
        ob = bpy.data.objects[part]
        mw, me = ob.matrix_world, ob.data
        col = me.color_attributes['col']
        best, scan = {}, {}
        for p in me.polygons:
            n = mw.to_3x3() @ p.normal
            if abs(n.x) >= 0.5:
                c = mw @ p.center
                scan.setdefault((int(math.floor(c.y)), int(math.floor(c.z))), []).append(int(round(c.x)))
        for p in me.polygons:
            n = mw.to_3x3() @ p.normal
            d = tuple(int(round(v)) for v in n)
            if d not in PRIORITY or sum(abs(v) for v in d) != 1:
                continue
            c = mw @ p.center
            cube = (int(math.floor(c.x - d[0] * 0.5)), int(math.floor(c.y - d[1] * 0.5)), int(math.floor(c.z - d[2] * 0.5)))
            pr = PRIORITY[d]
            if cube not in best or pr < best[cube][0]:
                best[cube] = (pr, hexc(col.data[p.loop_start].color))
        cubes = {}
        for (y, z), xs in scan.items():
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                end = best.get((xs[i], y, z)) or best.get((xs[i + 1] - 1, y, z))
                for x in range(xs[i], xs[i + 1]):
                    cubes[(x, y, z)] = (best.get((x, y, z)) or (end if part.startswith('shoe') else None) or (0, 'd39a6a'))[1]      # inside: the plain skin, a boot: the colour of the run's end
        out[body][part] = [[x, y, z, h] for (x, y, z), h in sorted(cubes.items())]
with open(os.path.join(HERE, 'm1_look.json'), 'w', encoding='utf-8', newline='\n') as fh:
    json.dump(out, fh, separators=(',', ':'))
print('m1_look.json written')
