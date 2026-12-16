"""Rule: side outline. How far the trunk and the thigh reach to the front and to the back on every row, by sex, muscle and fat (STYLE-RULE.md, rule 20).
Numbers: outline.json (method 1's edges row by row, smoothed; measure/freeze_outline.py)."""
import numpy as np
from scipy.ndimage import median_filter

from . import belly_fat, corners, numbers
from .proportions import JOINTS_M1, NECK_M1

TOP = 100               # method 1 row: the table ends here (the top of the shoulder block); above it the neck rules of rule 7 are blended in
FADE_ROWS = 4           # rows above the top over which the neck rules take over


def m1_height(ctx, z):
    """the method 1 height (cubes above the floor) of the heights z (cubes) of this body: the joints are the anchors"""
    lm = ctx.lm
    names = ('ankle', 'knee', 'hip', 'belt', 'chest')
    mine = [0.0] + [lm[n] for n in names] + [lm['shoulder'], lm['neck']]
    m1 = [0.0] + [JOINTS_M1[n] for n in names] + [lm['shoulder'] / ctx.scale, NECK_M1]
    return np.interp(z, mine, m1)


def reach(ctx, z):
    """(front reach, back reach) in cubes at the heights z (cubes above the floor, row middles), up to method 1's row TOP"""
    t = numbers('outline')
    h = np.clip(m1_height(ctx, np.asarray(z, float)), t['heights'][0], TOP)
    out = []
    for edge in ('front', 'back'):
        table = np.array([corners({c: t[ctx.sex][c][edge][i] for c in t[ctx.sex]}, ctx.muscle, belly_fat(ctx.sex, ctx.fat, row))
                          for i, row in enumerate(t['heights'])])           # rule 28: the fast belly
        edge = np.interp(h, t['heights'], table) * ctx.scale
        if edge.size > 2:      # whole cubes, and no tooth: a dent or a spike of up to 2 rows takes the value of the rows around it
            edge = median_filter(np.round(edge), size=5, mode="nearest")
        out.append(edge)
    return out[0], out[1]


def blend(ctx, ks, front, back):
    """the rows ks (cubes): the table up to method 1's row TOP, then the old trunk depth (rule 7, the neck rows) taking over in FADE_ROWS rows.
    front, back: the rule 7 reach of these rows"""
    z = ks + 0.5
    f, b = reach(ctx, z)
    top = float(np.interp(TOP, m1_height(ctx, np.linspace(0, ctx.lm['neck'], 2000)), np.linspace(0, ctx.lm['neck'], 2000)))
    over = np.clip((z - top) / (FADE_ROWS * ctx.scale), 0, 1)
    i = int(np.argmin(np.abs(z - top)))
    f_top, b_top = f[i], b[i]
    out = []
    for table, old, old_top in ((f, front, front[i]), (b, back, back[i])):
        fade = np.where(z > top, 1 - over, 1.0)
        out.append(np.where(z > top, old + (table[i] - old_top) * fade, table))
    return np.maximum(fold(ctx, ks, out[0]), 1), np.maximum(one_upper_back(ctx, ks, out[1]), 1)


UNDER_UP, UNDER_DOWN = 4, 7        # method 1 rows over and under the line: the bust is fullest UNDER_UP rows over the line, the fold is gone UNDER_DOWN rows under it
UNDER_MAX = 1.0                    # cubes: the fold at the line (15 December 2026: 1 cube, then the front stays in)
WAIST_M1 = 80                      # method 1 row: from the fullest part of the chest down to here the front does not come out again (except the belly)
STEP_UP = 2                        # cubes: from the fullest part up to the shoulder the front changes by at most this much from one row to the next
STEP_ROWS = 11                      # method 1 rows over the line where STEP_UP counts


def pec_row(ctx):
    """the row of the pec line of rule 18 (the underbust of a woman, the lower edge of the chest muscle of a man): taken from rule 18's own number"""
    from . import detail_lines
    return detail_lines._k(ctx, detail_lines._table(ctx.sex, 'pec_z', ctx))


def fold_depth(ctx, peak):
    """how deep the front goes back in at the line, in cubes: women by the size of the bust; men by muscle (none at muscle 0), less with fat (the belly is in front)"""
    return UNDER_MAX if (ctx.sex == 'F' or ctx.muscle >= 3) else 0.0


