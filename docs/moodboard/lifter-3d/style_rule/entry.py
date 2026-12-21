"""The entry of the Style rule. It only calls the rules in order; each rule is one file in rules/ with a section in STYLE-RULE.md.

The finished body:
  sex, height_cm, muscle, fat   the inputs
  cube_mm                       the edge of one cube
  parts   {name: {cubes (n,3) int, codes (n,2) uint8}}  a cube (x, y, z) fills [x, x+1] x [y, y+1] x [z, z+1]; code = (palette group, column)
  joints  {name: [x, y, z]}     17 joints at rest, in cubes; parents {name: parent name or None}
  rest_abduction_deg            how far each arm turns out about its shoulder so that it does not touch the body
Frame: X right (L = -X), Y back (face -Y), Z up, the sole at z = -142 (the floor of today's skeleton files)."""
from types import SimpleNamespace

from . import grid, makehuman
from .render import turn
from .rules import arm_lines, arms, calm, clothes, colours, corners_turned, cubes, detail_lines, even_legs, hem_cover, legs, look_parts, proportions, skeleton, trunk
from .rules import no_spikes, smaller


def _full(sex, muscle, fat):
    """(the finished 175 cm body, its turned pose), from the cache"""
    def make():
        big = build(sex, 175, muscle, fat)
        return big, turn.posed(big)
    return smaller.full(sex, muscle, fat, make)


def full175(sex, muscle, fat):
    return _full(sex, muscle, fat)[0]


def _small(sex, height_cm, muscle, fat):
    """a body under 175 cm: the finished 175 cm body made smaller (rules/smaller.py, ticket 10); its turned pose is the 175 cm turned pose made smaller"""
    big, posed = _full(sex, muscle, fat)
    u = height_cm / 175.0
    parts, turned = smaller.resample(big['parts'], u), smaller.resample(posed['parts'], u)
    smaller.keep_lines(parts, big['parts'], u)               # 1-cube lines and face marks (colours only)
    smaller.keep_lines(turned, posed['parts'], u)
    smaller.one_piece(parts)                                 # no loose cube off its part
    smaller.one_piece(turned)
    no_spikes.apply(parts)                                   # rule 34: the last step
    no_spikes.apply(turned)
    return dict(big, height_cm=height_cm, parts=parts, joints=smaller.joints(big['joints'], u), _turned=turned)


def build(sex, height_cm, muscle, fat):
    """a body under 175 cm is the 175 cm body of the same sex, muscle and fat made smaller in all directions by height / 175 (ticket 10, rules/smaller.py)"""
    if sex not in ('M', 'F'):
        raise ValueError('sex must be M or F')
    if not (0 <= muscle <= 4 and 0 <= fat <= 4):
        raise ValueError('muscle and fat are 0..4')
    if height_cm < 175:
        return _small(sex, height_cm, muscle, fat)
    ctx = SimpleNamespace(sex=sex, height_cm=height_cm, muscle=muscle, fat=fat)
    ctx.mesh = makehuman.body(sex, height_cm * 10.0, muscle, fat)
    proportions.apply(ctx)          # joint heights, scales
    ctx.grid = grid.Grid()
    legs.apply(ctx)
    trunk.apply(ctx)                # widths, side depth, square shoulders
    arms.apply(ctx)
    look_parts.apply(ctx)           # head, fists, boots
    clothes.apply(ctx)              # shirt and shorts hems (colour codes only)
    detail_lines.apply(ctx)         # detail lines: colour codes only, after the clothes
    arm_lines.apply(ctx)            # the cap line and the elbow crease of the arm (rule 9)
    joints, parents = skeleton.apply(ctx)
    parts = ctx.grid.parts(colours.PART_NAMES)
    look_parts.merge_arm_overlap(ctx, parts)    # arm cubes that overlap the hip in the straight pose (rule 11)
    deg = arms.rest_abduction(ctx)
    calm.apply(parts)                                   # the leg edges of the front view (rule 29)
    arms.level_shoulder(parts, joints, deg, getattr(ctx, 'short_rows', ()))  # the shoulder line is level in the turned pose (rule 9)
    corners_turned.apply(parts, ('trunk', 'head', 'thigh_L', 'thigh_R', 'shin_L', 'shin_R'))      # no spikes on the turned body
    corners_turned.joined(parts, ('trunk', 'thigh_L', 'thigh_R', 'shin_L', 'shin_R'))                  # nor where the parts meet (the shorts hem)
    even_legs.apply(parts)                                   # one leg reaches no further than the other one
    hem_cover.apply(parts)                                   # the cloth lies over the leg (the back of the thigh under the shorts)
    body = dict(sex=sex, height_cm=height_cm, muscle=muscle, fat=fat, cube_mm=cubes.CUBE_MM, parts=parts, joints=joints, parents=parents,
                rest_abduction_deg=deg)
    body['rest_abduction_deg'] = turn.smallest_turn(body)     # the arm a little away from the hip (rule 29)
    return body
