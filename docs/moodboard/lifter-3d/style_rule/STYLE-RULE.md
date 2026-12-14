# STYLE RULE: a MakeHuman body with the method 1 look

Version 1 (14 December 2026, style ticket 01). It is the eye test round R2 (`../style_test/eye/`), written as general rules.
The same rules apply to every body. No rule reads the data of one body.

Spec: `docs/wiki/wiki/analyses/style-spec.md`. Decisions: D216, ADR 0002.

## The entry and the finished body

```python
from style_rule import build
body = build(sex, height_cm, muscle, fat)     # 'M' / 'F', cm, 0..4, 0..4
```

| Key | What it is |
|---|---|
| `cube_mm` | the edge of one cube (rule 1) |
| `parts` | 14 rigid parts: `trunk`, `head`, and `upper_arm`, `forearm`, `fist`, `thigh`, `shin`, `boot` (`_L` and `_R`). Each has `cubes` (n x 3 integers) and `codes` (n x 2: palette group, column) |
| `joints`, `parents` | the 17 joints in cubes, and the parent of each joint |
| `rest_abduction_deg` | how far each arm turns out so that it does not touch the body (rule 9) |

- **Frame** (the same as today's skeleton files): X right (L = -X), Y back (the face is -Y), Z up. The sole is at z = -142. A cube (x, y, z) fills x..x+1, y..y+1, z..z+1.
- **Body codes.** The entry takes named values, so it has no code order. The body list and the check page use the `GLOSSARY.md` body code: **sex, fat, muscle** (M04 = muscle 4, fat 0). The eye test used sex, muscle, fat: its M40 is our M04.
- The same inputs give the same cubes. Muscle and fat can be values between the steps.
- No Blender. The MakeHuman body is made in numpy (`makehuman.py`). It uses the sliders, pose and joints of `../bodygen_m/`, and one level of Catmull-Clark.

## The layout (tickets 02-14 build on it)

| Where | What |
|---|---|
| `entry.py` | only calls the rules in order |
| `rules/<rule>.py` | one file per rule, with its numbers; measured tables are `rules/<rule>.json` |
| `tests/test_<rule>.py` | one test file per rule; a test calls only the entry and checks only the finished body |
| this file | one section per rule |
| `bodies.json` | the body list for the check page: add a body there, not in the page code |
| `measure/freeze.py` | measures the `.json` tables on method 1. The module reads no method 1 file |

Run all tests from `docs/moodboard/lifter-3d/`:

```
uv run --with numpy --with scipy --with pillow python -B -m unittest discover -s style_rule/tests -t .
```

The order inside `entry.py`: MakeHuman body, proportions, legs, trunk, arms, look parts, skeleton.

## Rule 1. Cube size

- **What:** one cube is 12.8 mm for every lifter. A body has `height / 12.8 mm` rows (137 at 175 cm).
- **Why:** it is method 1's size at 175 cm. A taller lifter has more cubes, and the pixel style stays the same (D216).
- **Numbers:** `rules/cubes.py`.
- **Test:** `tests/test_cube_size.py`: the size is 12.8 mm, the body is as tall as asked (within one cube), a taller body has more cubes.

## Rule 2. Proportions

- **What:** the head has a fixed number of rows above the neck joint (M 30, F 28). Under the neck joint, every joint sits at method 1's share of the neck height. The MakeHuman surface is moved in height between these joints. Heights above the floor at method 1's neck height of 107.5 cubes: ankle 18.5, knee 37.5, wrist 60, hip 56.5, belt 74.5, elbow 79, chest 85. The shoulder depends on sex, muscle and fat (98 to 103).
- **Why:** method 1 has a big head, short legs and a long trunk. The head stays the same size at every height.
- **Numbers:** `rules/proportions.py`.
- **Test:** `tests/test_proportions.py`: sole on the floor, neck joint one head under the top, joints in order, hip, knee and elbow at their shares.

## Rule 3. Style factors (width and depth)

- **What:** each region of the MakeHuman body gets a width factor and a depth factor. The factor is a straight line in muscle, from the mean of method 1's lean bodies to the mean of its muscle 4 bodies. Between the region heights it is a smooth (monotone cubic) curve. The trunk uses the width factor only (its depth is rule 7).
- **Why:** MakeHuman sizes are those of a real person. Method 1 is much wider, and more so with muscle.
- **Numbers:** `rules/widths.json` (from `../style_test/factors_joints.csv`), `rules/widths.py`.
- **Test:** `tests/test_style_factors.py`: muscle 4 has a chest and a thigh at least 15 % wider than muscle 0.
- **Not yet:** fat and sex do not change these factors. Tickets 04 and 08 do that.

## Rule 4. Joint widths

- **What:** the distance of the shoulder, hip, knee and ankle from the middle is MakeHuman's distance times a factor. The factor depends on sex, muscle and fat (between the 4 corner bodies of each sex). The elbow and wrist hang under the shoulder.
- **Why:** method 1 puts wide shoulders on muscle and wide legs under fat bodies.
- **Numbers:** `rules/joints_x.json`, `rules/joints_x.py`.
- **Test:** `tests/test_joint_widths.py`: left and right are mirrored; muscle moves the shoulders out 25 % or more; fat moves hips, knees and ankles out 30 % or more.

## Rule 5. Square cross-sections

- **What:** every row is a superellipse of power 2.6 (an ellipse has 2). The row sizes are smoothed along the height (gaussian, 1.3 rows).
- **Why:** flat sides let the light fall in 3 clear tones.
- **Numbers:** `rules/cross_section.py`.
- **Test:** `tests/test_cross_section.py`: trunk rows fill more than 0.815 of their box (an ellipse fills 0.785).

## Rule 6. Square shoulders

- **What:** every trunk row above the shoulder joint has the width of the shoulder row, up to the neck joint. The upper arm has a flat cap up to the same height.
- **Why:** method 1's boxy top.
- **Numbers:** `rules/shoulders.py`.
- **Test:** `tests/test_shoulders.py`: the top trunk rows have one width; trunk and upper arms end at the neck joint.

## Rule 7. Side depth

- **What:** the trunk's reach to the front and to the back comes from a table by sex, muscle and fat, at 8 heights from the crotch to the neck. It grows with the body's height. Each row is centred on the body line.
- **Why:** the side view shows chest, belly, buttock and bust, as in the eye test.
- **Numbers:** `rules/side_depth.json` (from the section rules in `../blender/pilot/generator/sections.py`), `rules/side_depth.py`.
- **Test:** `tests/test_side_depth.py`: fat 4 is at least 30 % deeper than fat 0 at the belt and the chest.

## Rule 8. Straight legs

- **What:** each leg is centred on the line ankle - knee - hip. Above the upper thigh the size is constant. From the upper thigh to the knee it gets smaller in a straight line, to method 1's knee / thigh share (width about 0.81, depth 0.86 to 0.80, by muscle). Nothing below the knee is wider than the knee. The legs end at the crotch, a tenth of the leg length under the hip joint.
- **Why:** no leg bulges above the knee.
- **Numbers:** `rules/legs.json`, `rules/legs.py`.
- **Test:** `tests/test_legs.py`: the shin is not wider than the knee; the thigh gets thinner downward (1 cube play); the shin is centred on the joint line.

## Rule 9. Arms

- **What:**
  - The arm hangs straight under the shoulder joint, at method 1's length. The elbow row cuts upper arm and forearm.
  - Width and depth get method 1's upper arm factor (by muscle).
  - The deltoid cap: the 6 rows under the shoulder joint take the widest row. Above the middle of the upper arm, a row is never thinner than the row under it (no notch).
  - Above the arm rows, a flat cap goes up to the neck joint.
  - The rest angle is the smallest turn (0.5 degree steps) at which the arm does not touch the trunk or a leg. The cubes stay straight; the renderer and the engine turn them.
- **Why:** arms look strong and hang away from the body.
- **Numbers:** `rules/arms.json`, `rules/arms.py`.
- **Test:** `tests/test_arms.py`: no notch on the outer edge; the arm is under the shoulder joint; turned by the rest angle it touches nothing.

## Rule 10. Colour codes

- **What:** every cube has a code (palette group, column) of the app's lifter art. Skin (1, 2), hair (2, 2), shirt (4, 2), shorts (5, 2), boots (6, 2), sole (6, 0), visor (0, 18). The shirt is from the belt up, the shorts from the hip joint to the belt.
- **Why:** the app's palette gives the skin (D204) and the outfit (D203). The renderer's light picks the tone.
- **Numbers:** `rules/colours.py`.
- **Test:** `tests/test_colour_codes.py`: every code has a colour in `assets/body/lifter/palette.png`; shirt, shorts and skin are in their places.
- **Not yet:** the hem places are the eye test's. Ticket 06 ties them to method 1. Detail lines are ticket 07.

## Rule 11. Look parts

**These are first, plain shapes.** The eye test took method 1's own objects, which the module must not read. Ticket 05 (head) and ticket 09 (fists, forearms, boots) replace them.

- **What:**
  - Head: one size per sex, on a short neck, with hair on top and at the back and a cyan visor. It does not change with height, muscle or fat.
  - Fists: a box at the wrist, 2 cubes wider than the wrist on each side.
  - Boots: from the floor to 3 rows above the ankle joint, 1.5 times the MakeHuman foot length, longer to the front. The two boots do not merge. They take the whole lower shin.
- **Why:** the body needs a head, hands and feet to be a finished body.
- **Numbers:** `rules/look_parts.py`.
- **Test:** `tests/test_look_parts.py`: hair and visor; same head at every height and muscle; fist not narrower than the wrist; boots apart and pointing forward.

## Rule 12. Skeleton

- **What:** 17 joints with the names and parents of `../bodygen_m/`: pelvis, j_belt, j_chest, neck, head, and shoulder, elbow, wrist, hip, knee, ankle (`_L`, `_R`). Height from rule 2, x from rule 4. Front to back, a joint keeps its place inside its MakeHuman section, in the section of the finished body.
- **Why:** each joint moves with the body around it, so it stays inside.
- **Numbers:** `rules/skeleton.py`.
- **Test:** `tests/test_skeleton.py`: 17 joints and parents; every joint lies inside a part that meets there.
- **Not yet:** balance is the engine's job, so the body has no lean. The full skeleton file is ticket 13.

## Checks on all parts

- `tests/test_parts.py`: all 14 parts exist, each part is one connected piece (cube faces touch), and no cube is in two parts.
- `tests/test_inputs.py`: the entry needs no Blender and reads no method 1 file; the same inputs give the same body.
- `tests/test_body_list.py`: every body in `bodies.json` builds.
