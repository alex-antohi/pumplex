"""Rule: square shoulders. The trunk top is flat, at shoulder width, up to the neck joint (STYLE-RULE.md, rule 6)."""
import numpy as np


def apply(ctx, ks, hw):
    """ks: trunk rows (cubes above floor), hw: their half widths -> the half widths with the flat top"""
    i = int(np.argmin(np.abs(ks + 0.5 - ctx.lm['shoulder'])))
    out = hw.copy()
    out[ks + 0.5 > ctx.lm['shoulder']] = hw[i]
    return out
