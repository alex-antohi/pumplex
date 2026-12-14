"""Rule: square cross-sections (STYLE-RULE.md, rule 5)."""
import numpy as np

N = 2.6             # superellipse power of every row: 2 = an ellipse, more = a squarer row
SMOOTH_ROWS = 1.3   # the row profiles are smoothed along the height with this many rows (gaussian)

_t = (np.arange(4000) + 0.5) / 4000
_w = (1 - _t ** N) ** (1 / N)
KAPPA = float((_t * _w).sum() / _w.sum())        # the middle of a half row is this share of its reach