def fold(ctx, ks, front):
    """the front reach of the rows ks goes back in at the pec line (rule 18, 15 December 2026): a round bust or chest muscle, fullest 2 to UNDER_UP rows over
    the line at the highest reach that the outline has near the line, and the line is the fold under it. Only the front changes"""
    p = pec_row(ctx)
    d = (ks - p) / ctx.scale                   # rows over (+) or under (-) the line, in method 1 rows
    near = (d >= -2) & (d <= UNDER_UP + 5)
    if not near.any():
        return front
    peak = float(front[near].max())
    a = fold_depth(ctx, peak)
    below = np.interp(d, [-UNDER_DOWN, -2, 0], [0, 1, 1], left=0) * a                          # under the line: back in, smooth to the waist or belly
    over = peak - a * np.clip(1 - d / 2, 0, 1)                                                 # over the line: round, full from 2 rows up
    mix = np.clip((UNDER_UP + 1.5 - d) / 1.5, 0, 1)                                            # over UNDER_UP rows the old shape (the top of the chest, the neck) takes over
    out = np.where(d <= 0, front - below, np.where(d <= UNDER_UP + 1.5, mix * over + (1 - mix) * front, front))
    out = median_filter(np.round(out), size=3, mode='nearest')      # whole cubes, no 1 row tooth (as the table)
    return no_dent(ctx, ks, out, d)


def no_dent(ctx, ks, out, d):
    """15 December 2026 (owner: the chest and the ribs were lumpy in the side view). From the fullest part of the chest or bust (the row just over the line) down to
    WAIST_M1 the front never comes out again: the ribs do not come out further than the chest. Bodies with fat 2 or more have a belly: there the
    front may come out once, below its smallest reach (one wide curve). Over the fullest part the front changes by STEP_UP at most from row to row"""
    out = out.copy()
    idx = np.where((d <= 1) & (m1_height(ctx, ks + 0.5) >= WAIST_M1))[0]
    if len(idx):
        seq = out[idx][::-1]                                           # from the top down
        n = len(seq) if ctx.fat < 2 else int(np.argmin(seq)) + 1
        seq[:n] = np.minimum.accumulate(seq[:n])
        out[idx] = seq[::-1]
        for j in range(idx[-1] + 1, len(ks)):                          # up from the fullest part: even steps
            if d[j] > STEP_ROWS or ks[j] >= ctx.neck_row - 2:
                break
            out[j] = max(out[j], out[j - 1] - STEP_UP)
    return out


LUMBAR_M1 = (74, 90)       # method 1 rows where the small of the back is (the smallest back reach between the upper back and the seat)


def _isotonic(y, increasing):
    """least squares fit of y with a non-decreasing (or non-increasing) line: pool adjacent violators"""
    y = np.asarray(y, float)
    if not increasing:
        return -_isotonic(-y, True)
    blocks = []                                 # [sum, count]
    for v in y:
        blocks.append([v, 1])
        while len(blocks) > 1 and blocks[-2][0] / blocks[-2][1] > blocks[-1][0] / blocks[-1][1]:
            a = blocks.pop()
            blocks[-1][0] += a[0]
            blocks[-1][1] += a[1]
    return np.concatenate([[b[0] / b[1]] * b[1] for b in blocks])


def one_upper_back(ctx, ks, back):
    """15 December 2026 (owner: the upper back is wobbly in the side view). From the top of the trunk down to the small of the back the back reach goes out once
    to the upper back (the shoulder blades) and then in: no 1-cube step out and in again. The back line then changes direction only at the upper back, the small of
    the back and the seat. The best least squares line with one peak, in whole cubes"""
    m1h = m1_height(ctx, ks + 0.5)
    low = np.where((m1h >= LUMBAR_M1[0]) & (m1h <= LUMBAR_M1[1]))[0]
    if not len(low):
        return back
    lumbar = low[int(np.argmin(back[low]))]
    seq = np.asarray(back[lumbar:], float)[::-1]                # from the top of the trunk down to the small of the back
    best = None
    for j in range(len(seq)):
        fit = np.concatenate([_isotonic(seq[:j + 1], True), _isotonic(seq[j:], False)[1:]])
        err = float(((fit - seq) ** 2).sum())
        if best is None or err < best[0] - 1e-9:
            best = (err, fit)
    out = np.asarray(back, float).copy()
    out[lumbar:] = np.round(best[1])[::-1]
    return out
