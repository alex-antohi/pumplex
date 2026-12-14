"""One picture per sex: rows = muscle 0..4 (top to bottom), columns = fat 0..4 (left to right), front + side. Not yet rendered = blank.
python gridsheet.py      writes out/grid_M.png, out/grid_F.png"""
import os
import numpy as np
from skimage import io

HERE = os.path.dirname(os.path.abspath(__file__))


def tile(code, view, trim):
    p = os.path.join(HERE, 'out', 'grid', code, view + '.png')
    img = io.imread(p)[:, :, :3] if os.path.isfile(p) else np.full((600, 500, 3), 255, np.uint8)
    return img[60:, trim:-trim]


for s in 'MF':
    rows = []
    for m in range(5):
        cells = []
        for f in range(5):
            code = '%s%d%d' % (s, m, f)
            c = np.hstack((tile(code, 'front', 90), tile(code, 'side', 100)))
            c[:, -2:] = c[-2:, :] = 180
            cells.append(c)
        rows.append(np.hstack(cells))
    io.imsave(os.path.join(HERE, 'out', 'grid_%s.png' % s), np.vstack(rows), check_contrast=False)
