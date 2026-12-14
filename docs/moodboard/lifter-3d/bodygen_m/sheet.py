"""contact sheet of the sweep previews, for picking slider values by eye. python sheet.py <out.png> <code> [<code> ...]"""
import os, sys
import numpy as np
from skimage import io

HERE = os.path.dirname(os.path.abspath(__file__))
dest, codes = sys.argv[1], sys.argv[2:]
tiles = []
for c in codes:
    pair = [io.imread(os.path.join(HERE, 'out', c, n + '.png'))[:, :, :3] for n in ('front', 'side')]
    tiles.append(np.hstack((pair[0][:, 60:-60], pair[1][:, 140:-140])))
while len(tiles) % 5 and len(tiles) > 5:
    tiles.append(np.full_like(tiles[0], 255))
rows = [np.hstack(tiles[i:i + 5]) for i in range(0, len(tiles), 5)]
io.imsave(dest, np.vstack(rows))
