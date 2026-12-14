"""blender -b ../blender/lifter_base3.blend -P m04/dump_old.py : the old M04's head, forearms, hands and shoes
(world vertices in voxel units = px, z floor -142, front -y) -> m04/old_parts.npz. Reads the old file only."""
import os
import bpy
import numpy as np

out = {}
for key, name in dict(head='M04_head', fore_a='fore_L', fore_b='fore_R', hand_a='hand_L', hand_b='hand_R', shoe_a='shoe_L', shoe_b='shoe_R').items():
    o = bpy.data.objects[name]
    M = o.matrix_world
    out[key + '_v'] = np.array([M @ v.co for v in o.data.vertices], np.float32)
    faces = [list(p.vertices) for p in o.data.polygons]
    assert all(len(f) == 4 for f in faces), name
    out[key + '_q'] = np.array(faces, np.int32)
np.savez_compressed(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'old_parts.npz'), **out)
