"""Rule: clothes lengths (STYLE-RULE.md, rule 17). One default outfit: shirt and shorts. It only sets colour codes; it does not change the shape of the body.
The shorts run from the lower hem to the upper hem; the shirt covers the trunk from the upper hem up. Both hems are a share of the way from the hip joint to the belt
joint, so they follow the joints on every body. The shares are method 1's (rules/clothes.json, made by measure/measure_clothes.py)."""
import json
import os

import numpy as np

from . import colours

with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'clothes.json'), encoding='utf-8') as fh:
    _T = json.load(fh)
LOW_SHARE, HIGH_SHARE = _T['low_share'], _T['high_share']
_CLOTHES = (colours.SKIN, colours.TOP, colours.BOTTOM)


def hems(ctx):
    """(lower hem of the shorts, hem of the shirt = upper edge of the shorts), cubes above the floor"""
    hip, belt = ctx.lm['hip'], ctx.lm['belt']
    return hip + LOW_SHARE * (belt - hip), hip + HIGH_SHARE * (belt - hip)


def apply(ctx):
    low, high = hems(ctx)
    g = ctx.grid
    z = np.arange(g.lab.shape[2]) + 0.5
    zone = np.where(z >= high, 2, np.where(z >= low, 1, 0))           # 0 skin, 1 shorts, 2 shirt
    for pid in (colours.TRUNK, colours.THIGH_L, colours.THIGH_R):
        idx = np.argwhere(g.lab == pid)
        if not len(idx):
            continue
        cur = g.code[idx[:, 0], idx[:, 1], idx[:, 2]]
        cloth = (cur[:, None, :] == np.array(_CLOTHES)[None]).all(2).any(1)       # skin, shirt or shorts only; hair, visor, boots stay
        zn = zone[idx[:, 2]]
        new = np.where(zn[:, None] == 2, colours.TOP, np.where(zn[:, None] == 1, colours.BOTTOM, colours.SKIN))
        g.code[idx[cloth, 0], idx[cloth, 1], idx[cloth, 2]] = new[cloth].astype(np.uint8)
