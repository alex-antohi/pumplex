"""Rule: colour codes. Every cube carries (palette group, column), never a colour (STYLE-RULE.md, rule 10).
The groups are the app's (lib/views/palette_atlas.dart): 0 fixed, 1 skin, 2 hair, 4 top, 5 bottom, 6 shoes."""

SKIN, HAIR, TOP, BOTTOM, BOOT, SOLE = (1, 2), (2, 2), (4, 2), (5, 2), (6, 2), (6, 0)
VISOR = (0, 18)         # the cyan of the fixed row

# part ids in the grid and the part names of the finished body
TRUNK, UPPER_L, UPPER_R, FORE_L, FORE_R, THIGH_L, THIGH_R, SHIN_L, SHIN_R, HEAD, FIST_L, FIST_R, BOOT_L, BOOT_R = range(1, 15)
PART_NAMES = {TRUNK: 'trunk', UPPER_L: 'upper_arm_L', UPPER_R: 'upper_arm_R', FORE_L: 'forearm_L', FORE_R: 'forearm_R', THIGH_L: 'thigh_L',
              THIGH_R: 'thigh_R', SHIN_L: 'shin_L', SHIN_R: 'shin_R', HEAD: 'head', FIST_L: 'fist_L', FIST_R: 'fist_R', BOOT_L: 'boot_L',
              BOOT_R: 'boot_R'}


def trunk(ctx, z):
    """a trunk row at height z (cubes above floor): shirt from the belt up, shorts from the hip joint up, skin below"""
    return TOP if z >= ctx.lm['belt'] else BOTTOM if z >= ctx.lm['hip'] else SKIN


def leg(ctx, z):
    return BOTTOM if ctx.lm['hip'] <= z < ctx.lm['belt'] else SKIN
