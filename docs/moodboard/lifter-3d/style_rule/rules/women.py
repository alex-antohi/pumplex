"""Rule: the women's lower body is narrower (STYLE-RULE.md, rule 24), and the mesh bulk (rule 25).
Women: the width of the hips, the shorts, the thighs and the knees is 0.92 of the rule 13 width at fat 0 and 0.85 at fat 4 (in between by fat, at every muscle).
Over the height it is the full change from the knee to the hips (method 1 rows 38 to 70), half of it at row 20, none at the boots (row 14) and none at the
waist (row 82). The joints move in with the legs. The rows are method 1 rows: the height of the body is divided by the scale."""
import numpy as np

LEAN, HEAVY = 0.92, 0.85
ROWS = [14, 20, 38, 70, 82]
SHARE = [0.0, 0.5, 1.0, 1.0, 0.0]        # how much of the change is used at that row


def share(row):
    """how much of the women's change is used at a method 1 row (0 to 1)"""
    return np.interp(row, ROWS, SHARE)


def factor(ctx, row):
    """the width factor at method 1 rows (array or number): 1 for men"""
    row = np.asarray(row, float)
    if ctx.sex != 'F':
        return np.ones_like(row)
    full = LEAN + (HEAVY - LEAN) * ctx.fat / 4.0
    return 1 - (1 - full) * share(row)


def at_mm(ctx, z_mm):
    """the factor at MakeHuman heights (mm)"""
    return factor(ctx, ctx.height_of(np.asarray(z_mm, float)) / ctx.scale)
