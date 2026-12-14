"""Rule: cube size. One real size for every lifter (STYLE-RULE.md, rule 1)."""

CUBE_MM = 12.8          # method 1's man (137 cubes from sole to hair) at 175 cm


def rows(height_cm):
    """the number of cube rows from the sole to the top of the head"""
    return int(round(height_cm * 10.0 / CUBE_MM))
