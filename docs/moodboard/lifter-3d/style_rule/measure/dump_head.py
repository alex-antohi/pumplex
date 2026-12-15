"""Dumps method 1's two heads (M from M00, F from F00: fat 0, muscle 0) as cubes with a colour index, into measure/m1_head.json. It reads the pilot .blend files;
run it again only when method 1's heads change:
    blender -b --python-exit-code 1 -P measure/dump_head.py     (from style_rule/)
Frame: the skeleton frame of method 1. A cell is [x, y, z, colour index] of a cube on the surface of the head object (z..z+1)."""
import collections
import json
import math
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
PILOT = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'blender', 'pilot')
FILES = {'M': 'M00_FLAT/lifter_base4_M00.blend', 'F': 'F00_FLAT/lifter_base4_F00.blend'}

out = {}
for sex, rel in FILES.items():
    bpy.ops.wm.open_mainfile(filepath=os.path.join(PILOT, rel))
    bpy.context.view_layer.update()
    ob = bpy.data.objects['M04_head']
    me, mw = ob.data, ob.matrix_world
    col = me.color_attributes['col'].data
    pal, votes = {}, {}
    for p in me.polygons:
        n, c = mw.to_3x3() @ p.normal, mw @ p.center
        key = tuple(round(x, 3) for x in col[p.loop_start].color[:3])
        pal.setdefault(key, len(pal))
        cell = (int(math.floor(c.x - n.x * 0.5)), int(math.floor(c.y - n.y * 0.5)), int(math.floor(c.z - n.z * 0.5)))
        votes.setdefault(cell, collections.Counter())[pal[key]] += 1
    out[sex] = dict(palette=[list(k) for k in sorted(pal, key=pal.get)], cells=[[*k, v.most_common(1)[0][0]] for k, v in votes.items()])
with open(os.path.join(HERE, 'm1_head.json'), 'w', encoding='utf-8', newline='\n') as fh:
    json.dump(out, fh, separators=(',', ':'))
print('m1_head.json written')
