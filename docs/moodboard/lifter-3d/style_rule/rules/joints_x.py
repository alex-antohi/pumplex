"""Rule: joint widths. How far out the shoulder, hip, knee and ankle sit, per sex, by muscle and fat (STYLE-RULE.md, rule 4).
Numbers: joints_x.json, the factor on the MakeHuman joint's x."""
from . import corners, numbers, women


def apply(ctx):
    """sets ctx.jx {joint: half distance between the two joints, cubes}"""
    table = numbers('joints_x')[ctx.sex]
    J = ctx.mesh['joints']
    ctx.jx = {name: float(corners(table[name], ctx.muscle, ctx.fat)) * abs(J[name + '_L'][0]) for name in ('shoulder', 'hip', 'knee', 'ankle')}
    for name in ('hip', 'knee', 'ankle'):         # rule 24: the women's legs are narrower, the joints move in with them
        ctx.jx[name] *= float(women.at_mm(ctx, J[name + '_L'][2]))
