"""Write a finished body (the output of build) to one .npz file, for a reader that cannot run the module (Blender's Python)."""
import json

import numpy as np

META = ('sex', 'height_cm', 'muscle', 'fat', 'cube_mm', 'joints', 'parents', 'rest_abduction_deg')


def save(body, path):
    """path (.npz): 'meta' = the JSON of the values in META; 'cubes:<part>' and 'codes:<part>' for every part"""
    arrays = {'meta': np.array(json.dumps({k: body[k] for k in META}))}
    for name, part in body['parts'].items():
        arrays['cubes:' + name] = part['cubes'].astype(np.int32)
        arrays['codes:' + name] = part['codes'].astype(np.uint8)
    np.savez_compressed(path, **arrays)
