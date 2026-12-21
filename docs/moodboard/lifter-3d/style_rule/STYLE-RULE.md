# STYLE RULE: a MakeHuman body with the method 1 look

Version 2 (14 December 2026). Version 1 (style ticket 01) is the eye test round R2 (`../style_test/eye/`), written as general rules.
Rule 13 (style ticket 04) gives the legs and hips their own factors, by sex, muscle and fat.
Rules 15 and 16 (style ticket 08) do the same for the trunk above the belly and the upper arms, with the female shape and the V shape.
Rule 11 (style ticket 09) gives the forearms, fists and boots method 1's own shape, from art saved in the module.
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
| `export.py` | writes a finished body to one `.npz` file, for Blender |
| `render/`, `page/` | the check page and its pictures (below) |
| `measure/make_head.py`, `measure/dump_head.py`, `measure/dump_neck.py` | make `rules/head.json` and `tests/m1_neck_outline.json` (rule 14) from method 1's heads. The module reads none of them |
| `measure/measure_clothes.py` | makes `rules/clothes.json` (rule 17) from `measure/m1_rows.json` and method 1's joints. The module reads no method 1 file |
| `measure/freeze_detail.py` | measures the detail lines (rule 18) on method 1's front faces (`measure/m1_front.json`, made by `measure/dump_m1_front.py` with Blender): writes `rules/detail_lines.json` and `tests/m1_detail.json` |
| `measure/freeze_limbs.py`, `measure/compare_limbs.py` | the light and dark areas of the limbs in method 1's lit front pictures (rule 18): `freeze_limbs.py` writes `tests/m1_limbs.json`; `compare_limbs.py` prints method 1, the plain body and the new picture per zone. `dump_m1_front.py --limbs` dumps the arm parts (`measure/m1_front_limbs.json`) |
| `measure/dump_look.py`, `measure/freeze_look.py` | make `rules/look_parts.json` (rule 11) and `tests/m1_look.json` from method 1's forearms, hands and shoes (`measure/m1_look.json`, made by `dump_look.py` with Blender). The module reads none of them |
| `measure/freeze.py` | measures the `.json` tables on method 1. The module reads no method 1 file. It calls `measure/freeze_trunk.py` (rules 15, 16) at the end |

Run all tests from `docs/moodboard/lifter-3d/` (first builds the missing bodies on 4 cores; finished bodies stay in `style_rule/cache/bodies/` until the rule changes):

```
uv run --with numpy --with scipy --with pillow python -B style_rule/tests/run.py [test names]
```

The plain `python -B -m unittest discover -s style_rule/tests -t .` also works, one body after the other.

The order inside `entry.py`: MakeHuman body, proportions, legs, trunk, arms, look parts (head, fists, boots), clothes (rule 17), detail lines (rule 18), skeleton.

## The check page

Method 1 beside the rule-built body, front and side, with PASS / FAIL and a note per body.
Page: http://localhost:8139/docs/moodboard/lifter-3d/style_rule/page/index.html (repo server: `repo-pages` in `.claude/launch.json`).

Run both commands from `docs/moodboard/lifter-3d/`.

**Render** the bodies of `bodies.json` (all, or some by `<code>_<height>`):

```
uv run --with numpy --with scipy python -B style_rule/render/render.py
uv run --with numpy --with scipy python -B style_rule/render/render.py M04_175 F44_175
```

- It waits while another Blender runs, then uses one Blender process.
- Method 1's camera, sun and outline (`../blender/light_render.py`), 1 cube = 1 pixel, saved 4 times larger. A body taller than the view gets more rows, not smaller cubes.
- The colours of the codes are method 1's (`render/blender_render.py`), so that only the shape differs on the page.
- Pictures go to `render/frames/<code>_<height>/`, their dates to `render/frames.json`. A date stays while the picture is the same.
- The arms are turned out by the rest angle in whole cubes, with even edges (`render/turn.py`, 15 December 2026). A turned cube does not sit on the pixel grid, and that gave the arm edges small teeth. From the neck outward the top line of trunk and arm never goes up again: arm cubes that stick up after the turn are taken away (owner marks "a little lumpy the shoulders" on M00 and F00, "a small spike in the shoulder" on M40).

**Save marks:** start the saver, then mark on the page.

```
uv run python -B style_rule/page/save_marks.py
```

- Marks and notes go to `page/marks.json`. The render command does not touch this file.
- Without the saver the page says so. The browser keeps the marks and sends them when the page next finds the saver.
- A mark holds the picture it was made on. After a new render with a different picture, the page asks to look again.
- `eye_test` in `marks.json`: the eye test result from the spec. The page adds the marks of the eye test page (`eye:<BODY>`) from the browser that holds them.

## Rule 1. Cube size

- **What:** one cube is 12.8 mm for every lifter. A body has `height / 12.8 mm` rows (137 at 175 cm).
- **Why:** it is method 1's size at 175 cm. A taller lifter has more cubes, and the pixel style stays the same (D216).
- **Numbers:** `rules/cubes.py`.
- **Test:** `tests/test_cube_size.py`: the size is 12.8 mm, the body is as tall as asked (within one cube), a taller body has more cubes.

## Rule 2. Proportions

- **What:** the head has a fixed number of rows above the neck joint (M 30, F 28). Under the neck joint, every joint sits at method 1's share of the neck height. The MakeHuman surface is moved in height between these joints. Heights above the floor at method 1's neck height of 107.5 cubes: ankle 18.5, knee 37.5, wrist 60, hip 56.5, belt 74.5, elbow 79, chest 85. The shoulder depends on sex, muscle and fat (98 to 103).
- **Why:** method 1 has a big head, short legs and a long trunk. The head stays the same size from 175 cm up; under 175 cm the whole body, head too, is made smaller (rule 35).
- **Numbers:** `rules/proportions.py`.
- **Test:** `tests/test_proportions.py`: sole on the floor, neck joint one head under the top, joints in order, hip, knee and elbow at their shares.

## Rule 3. Style factors (width and depth)

- **What:** each region of the MakeHuman body gets a width factor and a depth factor. The factor is a straight line in muscle, from the mean of method 1's lean bodies to the mean of its muscle 4 bodies. Between the region heights it is a smooth (monotone cubic) curve. The trunk uses the width factor only (its depth is rule 7).
- **Why:** MakeHuman sizes are those of a real person. Method 1 is much wider, and more so with muscle.
- **Numbers:** `rules/widths.json` (from `../style_test/factors_joints.csv`), `rules/widths.py`.
- **Test:** `tests/test_style_factors.py`: muscle 4 has a chest and a thigh at least 15 % wider than muscle 0.
- **Legs and hips:** the factors of the shin, thigh and hip regions come from rule 13, not from this table.
- **Trunk above the hips:** the factors of the waist, chest and shoulder regions come from rule 15 (by sex, muscle and fat), not from this table. The neck regions still come from this table.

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

- **What:** the trunk's reach to the front and to the back comes from a table by sex, muscle and fat, at 9 heights from the crotch to the neck: crotch 55, hips 61, belly 67 (rule 13), waist 74.5, 80, 86, 92, 97, a top section just under the shoulder joint (101, rule 15), and the neck (108). It grows with the body's height. Every row keeps its own front and back reach: it is not centred on the body line. So the side view has method 1's front share at every height (rules 19 and 20). **From the knee to row 100 the reach comes from rule 20's table, not from this one;** this table now gives only the neck rows above it.
- **Why:** the side view shows chest, belly, buttock and bust, as in the eye test.
- **Numbers:** (the reach of the rows below row 100 is now rule 20; this table still gives the neck rows) `rules/side_depth.json` (the hip and neck rows from the section rules in `../blender/pilot/generator/sections.py` and rule 13; the waist to top rows from rule 15), `rules/side_depth.py`.
- **Test:** `tests/test_side_depth.py`: fat 4 is at least 30 % deeper than fat 0 at the belt and the chest.

## Rule 8. Straight legs

- **What:** each leg is centred on the line ankle - knee - hip. Above the upper thigh the size is constant. From the upper thigh to the knee it gets smaller in a straight line, to method 1's knee / thigh share (by sex, muscle and fat: width 0.76 to 0.86, depth 0.76 to 0.96; fitted by rule 13). Below the knee no row is wider than the row above it, so nothing is wider than the knee in the front view. The depth of the shin is the calf of rule 22 (owner, 15 December 2026). The legs end at the crotch (rule 21), a share of the way from the hip joint to the belt joint.
- **Why:** no leg bulges above the knee.
- **Numbers:** `rules/legs.json`, `rules/legs.py`.
- **Test:** `tests/test_legs.py`: the shin is not wider than the knee; the thigh and the shin get thinner downward (1 cube play); the shin is centred on the joint line.

## Rule 9. Arms

- **What:**
  - The arm hangs straight under the shoulder joint, at method 1's length. The elbow row cuts upper arm and forearm.
  - Upper arm width and depth: the median MakeHuman size of the middle of the upper arm, times a factor that changes in a straight line from the elbow to the shoulder (rule 16). The MakeHuman arm itself is thin and lumpy near the shoulder, so its rows are not used.
  - (15 December 2026: the upper arm no longer moves out for the trunk row; it is built whole in its own layer, see roundness below.) The forearm and the fist are rule 11: they keep method 1's place, and where they fall into the hip, the cubes are kept apart (rule 11).
  - The deltoid cap: the 3 rows under the shoulder joint take the widest row. Above the middle of the upper arm, a row is never thinner than the row under it (no notch).
  - Above the arm rows the cap goes up to 3 rows under the neck row (`ARM_TOP_BELOW_NECK`), so the shirt shows above the arm in the side view (method 1: arm top 104, trunk top 108). The last 6 rows narrow in the front view (`TOP_ROUND`): a round shoulder, not a corner that points up.
  - The rest angle is the smallest turn (0.5 degree steps) at which the arm does not touch the trunk or a leg. The cubes stay straight; the renderer and the engine turn them.
  - **Roundness in the side view (owner decision, 15 December 2026: "as in calves, muscles need a roundness to them from side view as well").** Upper arm: the front and back reach of each row come from method 1's side view, smooth, by sex, muscle and fat (`rules/arm_curve.json`, made by `measure/freeze_arm_curve.py` from `measure/m1_rows.json`, gaussian 1.5 rows, then 0.8 in the module like the calf). One soft curve at the front and one at the back, fullest in the middle, narrower at the elbow, a round top. The curve grows with the muscle (clear at muscle 4, almost straight at muscle 0); fat makes it softer because method 1's tables do. Method 1's own teeth (a notch at the elbow rows) are not copied: smooth wins. Forearm: method 1's rows (rule 11), fullest under the elbow. The outer edge of the forearm and fist is the median of 9 rows (`smooth_outer_edge`, rule 11): no teeth. Arm cubes are built straight, so a turn by the rest angle gives a clean line; the teeth in the pictures came from 1 to 2 cube steps in the straight edge, not from the turn.
  - **Tests (ArmRound, `tests/test_look_parts.py`):** upper arm front and back reach against method 1's raw rows (limit 4, not the 4 elbow rows); each reach turns at most 3 times (no bump), on 8 corners and 10 bodies between; the curve is clear at muscle 4 and almost straight at muscle 0; the top row is narrower (0.75) and shallower (0.8) than the widest row and ends 2 rows under the trunk top; the forearm upper half is as full as the lower half, at most 4 turns.
  - **Even edges (owner mark on F00, "arms still lumpy", 15 December 2026):** the half width of the upper arm is smoothed (gaussian 4 rows) and set to whole cubes, so a width on a cube boundary cannot flicker in and out. The deltoid is wider than the arm under it only as far as the muscle level allows (`DELTOID_MIN`); under 1 cube of bulge the upper half of the arm has one even width. The outer edge of forearm and fist is the median of 9 rows (rule 11).
  - **Relief at the front (owner, 15 December 2026: "the details can be painted, but shadows will come from lighting"):** depth only, so the light can shade the arm. Smooth bumps along the arm, placed by the joints (`RELIEF_UPPER`, `RELIEF_FORE` in `rules/arms.py`): shoulder muscle round at the front, a groove under it, biceps fullest near the middle, a groove at the elbow, the forearm fullest under the elbow and a small step at the wrist. At most 2 cubes deep, whole cubes, median of 5 rows (no feature of 1 or 2 rows), the weight is 1 in the middle of a row and 0 at its sides: **the width of every row does not change.** The size is `RELIEF_MIN` + (1 - `RELIEF_MIN`) x muscle / 4 (0.1 at muscle 0, so almost flat), times 1 - 0.5 x fat / 4 (soft on fat bodies). A front that is out for 1 row only is cut back. Result: muscle 4 fat 0 changes 300 (M) and 266 (F) arm cubes; muscle 0, none. Not painted: no colour change.
  - **Tests (ArmRelief):** relief at muscle 4 (at least 150 cubes), more than at muscle 2, more than at muscle 0 (at most 40), less at fat 4; no row width changes and no front reach moves more than 2 cubes, with and without `RELIEF_ON`; no tooth. With `RELIEF_ON = False` the first test fails (0 cubes).
  - **Shoulder line (owner mark on M40, M44, F04, F40, F44: "arms look disconnected from the trunk, and the trunk has an upper corner", 15 December 2026):** method 1's shoulder is one line: the arm top is level with the trunk, round only on the outer side. Here: (1) the inner side of the top of the arm stays full and goes 1, then 2 cubes into the trunk (`TOP_OVERLAP`, a ramp over the 8 top rows; those cubes are kept in `ctx.arm_extra`), so there is no gap after the turn; the outer side is round (the edge goes in at least 1 cube every 2 rows, so no wall over 2 rows high; `TOP_ROUND` sets the ratio); the corner is as many rows high as the arm is wider than 6 cubes, 2 to 8 rows (`CORNER_WIDTH`, owner mark on M00 and F00 "shoulders are kinda droopy": the corner was 8 rows on every arm, too much for an arm of 8 cubes; method 1's thin arms are square); the front and back stay round in the side view. (2) After the rest angle is known, `level_shoulder` (called by `entry.py`) takes away the arm cubes that the turn lifts more than `LEVEL_TOLERANCE` (1 cube) above the turned inner top cube, then cuts the outer ends of the trunk above that row in a slope of 1 cube per row (the trapezius): neck, shoulder and arm make one line, the neck and the chest width are not touched. (2b) `fill_shoulder_gap`: from the shoulder joint row up to the slope, trunk cubes fill an air column of 1 to 3 cubes between the outer end of the trunk and the inner side of the arm (a narrow arm left a 3-cube notch on F160). (3) The side edges of the trunk, from the belt to the slope, are the median of 7 rows (`even_trunk_sides`): F40's lumps go, the waist of lean women stays (a slope and a plateau survive a median).
  - **Tests (ArmShoulder):** in the turned pose the top outline from the neck to the outer shoulder never goes up by more than 1 cube after a drop (cube centres are not on the grid), and no step is over 2 cubes, on the 8 corners, 10 bodies between and 150 and 200 cm; the trunk side edges are even. Changed to the new rule: `test_shoulders` (the trunk was flat to the neck; now it goes in 1 cube per row), `test_trunk_arm` (the arm width step 8, the top row is cut by the shoulder level), `test_arms` (the arm centre may be 1.6 cubes in, the overlap; the notch test skips the last 8 rows).
  - **Front widths of the arm (owner marks "f00 arms look like noodles", "shoulder needs to be more defined and rounded", "arms are lumpy", 15 December 2026):** the arm was one even tube. Now one rule for all bodies, from method 1's front picture (`measure/m1_front_limbs.json`, frozen by `measure/freeze_arm_width.py` into `rules/arm_width.json`; the tests read `tests/m1_arm_width.json`): the width of each row of the **upper arm** is method 1's, made soft (never narrower than the row under it, then a gaussian of 1.2 rows), by sex, muscle and fat (bilinear on the 8 corners), whole cubes, growing with the body size. So the shoulder is the widest place and the arm gets narrower down to the elbow (woman of muscle 0: 8 at the shoulder, 6 at the elbow). The inner side keeps the trunk side; odd widths take their extra cube on the outer side. The **forearm** (`look_parts.fit_forearm_width`) gets one hump from the same table: from the wrist up it only gets wider to its fullest row just under the elbow, then only narrower to the elbow; the outer edge is cut or filled, the inner edge stays. The widths change direction only at the elbow, the forearm and the wrist. The upper-arm front goes in or out by 1 cube per row at most below the round top, and `meet_at_elbow` joins the forearm front to the upper arm front (1 cube per row: no light line across the elbow). The groove under the shoulder cap and at the elbow stays (rule 9 relief, muscle 4 strong, muscle 0 weak).
  - **Tests (ArmWidth):** widths against method 1 within 1 cube on the 8 corners (wrist to under the round top, not the 2 elbow rows); the upper arm never gets wider going down, F00's shoulder is 2 cubes wider than its elbow; at most 2 changes of direction from the wrist to the round top (corners and 10 bodies between); the front of the arm changes by 1 cube per row at most around the elbow. Before this change F00's upper arm was 6 cubes wide in every row and the first, second and third test failed.
  - **Elbow and arm lines (check page, 15 December 2026: "the arms look like tubes", "the muscle female was more defined in method 1"):** (1) The elbow is narrow on every body, also at muscle 0 (method 1's M00, F00 and F40): the top row of the forearm loses 1 cube on the outer side (`ELBOW_NOTCH`), the width table is already narrow at the elbow, and the forearm goes out again below it; the elbow groove at the front has at least `ELBOW_MIN` = 0.6 of its size at every muscle and fat (a small real groove; the shoulder and biceps shapes still grow with the muscle). (2) `rules/arm_lines.py` paints thin lines on the front cubes, after the detail lines, as method 1 draws them (no shadows, no light patches; colour codes only, the shape does not change): the crease across the arm at the elbow, 2 rows with the ends 1 row higher (slightly curved), mid-dark, dark in the middle from muscle 2; and from muscle 2 a short line under the shoulder cap over the outer part of the arm (mid-dark, dark in the middle at muscle 4; none at muscle 0). Women and men have the same lines at the same muscle: no factor by sex. Method 1's short line in the middle of the upper arm (M44) is not drawn. (3) Tests (`ArmLines`): the crease on every corner and between, thin; the cap line only from muscle 2; women as men; the forearm's outer edge at the elbow is at least 1 cube in from its fullest rows.
  - **Speed:** `apply_relief` uses one lookup table instead of `np.isin` in every row (the same cubes, checked on M04 and F44).
- **Why:** arms look strong and hang away from the body.
- **Numbers:** `rules/trunk_arm.json` (rule 16), `rules/arms.py`.
- **Test:** `tests/test_arms.py`: no notch on the outer edge; the forearm is under the shoulder joint (up to 3 cubes out, as method 1's), the upper arm too or moved out by up to 3 cubes; turned by the rest angle it touches nothing (the forearm and fist cubes that lie inside the hip count too).

## Rule 10. Colour codes

- **What:** every cube has a code (palette group, column) of the app's lifter art. Skin (1, 2), hair (2, 2), shirt (4, 2), shorts (5, 2), boots (6, 2), sole (6, 0), visor (0, 18). The shirt is from the belt up, the shorts from the hip joint to the belt.
- **Why:** the app's palette gives the skin (D204) and the outfit (D203). The renderer's light picks the tone.
- **Numbers:** `rules/colours.py`.
- **Test:** `tests/test_colour_codes.py`: every code has a colour in `assets/body/lifter/palette.png`; shirt, shorts and skin are in their places.
- **Hems:** rule 17 (clothes.py) sets the shirt and shorts places after all shapes are built. The shirt is from the upper hem up, the shorts between the two hems. Detail lines are ticket 07.

## Rule 11. Look parts

- **What:**
  - Head: rule 14 (head.py) builds it.
  - **Forearm, fist, boot:** one base part for each sex, from method 1's art: the cubes of its forearm (`fore_L`), hand (`hand_L`) and shoe (`shoe_L`) on the lean corner (M00 / F00), with their colour codes, in `rules/look_parts.json` (runs of cubes along x). The module makes a part by looking each target cube up in the base cubes: x and y are scaled, the rows are stretched to the body's height (rows times 175 / height; the boot: 21 rows from the floor to 3 rows above the ankle joint).
  - **Forearm and fist:** the scale factors (width, depth) are tables per sex at 4 or 3 places along the part, between the 4 corners (muscle 0 and 4, fat 0 and 4), and a small x shift (`ox`) against the shoulder joint. `measure/freeze_look.py` fits them: a coordinate search on the finished cubes, until the largest difference in a row is smallest. The forearm goes from the elbow row down to the wrist in method 1's even line, and the fist joins it with no gap. Method 1's forearm and hand overlap at the wrist: the union keeps its shape; the forearm owns the rows from the wrist joint up, the fist the rows under it.
  - **Arm in the hip:** method 1's arm and hip overlap in the straight pose (its pictures turn the arm out). A cube of the arm that falls into a cube of the trunk or a leg is not put in the grid (the trunk keeps it); it goes into `ctx.arm_extra` and joins `forearm_L`, `fist_L` (and R) in the finished body (`merge_arm_overlap`). So a forearm never gets a thin neck at the hip (F40, F44: before, the hip cut the wrist away). Only these arm cubes are in two parts. `rest_abduction_deg` (rule 9) counts them, so the turned arm touches nothing.
  - **Boot:** the base shoe (29 cubes long, 21 high; sole, white stripe, toe cap, boot top and cuff, colour codes only: sole (6,0), boot (6,2) with its tones, stripe (0,25), skin at the top). The length follows the MakeHuman foot length (a factor per sex fitted so that the foot at 175 cm gives 29 cubes). The width is a factor per sex and corner at 4 heights of the boot, times height / 175, and an x shift. The boots take the lower shin (below the boot top).
  - **Arm = own layer (owner's marks on F44, F40, M00):** `arms.apply` builds the upper arm into `ctx.arm_layer`, not into the body grid. `commit_upper_arms` moves it into the grid where the cell is empty; the rest goes into `ctx.arm_extra`, like the forearm. Nothing carves an arm and the arm removes no trunk or leg cube; only the arm's own cubes can share a cell with the hip, in the straight pose. The top of the upper arm is round in the side view (`TOP_ROUND`, depth 0.6 to 1.0 over the last 5 rows, steps under 4 cubes). The forearm and fist x shift `ox` is a list, one value per knot, so the outer edge has no teeth.
  - **Tests (ArmWhole):** arm cube count is equal with and without the trunk and the legs in the build (old build: the forearm lost up to 511 cubes on F44); the trunk, leg and boot counts are equal with and without the upper arm; fist and wrist size against method 1 on 8 corners (limit 2); arm outline, turned by `rest_abduction_deg`, against the left edge of method 1's front picture (limit 5 cubes, upper arm and shoulder rows included); no lump on the forearm edge beyond method 1 + 1 cube (at least 2); upper arm one piece on 8 corners and 10 bodies between them.
- **Why:** the first fists and boots were plain blocks and wedges: the wrist was 2 to 3 cubes wide, the boots had no sole, stripe or top, and the hip cut the arm (owner's notes on M00, F00, F40, M40, F04). D216: the method 1 look.
- **Numbers:** `rules/look_parts.json`, `rules/look_parts.py`. `measure/dump_look.py` (Blender) saves method 1's cubes with colours (`measure/m1_look.json`); `measure/freeze_look.py` makes `rules/look_parts.json` and `tests/m1_look.json` (method 1's rows, and its silhouette from `stand_000.png` and `stand_090.png`, 4 px per cube, 1 cube of outline). The module reads no method 1 file.
- **Limit:** **2 cubes (26 mm) on every row**, for the width, the front reach, the back reach and both x edges, for the forearm with the wrist and the fist together (rows from the sole of the fist to the elbow row) and for the boot (rows 0 to 20), on the 8 corners. Last run, largest difference in a row (forearm and fist / boot): M00 1 / 0, M04 2 / 1, M40 1 / 1, M44 2 / 1, F00 1 / 0, F04 2 / 1, F40 2 / 1, F44 2 / 1; mean 0.0 to 1.0 and 0.0 to 0.3.
- **Test:** `tests/test_look_parts.py`: the rows against method 1 (limit above); no row of the arm thinner than method 1's thinnest row minus the limit; the wrist is one piece with the forearm and the fist (8 corners and 10 bodies between them: fat 2 and muscle 2, men and women, 160 and 190 cm); every row from the fist to the elbow has cubes, no row under 0.6 of the median, no step over 4 cubes; the fist is at least as wide as the wrist and as deep (so it shows in the side view); boot rows and both x edges; the boot length follows the foot length (taller body, longer boot; 29 cubes at 175 cm); boots point forward and do not merge; sole, white stripe and boot colour; the silhouette at the boots (left and right edge of the front picture, front and back edge of the side picture, with the picture's outline) against method 1's pictures. The arm itself is not compared with the pictures: method 1's pictures turn the arm out, and ours turns by `rest_abduction_deg` in the renderer. The arm in the side view is hidden behind the hip, so the side picture shows only the boot.
- **Not yet:** the forearm has method 1's own tone marks only (no new detail lines). M22 and F22 are not compared with method 1 (ticket 12).

## Rule 12. Skeleton

- **What:** 17 joints with the names and parents of `../bodygen_m/`: pelvis, j_belt, j_chest, neck, head, and shoulder, elbow, wrist, hip, knee, ankle (`_L`, `_R`). Height from rule 2, x from rule 4. Front to back, a joint keeps its place inside its MakeHuman section, in the section of the finished body.
- **Why:** each joint moves with the body around it, so it stays inside.
- **Numbers:** `rules/skeleton.py`.
- **Test:** `tests/test_skeleton.py`: 17 joints and parents; every joint lies inside a part that meets there.
- **Not yet:** balance is the engine's job, so the body has no lean. The full skeleton file is below (ticket 13).

### The skeleton file (ticket 13)

- **What:** `skeleton_file.py` writes a finished body in the full format of the lift engine (`blender/engine/skeletons/<code>.json`): joints, landmarks, bones, parts with box and voxels, centre of mass, metrics. The engine reads it unchanged (`fk.load_skeleton`, `fk.prepare`). The 8 corners are in `style_rule/skeletons/` (`M00 M04 M40 M44 F00 F04 F40 F44`: sex, fat, muscle). The old files are not touched. Make them again: `uv run --with numpy --with scipy --with pillow python -B -m style_rule.skeleton_file`.
- **Units:** 1 unit = 1 cube (old files: 1 px = 1 voxel). X right (L = -X), Y back, Z up, sole at -142. Only the L side is stored for parts with 2 sides.
- **Parts:** the engine names. `chest`, `belly`, `pelvis` are the trunk cut at the height of `j_chest` and `j_belt` (by the cube centre). `hand` = fist, `shoe` = boot. `shoulder_cap` = the upper arm cubes within 7 of the shoulder joint. Box = exact cube box. Voxels = cube count. `total_voxels` and `com` come from all the cubes.
- **Extra joints:** `arms_root` (shoulder height, centre), `scapula_*` (= shoulder), `forearm_twist_*` (= elbow). Landmarks: `toe` (sole + 1, 0.5 in front of the boot), `fingertip` (bottom of the fist, under the wrist), `head_top`.
- **Guesses:** `head_px` = head rows - 6 (as in the old files). The pelvis joint lies under the pelvis box (the crotch gap, up to 3 cubes), as in rule 12.
- **Test:** `tests/test_skeleton_file.py`.

## Rule 13. Legs and hips

- **What:** the legs and hips have their own style factors, per sex, between the 4 corner bodies (muscle 0 and 4, fat 0 and 4) of that sex. They change with muscle and fat together.
  - Legs: width and depth factors for the ankle, calf, knee and upper thigh, and the knee / thigh share of rule 8.
  - Hips (crotch to belly): width factors, and the trunk depth and its front share (rule 7).
- **Why:** muscle alone made F44's legs and hips much too thin (crotch width 54 cubes, method 1 has 72).
- **Numbers:** `rules/leg_hip.json`, `rules/legs.json`, the hip rows of `rules/side_depth.json`. `measure/freeze.py` fits them: it builds each corner and changes the numbers until the finished body has method 1's sizes. Method 1's cubes are in `measure/m1_rows.json` (made with Blender by `measure/dump_m1.py`).
- **Places:** heights in cubes above the floor on method 1, placed between the joints: shin 23, 31, 35; knee 38; thigh 42, 47, 51; hips 55, 61, 67. A leg size is one leg; a hip size is trunk and both thighs.
- **Limit:** each width and depth is within 2 cubes (26 mm) of method 1. Below the knee the target is not more than method 1's knee (rule 8 wins).
- **Test:** `tests/test_leg_hip.py`, on the 8 corners, against `tests/m1_legs_hips.json`. `tests/test_legs.py` checks on the same 8 corners that no shin is wider than the knee and no leg bulges above it.
- **Waist and above:** rule 15.

## Rule 14. Head and neck

- **What:**
  - One big head for each sex: method 1's fat 0 head (M 24 rows, 22 cubes wide; F 22 rows, 18 wide), saved as rows in `rules/head.json`. Hair on top, a 3-row cyan visor all round, one dark row under it, hair at the back down 5 rows, a fringe of skin on the front, skin below. The module does not read method 1's files.
  - The head has the same size at every height from 175 cm up (under 175 cm: rule 35). Muscle does not change it.
  - Fat widens the head row by row, in a straight line from method 1's fat 0 head to its fat 4 head (M 22 to 26 wide, F 18 to 22; the visor rows stay). The two chin rows (the last 2 rows of the head) are at least 2 cubes wider than the neck, so that the chin shows over it: this is the one place where the head follows muscle.
  - The neck (6 rows under the head) is method 1's neck: its box (width and front and back reach) at the 4 corners of muscle and fat, bilinear. M: 14 x 13 cubes at muscle 0 fat 0, 16 x 15 at muscle 4, 18 x 17 at fat 4. F: 10 x 9, 12 x 11 (muscle 4 or fat 4), 16 x 15 (both). Fat and muscle thicken it; nothing else does. The dark line under its first 2 rows is a detail line (`rules/detail_lines.py`).
  - **The side of the head (15 December 2026).** The side of method 1's head is painted into the head table (`side` in `rules/head.json`, from the art and the 3D head of method 1): the ear (a dark outline with a lighter inside, under the visor, in the middle of the head), the hair line with the sideburn, and the tones and glints of the visor along the whole side. The ear is a painted detail, not a shape: method 1's side is flat there. Only the cube at each end of a row (the cube that shows in the side view) is painted, on both sides, the same. Shadows are not painted: a skin or hair tone of method 1 becomes the plain skin or hair code, the light makes the tone. The hair at the back under the visor follows method 1's hair line. The ear and the hair line move with the side of the face when fat widens the head. The rounded corners at the front and the back are not painted (they show in the front view), except the visor band, which is painted at the back corners and at the outer 2 cubes of the front ones.
  - **The front of the head: strands, fringe and nose (15 December 2026).** Method 1's front art is in the head table too (`front` in `rules/head.json`). Hair rows above the visor rim: the hair strands (the darker and lighter hair lines, in method 1's codes (2, 0), (2, 1), (2, 3)), without the outer 3 columns of a row (the light shapes the hair there) and without any cube that has no neighbour strand cube (no loose cubes); the fringe (the broken line where the forehead skin meets the hair, with its dark end pixels only where they touch each other). The nose: the short dark skin line (1, 0) and (1, 1), 2 cubes wide, in the middle, in the 5 rows under the visor band, on both sexes. Tones that come only from the light (the lit side of the face, the cheek shade) are not painted. Painted on the most forward cube of each column, so the strands and the nose move with the face when fat widens it.
  - ANSUR II as a limit: its neck circumference grows +40% (M) and +37% (F) from fat 0 to fat 4. Method 1's neck grows less (M +29%, F +20% at muscle 0), so the rule uses method 1's size.
- **Why:** owner's answers Q8, Q11, Q12 (`grill_style_rule_2026-12-14.md`): one base head per sex, fat widens face and neck, muscle only the neck, the same head at every height. The first version of this rule grew the neck by the real ANSUR amount, with a symmetric box: the side view showed a block as deep as the head. Method 1's neck is short and clearly narrower than the head, with the chin in front of it.
- **Numbers:** `rules/head.json`, `rules/head.py`. `measure/dump_head.py` and `measure/dump_neck.py` (Blender) save method 1's heads and head outlines (`measure/m1_head.json`, `measure/m1_neck.json`); `measure/make_head.py` (numpy) makes `rules/head.json`, `tests/m1_neck_outline.json` and `tests/m1_head_side.json` from them and from method 1's art colours (`pilot/M04/art.json`).
- **Test:** `tests/test_head_side.py`: in the side view, the ear and the hair line under the visor are at method 1's place (within 1 cube, both ways: nothing missing, nothing extra), on 8 bodies of both sexes, at 160 to 190 cm; the hair strands and the nose are at method 1's place in the front view (within 1 cube, both ways, 6 bodies at fat 0); the front view codes of the visor, the mouth and the cheeks (not the 2 outer columns of a row, not the hair rows and the nose) are the same as before the side was painted (`tests/head_front.json`). The ear test failed on the head before the change (no ear, on all 8 bodies). `tests/test_head.py`: muscle does not change the head (apart from the chin rows); the same head at 150, 175 and 200 cm; fat 4 has a wider face and chin than fat 0; fat and muscle thicken the neck; the neck is narrower than the head; hair on top, a visor in front and round the back, skin on the face. `tests/test_head_outline.py`: on the 8 corners, on every row of the head and the neck, the width, the front reach and the back reach are within **2 cubes** of method 1 (`tests/m1_neck_outline.json`); the neck is narrower than the chin row and behind it.
- **Limit:** 2 cubes on every row. The largest differences today: 2 cubes at the chin rows (the chin follows the neck, method 1's chin follows muscle by a different amount).
- **Not yet:** eyes, mouth and the front visor glints are detail lines (ticket 07). The head's lean is the engine's job.

## Rule 15. Trunk: waist, chest, shoulders, female shape

- **What:** the trunk above the belly has its own width factors, per sex, between the 4 corner bodies (muscle 0 and 4, fat 0 and 4). They change with muscle and fat together, in the way of rule 13.
  - Widths: factors for 5 regions at method 1's heights (cubes above the floor, placed between the belt, chest and shoulder joints): waist 74.5, 80, 86, 92, 97. The region at the shoulder joint has its own value on bodies whose shoulder joint is 100 or higher (fitted on the row under the joint); on the others it equals the region at 97.
  - The female shape comes from the same numbers per sex: the waist (rows 80 to 92) of a lean woman is 22 wide, the hips 36, the shoulders 28 (method 1), and the bust is deeper than the waist (rule 20).
  - The V shape: the widths are mixed by size (rule 28), so a man gets wider at the chest in even steps of muscle. Only at the shoulders (row 97 and the shoulder joint) the muscle step grows as `muscle ** 0.25` (`widths.V_POWER`), so that muscle 3 is widest at the shoulders. On muscle 4 the shoulder rows are wider than the hips (method 1: 50 and 48). Before rule 28 this correction started at row 86: it hid the fault of the mix by factors.
- **Why:** with width factors by muscle only (rule 3) fat bodies had a waist 41 cubes deep (method 1: 28), a top that was too narrow, and no female waist.
- **Numbers:** `rules/trunk_arm.json` (widths). `measure/freeze_trunk.py` fits them: it builds each corner and changes the numbers (8 rounds, damped) until the finished body has method 1's sizes. Method 1's cubes are in `measure/m1_rows.json` (`measure/dump_m1.py`, Blender); the measured sizes are in `tests/m1_trunk_arms.json`.
- **Limit:** each width is within 2 cubes (26 mm) of method 1 at the 5 heights and the top row; rows between the samples within 4 cubes. In the last run the corners are on the method 1 widths at the sample rows.
- **Test:** `tests/test_trunk_arm.py` on the 8 corners: trunk widths against method 1; muscle 3 and 4 men have their widest row at the shoulders; the female waist; no waves (a row at most 4 cubes wider or narrower than the row under it, belt to shoulder joint).
- **Depth:** the front and back reach of the rows is rule 20 (this rule fitted it at the sample rows before; the table of rule 20 replaced it).

## Rule 16. Upper arms

- **What:** upper arm width and depth factors per sex, between the 4 corner bodies, at the elbow end and at the shoulder end of the upper arm (a straight line between them). The reference size is the median MakeHuman upper arm in the middle of the bone (0.15 to 0.7 of its length), so the arm has no lumps. Sample heights: 82, 88, 94 and 97 (method 1).
- **Why:** the arms were thin and lumpy (width 12 to 16 and back on F44).
- **Numbers:** `rules/trunk_arm.json` (`arm`), fitted by `measure/freeze_trunk.py` on method 1's upper arm and deltoid (`upper_L` and `shoulder_L` of the pilot bodies).
- **Limit:** width, depth and outer edge each within 2 cubes of method 1 (last run: at most 2 in width, 2 in depth, 1 in the outer edge).
- **Test:** `tests/test_trunk_arm.py`: the upper arms against method 1; an upper arm row is at most 3 cubes wider or narrower than the row under it.
- **Forearm:** since ticket 09 the forearm is rule 11. The upper arm depth on M00 was compared with method 1 (mean difference 0.0, at most 1 cube): no change.

## Rule 17. Clothes lengths

- **What:** one default outfit, shirt and shorts. The rule only sets colour codes; it does not change the shape. Both hems are a share of the way from the hip joint to the belt joint, so they follow the joints on every body and height.
  - Lower hem of the shorts = hip joint + 0.0833 x (belt joint - hip joint). On the legs, skin below it.
  - Upper hem of the shorts = shirt hem = hip joint + 0.9722 x (belt joint - hip joint). The shirt is the trunk from here up.
  - A cube row takes its colour by its centre height. The shares are method 1's, in cubes above the floor: shorts from 58 to 74 on all 8 corner bodies, hip joint 56.5, belt joint 74.5 (hem 1.5 over the hip joint, 0.5 under the belt joint).
- **Why:** the eye test had the shorts from the hip joint to the belt joint: the lower hem was 1.5 cubes too low and, on women, the shirt hem sat 1 to 2 cubes too low, so the shorts looked tall.
- **Numbers:** `rules/clothes.json` (method 1 per body, and the two shares), `rules/clothes.py`. `measure/measure_clothes.py` makes the table from `measure/m1_rows.json` (the `shorts` object of each corner) and the pilot joints.
- **Result (175 cm, cubes above the floor, hem / method 1):** men (4 corners): lower 58 / 58, upper 74 / 74, no difference. Women (4 corners): lower 59 / 58, upper 75 / 74, 1 cube higher, because the joints of the rule 2 woman sit 1 cube higher (hip 57.3, belt 75.5). The front render shows the same on the pixels: men 0, women 1 cube.
- **Test:** `tests/test_clothes.py`: on 13 bodies (150 to 200 cm) both hems are the same share between the joints (half a row of play); the shirt starts where the shorts end; no shorts below the lower hem; on the 8 corners both hems are within 1 cube of method 1.
- **Not yet:** the sleeves and the neck stay skin and shirt as before. Detail lines (belt, seams) are ticket 07.

## Rule 18. Detail lines

- **What:** thin lines of a darker or lighter tone of the cube's own colour, as method 1 draws them. Colour codes only: no cube moves. The rule runs after the clothes and draws on the most forward cube of each column, so it takes the group of the cube under it (shirt, shorts or skin) and only changes the column (0 dark, 1 mid-dark, 2 plain, 3 light, 4 lightest). A hem that moves does not break a line.
  - **Trunk:** the sternum (the middle pair, from under the neck, with a gap where the pec line crosses; dark last row), the pec line (both sides, dark ends), the navel (two dark cubes, two mid-dark over them), the abs (bars of 6 or 5 cubes beside the middle line, every 4 rows under the pec line, dark inner end) and, from fat 2, the belly line over the belt. The middle line goes on from the pec line to the navel while there are abs.
  - **Strength:** every number is a corner table (m0f0, m4f0, m0f4, m4f4) per sex, as in rule 13: the abs rows are 3 (M) or 2 (F) at muscle 4 and fat 0, none at muscle 0 and none at fat 4; the pec line and the highlights are none on lean men and full on strong or fat bodies; the belly line comes with fat. A line with a weight under 0.5 is not drawn (the navel).
  - **Knees:** on every body, both legs: a dark 2 x 2 mark on the outer edge, a light patch beside it (4 cubes at fat 0, none at fat 4), a dark cube near the inner edge, a mid-dark cube in the middle of the knee cap.
  - **Head:** the visor gets its tones (a light top row, the visor colour with white glints, blue at the sides of the lower row, a dark rim over and under it); the mouth (M: 8 dark + 2 darker cubes, F: 4 lips); a blush on women (2 x 2 cubes on each cheek); the first two neck rows under the chin are dark skin (method 1's line under the chin, which the new head has no shape for).
  - **Heights:** method 1's rows times the body's scale (rule 2). Head rows count from the top of the head, so they are the same at every height.
- **Why:** the bodies looked plain: method 1's detail marks are what shows muscle at the size of the app (D216).
- **Numbers:** `rules/detail_lines.json`, `rules/detail_lines.py`. `measure/freeze_detail.py` measures them once from `measure/m1_front.json` (method 1's front faces and colours of the 8 corner bodies, made with Blender by `measure/dump_m1_front.py`). The module reads no method 1 file.
- **Test:** `tests/test_detail_lines.py` on the 8 corners against `tests/m1_detail.json`: pec row, abs rows (the same number), sternum, navel, highlights and belly line within 2 rows of method 1 (sternum within 4); muscle makes more lines, step by step; fat hides the abs; every knee has dark marks; the visor, glints, mouth and chin line are method 1's; the lines change colour codes only (shape equal with the rule switched off); a line follows a moved hem.
- **Older tests:** two older tests allowed only the plain code; they now allow the detail tones of the same group (`tests/test_colour_codes.py`, `tests/test_head.py`).
- **Shorts lines:** the row of the lower hem is the darkest tone of the shorts on the front half of the legs; the row of skin under it is dark; the first 2 rows of the crotch are dark on the middle pair (x -1 and 0); from there a mid-dark seam on the middle pair goes up to row 69 (5 rows under the upper hem). Method 1 draws the seam on one cube (x -1): here both cubes of the middle pair, as the sternum. See rule 21.
- **Chest line: round under each breast (15 December 2026):** measured on method 1's front cube codes (`tests/m1_bust.json`, made by `measure/freeze_bust.py`; F00, F04, F40, F44, M04, M44). A woman has two curves, one under each breast: a gap of 2 cubes at each side of the middle pair, the first cube (|x| 3) and the next one row up, the lowest part over the breast, and an outer end that goes steeply up to the side of the trunk: 5 rows over the last fifth of the half width (method 1: 3 to 7), ending 1 cube from the edge; the line goes over the whole chest width. The lowest row is `pec_z` (rule 20). A man's line starts at |x| 3, is straight and rises 3 rows over its last 3 cubes (M04 3, M44 2). The rise is the square of the way (slow, then steep), the same on both sides, and a steep part is filled upward (no gaps). The painted light bars over the line (two rows of chest highlights) are removed: method 1 has them in its codes, but they are light on the body, not details (owner: the details can be painted, shadows and light come from the lighting). Test: `test_the_chest_line_is_method_1s_curve_under_each_breast` compares the lowest row (2 rows), the inner end, the rise of the outer end (3 rows) and the reach with method 1 on the 4 women and on M04 and M44, on both sides; it fails with the earlier lines (women +2, men straight). Other rules draw their own cubes at the very edge of the row (the armhole line): the test leaves the last 3 cubes of the flat part out.
- **Style lines all round the body (15 December 2026):** measured on method 1's cube codes of every vertical face (`measure/dump_m1_faces.py` writes `measure/m1_faces.json`: front, back, left and right faces of trunk, shorts and leg, with the colour). Only method 1's own codes are copied. Rows are method 1's rows times the body's scale, set from the joints. (1) *Waistband*: the top 3 rows of the shorts are the light tone (column 3) and the row under them is mid-dark (column 1), on every cube of the row, front, sides and back (method 1: rows 71 to 73 light, row 70 mid-dark, all 8 corners; at 150 cm the band is 2 rows, at 200 cm 4 rows). (2) *Hem line*: the lowest shorts row is dark (column 0) and the skin row under it is dark, on every cube of the leg, front, back and both sides. (3) *Chest line in the side view*: on row 97 the outermost cubes of both sides are mid-dark at every depth from the front to the middle plane, with a tick of 2 cubes wide and 3 rows high behind the middle plane (the back of the ribs). At the side the 2 outermost cubes are marked, because the arm overlap step (rule 11) cuts the outermost cube of a few rows at the armpit. (4) *Back*: the spine is 5 rows on the middle pair (2 mid-dark rows from row 104, 3 dark rows under them) and each shoulder blade has a short mid-dark mark (2 rows, rows 101 and 102, 6 cubes left and 5 right of the middle). Tests (`StyleLines` in `test_detail_lines.py`): the waistband and its line close round the whole body on the 8 corner kinds at 150, 175 and 200 cm; the hem line goes round both legs; the chest line goes round the side; the spine is where method 1 has it. All fail with the earlier build (54 subtests). Not added, and why: the folds on the inner side of the shorts legs and the small fold marks on the upper chest are not measured yet (method 1 has a few dark cubes there, they need a clean rule first).
- **Belly fold and side ab lines (15 December 2026):** the belly fold is flat in the middle and curves UP at its outer ends, as in method 1's pictures of M40, M44, F40 and F44 (an earlier version turned it down: wrong, fixed the same day). The inner part is straight at the belly row, half way out (`cover x 0.5` of the half width); then it goes on over 0.45 of the half width and rises 8 rows (method 1's) at the end, with the square of the way out (1 row after 4 cubes, 3 after 8, 8 at the end), the same on both sides, with no gaps (a steep part is filled upward). Tones: the darkest at the inner end and at the end of the flat part, mid-dark on the rising part. The chest line is described in the next point. The side ab lines are two dark lines at 0.65 of the half width, from the pec line down 14 rows, leaning in to 0.45, the last 4 rows the darkest tone; method 1's front pictures show them on M04 only (a table in `rules/detail_lines.py`: lean and strong man). Test: `tests/test_detail_lines.py` (the fold rises 6 to 10 rows, only up toward the side, on both sides; the pec line rises 1 to 3 rows on F, 0 on M); both fail on a flat line.
- **Details are painted, shadows come from the light (owner decision, 15 December 2026):** "the details can be painted, but shadows will come from lighting". The arms and legs have no painted shadows and no painted light patches: no crease bands (shoulder, elbow, wrist, knee) and no patches (biceps, thigh, shin). An earlier version of this rule painted them; it was removed the same day. Reason: in method 1's front art (`measure/m1_front.json`) most cubes at the knee and on the limbs have the plain skin colour; the knee band and the muscle tones in its pictures are the render light on the shape. The shape of the muscles is the job of tickets 09 and 04. Painted on the arms and legs stay only method 1's own detail marks: the knee marks above, the fist marks (rule 11) and the shorts hem and seam lines. The upper arm is plain skin.
  - **Knee marks, side view:** the marks start one column in from the outer edge of the leg. The cube on the edge shows its side face in the side view, where method 1 has no mark. The marks are method 1's own (a 2 x 4 dark block in its front art), so they stay; but a cube has one colour on all its faces, so the dark block still shows a little in the side view (2 x 4 cubes inside the shade band, as before but one column further in). Open for the owner.
  - **Test:** `tests/test_detail_lines.py`: on the 8 corners the upper arm is all plain and, on the legs, only the knee rows (35 to 42) and the rows under the shorts hem have another skin tone than the plain one. It fails when the limb shading is switched on.
  - **Measured data for the shape tickets:** `measure/freeze_limbs.py` writes `tests/m1_limbs.json` (the share of light and dark cubes per limb zone in method 1's lit pictures, and in the plain body); `measure/compare_limbs.py` prints method 1, the plain body and the new picture per zone, to check that the real light gives the same light and dark areas. Nothing is painted from it.
- **Not yet:** the lat lines of method 1 (M04, M44 only), the nose line, and the painted light side (method 1 draws its lines darker on one side: here both sides are equal, the render light gives the shade). Forearms, fists and boots: rule 11.

## Rule 19. Buttock

- **What:** the trunk rows are not centred on the body line. Each row keeps its front and back reach, so the buttock sticks out at the back with a fold where it meets the thigh, as in method 1 (most on M40, M44, F40, F44). The front view does not change: only the y of the rows moves.
- **Limit:** the back edge of every row from 50 to 72 is within 2 cubes (26 mm) of method 1 on the 8 corners; the buttock is as far behind the upper thigh as in method 1 (row 61 against row 52), within 2 cubes. Last run: at most 2 cubes (mean 0.3 to 0.7).
- **Numbers:** none of its own. `measure/freeze_buttock.py` saves method 1's hip profile to `tests/m1_buttock.json`. Rule 20 now sets the reach of these rows row by row.
- **Test:** `tests/test_buttock.py`.

## Rule 20. Side outline

- **What:** the front and back reach of every trunk row and every thigh row (from the knee to method 1's row 100) is a table, by sex, muscle and fat together (bilinear between the 4 corners of each sex): method 1's own edges row by row, smoothed along the height (gaussian 1.5 rows: this takes out the teeth, the 1-row spikes and steps that method 1 has). **Smooth wins over an exact copy** where method 1 has a point or teeth (D216: copy the look, not the faults). On the back edge, rows 53 to 66 (fading out by row 72), the edge is first widened by a 5-row dilation, so the buttock keeps its highest reach (within 1 cube) but is a round curve over more rows, with a soft fold into the thigh. The built rows get whole cubes, then a median of 5 rows takes out any dent or spike of 2 rows or less (`rules/outline.py`). The edges are those of all method 1 parts seen in the side view: the torso, the shorts, the thigh, **and the shoulder blades and the traps** (`blade_L`, `trap_L`: back reach 10 to 12 at rows 84 to 100). A row is one superellipse, so the blades are a back reach of the whole row: the simple shape for the side outline; the front view does not change. The rows are not centred on the body line, so the side view has method 1's belly, bust, chest, buttock and the fold under the buttock. Rows are placed by the joints (ankle, knee, hip, belt, chest, shoulder, neck) and the reach grows with the body's size. Above row 100 the neck rules of rule 7 take over in 4 rows. Only the y of the rows is set: no width changes (the front view is the same).
  - The thigh keeps its width of rule 8. Its reach is the table's, but it never gets deeper going down (no bulge above the knee), and the shin has its own depth, the calf (rule 22).
- **Why:** reach at 5 sample rows and a MakeHuman shape in between (rules 7 and 15) left a bump on the back, a notch at the top of the shirt, and a step of 4 to 6 cubes where the thigh meets the shorts; the thigh was centred on the leg line while method 1's thigh sits further back. Row 73, under the belt, was 3 to 4 cubes too far forward on fat bodies.
- **Numbers:** `rules/outline.json`, `rules/outline.py`. `measure/freeze_outline.py` makes it from `measure/m1_rows.json` and saves the raw edges to `tests/m1_outline.json`. `measure/freeze_side_picture.py` reads method 1's side pictures (`stand_090.png`, 4 px per cube, back on the left) into `tests/m1_side_picture.json`: a second source that the rule does not use.
- **Limit:** the front and the back edge of every row (the trunk and the left thigh together) is within 2 cubes (26 mm) of method 1 on the 8 corners, with no looser limit between sample rows (last run: at most 2 front, 1 back; mean 0.0 to 0.2). The outline of every body (the corners and 10 bodies between them: fat 2 and muscle 2, both sexes, 150 to 200 cm) changes by at most 2 cubes from one row to the next, and its second difference is at most 3 (no bump or notch; method 1's own rows have steps of 2 to 4).
- **Picture limit:** the front and the back edge of every row from the knee to row 100 are within 2 cubes of the silhouette of method 1's side picture (last run: at most 1 cube on all 8 corners, mean 0.2 to 0.4). Waves: from the belt (row 74) to row 100 the back and the front edge change direction no more often, and fall back no deeper, than the most wavy of method 1's 8 pictures (back: 4 turns, 3 cubes; front: 4 turns, 6 cubes), on the 8 corners and on the 10 bodies between them.
- **Test:** `tests/test_outline.py` (rows against the rule's table, rows against the picture, waves, steps and bumps). On the first version of the rule (torso parts only, no blades) the picture test failed on 41 checks and the wave test on 11; they pass now. `tests/test_trunk_arm.py` now checks the trunk width only: its depth and front share left out the blades (the depth is this rule's). `tests/test_legs.py` stays as it was, except that it checks the width of the shin only (rule 22).
- **Round buttock and no teeth:** `test_the_buttock_is_round` (at least 7 rows within 1 cube of the highest back reach, rows 53 to 72; before: a point with 5 or 6 on M04, M44, F40 and F44) and `test_no_tooth_in_the_side_line` (no row further in or out than both neighbours: front rows 52 to 100, back belt to row 100). On the shape before this change they failed (9 tooth checks, 4 round checks); they pass now. The 2-cube limit holds on every row, so no looser limit is needed. The buttock gets up to 2 cubes more than method 1 on rows 58 to 66.
- **Fold at the pec line (15 December 2026):** the owner saw that the line of rule 18 (the underbust of a woman) sat in the middle of the bust in the side view. The row of the fold is taken from rule 18's own number (`detail_lines.pec_z`, in `rules/outline.py`: the line and the fold can not move apart at any height, muscle or fat). The front reach is fullest from 1 to 4 rows over the line (the highest reach of the outline near the line, as before) and goes back in by 1 cube at the line (women, and men with muscle 3 or 4; none on the others). Only the front reach changes (not the back, the buttock or any width). The tooth filter runs after the fold, and the bust is at least 2 rows high, so it stays.
- **No dent between the chest and the waist (15 December 2026):** the owner saw lumpy pectorals and ribs (M04, M00) and a lumpy bust (F44). From the row just over the line down to method 1's row 80 the front never comes out again (`no_dent` in `rules/outline.py`): the ribs are not further out than the chest. Bodies with fat 2 or more have a belly: below the smallest reach of that part the front may come out once, in one wide curve. From the fullest part up to the neck the front changes by at most 2 cubes from row to row (it was 3 on F44).
- **Larger limit (15 December 2026):** method 1 has no fold there, so the front edge on the rows from 16 under to 5 over the pec line (the chest, the ribs and the bust) may be 3 cubes (not 2) from method 1 and from its picture (`BUST_LIMIT`, `BUST_ROWS` in `tests/test_outline.py`). All other rows keep 2.
- **Fold test:** `test_the_front_goes_back_in_at_the_pec_line`: women, and men with muscle 3 or 4 and fat up to 3, on the corners, 10 bodies between them and 6 bodies of 150 to 200 cm: going down from the lowest row of the fullest part (the 6 rows over the line), the first row that is 1 cube less is the row of the line, or 1 row from it. Without the fold it fails on 17 bodies.
- **Dent test:** `test_no_dent_between_the_chest_and_the_waist`: from method 1's row 96 down to row 80 the front of the trunk does not come out again (fat 0 and 1), or comes out at most once (fat 2 or more), on the 8 corners, 10 bodies between them and 7 bodies of 150 to 200 cm. Without `no_dent` it fails on 7 of them (M04, M00, M(160,3,1), M(150,4,0), M(200,4,0), M(160,0,0), F(190,4,0)).
- **One upper back (15 December 2026):** the owner saw a wobbly upper back on M40 and F40 (the back went out, in and out again by 1 cube). From the top of the trunk down to the small of the back (method 1 rows 74 to 90, the smallest back reach there) the back reach is now the best least squares line with one peak (`one_upper_back` in `rules/outline.py`, whole cubes): out to the upper back, then in. So the back line changes direction only at the upper back, the small of the back and the seat. The test `test_the_back_line_changes_direction_only_three_times` counts at most 2 changes of direction from the top of the trunk to the top of the buttock, on the corners, the bodies between them and 6 bodies of 150 to 200 cm; without the fit it fails on 3 of them. The step at the back of the neck, where the head and neck meet the shoulders, is not in this rule (rule 14).
- **Not yet:** the outline above row 100 is the neck (rule 14); the shin and the arms have their own rules.

## Rule 21. Crotch

- **What:** the legs end, and the trunk starts, one row over the lower hem of the shorts. The gap between the legs starts under the hem, so each leg comes out of the shorts and no row of bare skin joins the legs. The crotch is at the same share of the way from the hip joint to the belt joint on every body and height: 0.1389 (method 1: row 59 between the hip joint at 56.5 and the belt joint at 74.5). The lower hem (rule 17) is row 58: that row of the legs is shorts. Each leg keeps its inner edge at least one cube from the middle (a gap of 2 cubes), as in method 1.
- **Why:** the legs ended a tenth of the leg length under the hip joint (row 52), 6 rows under the hem. A band of bare skin joined both legs under the shorts, so the shorts looked like a short skirt (the owner's mark on F00).
- **Numbers:** `CROTCH` in `rules/proportions.py`; the lines of the hem and the seam are in rule 18 (`rules/detail_lines.py`, `shorts`). `measure/freeze_crotch.py` measures method 1 once from `measure/m1_front.json` into `tests/m1_crotch.json`.
- **Result (175 cm, row of the first cube on the middle line, new / method 1):** men (4 corners) 59 / 59; women (4 corners) 60 / 59, because the joints of the rule 2 woman sit 1 cube higher (the same as the hems, rule 17). Before: M 52, F 50 to 53, against 59.
- **Pelvis joint:** it sits at the height of the hip joint, so it is in the gap, 1 to 3 cubes under the first trunk row, as in method 1. Its depth is that of the first trunk row over it (rule 12; the skeleton test allows 3 cubes).
- **Thigh:** the thigh gets thinner from the upper thigh to the knee along a curve with the power 0.7 (a straight line was 3 cubes too thin at mid thigh on F44, because the legs now reach up to the crotch).
- **Limit:** the crotch row is within 1 row of method 1 on the 8 corners.
- **Test:** `tests/test_crotch.py`, on the 8 corners and on 12 bodies between them and at 150 to 200 cm: the crotch row against method 1; the crotch is one row over the lower hem; no row of skin on the middle line under the belt; the crotch row is shorts; the hem row, the skin row under it, the dark crotch rows and the seam against method 1's tones; the same lines on every body. On the build before this rule the 4 tests of the crotch failed (crotch row 52 against 59, rows 52 to 57 bare skin).
- **Not yet:** the belt band of method 1's shorts (a mid-dark row at 70, light rows 71 to 73) and the painted one-sided seam.

## Rule 22. Calf

- **What:** the shin's front and back reach on every row (from the top of the boot to the knee) is method 1's, by sex, muscle and fat together (bilinear between the 4 corners of each sex), placed by the joints (rule 20's mapping) and growing with the body's size. A round calf at the back under a narrower knee, strong on M04, F04, M44 and F44, small on M00 and F00. The table is the median of 5 rows of method 1's side picture (a tooth of up to 2 rows is taken out) and the rows are smoothed again (gaussian 0.8 rows). It joins the thigh (rule 20) at the knee, which comes from the same picture, so there is no step. The width of the shin does not change: the front view stays straight (rule 8: nothing below the knee is wider than the knee).
- **Decision:** the owner decided on 15 December 2026 that the lower leg has method 1's calf in the side view only ("yes, add the calf from the side only"). This changes the straight-legs rule (rule 8) for the depth only. The old rule had the shin no deeper than the knee row, and `tests/test_legs.py` checked it; it now checks the width only.
- **Numbers:** `rules/calf.json`, `rules/calf.py`. `measure/freeze_calf.py` reads method 1's side pictures (`stand_090.png`, 4 px per cube, as `measure/freeze_side_picture.py`) for rows 21 to 40, and checks them against the `shin_L` cubes of `measure/m1_rows.json` (at most 2 cubes apart on rows 21 to 36). The picture is the source because it shows every part. Raw edges: `tests/m1_calf.json`.
- **Limit:** the front and the back edge of every shin row (rows 21 to 36 of method 1) is within 2 cubes (26 mm) of method 1's picture on the 8 corners (last run: at most 1 cube, mean 0.0 to 0.13).
- **Test:** `tests/test_calf.py`: the edges against the picture on the 8 corners; a round calf (the back at the calf is 2 cubes deeper than at the ankle, and on lean strong bodies than under the knee); smoothness and the join with the knee on the corners and on bodies between them (150 to 200 cm): a step of at most 2 cubes, a second difference of at most 3, the knee edge within 2 cubes; the width of every shin row equal to the build before this rule (`tests/shin_widths.json`). On the straight shin the edge test failed on M04 (3 cubes at the calf) and the round-calf test failed.
- **Not yet:** the boots stay as they are (rule 11). The thigh is rule 23.

## Rule 23. Round thigh

- **What:** the thigh has round muscle shapes in the side view, as the calf has (rule 22). The front (quadriceps) is one wide soft curve: it is fullest in the upper half and goes in above the knee. The back (hamstrings) is a softer curve under the buttock fold and goes in at the back of the knee. The knee is the narrow place between the thigh and the calf. The curves grow with muscle (clear at muscle 4, almost straight at muscle 0). Fat makes them softer (fat 4 takes half away, and most of the knee pinch) and the thigh stays full. The shape is added to rule 20's outline: front up to +1.3 cubes, back up to +0.9 cubes, and the knee goes in up to 1.1 cubes at each edge (also on the top rows of the shin). The offsets are less than 2 cubes, so the edge stays near method 1's picture. The buttock, its fold (rule 19), the crotch (rule 21), the hems and the joints do not change.
- **Decision:** the owner decided on 15 December 2026: "as in calves, muscles need a roundness to them from side view as well". Side view only. This changes rule 20's line "it never gets deeper going down" for the thigh: the front curve now goes in above the knee. The front view does not change (rule 8: the same widths, straight legs).
- **Numbers:** `rules/thigh.py` (4 constants), used in `rules/legs.py`.
- **Limit:** the edge of every thigh and calf row is within 2 cubes (26 mm) of method 1's picture on the 8 corners (last run, rows 38 to 56: at most 2 cubes on M04, M44, F04, F44; at most 1 or 2 on the others).
- **Test:** `tests/test_thigh.py`: the front and back bulge over the straight line between the knee and the top of the thigh (at least 1 cube at muscle 4, and at least 1 cube more than at muscle 0, on both sexes); fat softer, thigh still full; the knee at least 2 cubes (1 cube with fat) narrower in depth than the thigh and than the calf on muscular bodies; the thigh within 2 cubes of the picture; smoothness from the buttock to the boot on the corners and on bodies between them (150 to 200 cm); the thigh widths as before. On the straight thigh the roundness tests failed (the front bulge was 0 to 0.05 cubes, the back 0.2 to 0.6) and the knee test failed.

## Rule 24. Women's lower body narrower

- **What:** the width of the women's hips, shorts, thighs and knees is 0.92 of the rule 13 width at fat 0 and 0.85 at fat 4, in between by fat, at every muscle level. By height (method 1 rows, the body's height divided by its scale): the full change from row 38 to row 70, half of it at row 20, none at row 14 (the boots) and none at row 82 (the waist). The waist, the shoulders, the arms and the boots keep their size. The hip, knee and ankle joints move in with the legs (rule 4) and stay in their parts. The depth, the crotch gap, the hems and the buttock do not change.
- **Decision:** the owner decided on 15 December 2026: "in general the female characters have the lower body a little big in proportions". He chose by picture: B (8 percent narrower) for lean women, C (15 percent) for heavy women. The women now differ from method 1's width on purpose: the tests compare with method 1 times the factor.
- **Numbers:** `rules/women.py` (two factors and the row table), used in `rules/widths.py` (all widths) and `rules/joints_x.py`. Hips at 175 cm (method 1 times factor): F00 34 (33), F04 44 (44), F40 50 (51), F44 62 (61).
- **Test:** `tests/test_women.py` and `tests/test_leg_hip.py` (the factor written out in the test). Before the rule the F00, F40 and F44 hips were 4.9, 9 and 10.8 cubes wider than method 1 times the factor and the tests failed. Because of the narrower legs the "front view is as before" check of `tests/test_calf.py` allows the women's shin to be up to 15 percent narrower.

## Rule 25. Bodies between the corners (the mesh bulk)

- **What:** the factors of the hips, the crotch, the buttock, the belly and the thighs (rule 13) are blended between the 4 corners of a sex by the size they give, not by their own numbers: `factor = blend(corner factor x corner bulk) / bulk of this body`. The bulk is the x width (or y depth) of the MakeHuman trunk between the hip and the belt joints. Before this the heavy corners had small factors on a wide mesh, and a body between the corners got an average factor on a wide mesh: F22 had hips 58 cubes (the lean and the heavy women 38 and 60), the same as F40. At the corners the result is the same as before.
- **Cause found:** the muscle and fat steps of MakeHuman make the mesh much wider at the heavy corners; the factors blended in a straight line do not undo that.
- **Numbers:** `widths.bulk` in `rules/widths.py` (nothing to freeze). Hips at 175 cm: F22 48 (the mean of the 4 women corners: 48), M22 54.
- **Test:** `tests/test_women.py`: a body between the corners (both sexes, 160, 175 and 190 cm) has the hips of the corners' own mix within 3 cubes; F22 is wider than both lean women and narrower than both heavy; the hips never get narrower with more fat or muscle. On the old build 9 of the 14 bodies were off by 3.1 to 4.5 cubes.

## Rule 26. Muscle shapes at the front of the legs

- **What:** cubes are taken away at the front of the columns at the sides of every leg row (the middle column keeps its front: the outline does not change). Cut = 2 x u squared at the thigh (u = 0 in the middle, 1 at the side), less where the thigh is fullest (upper half) and none at the top; a groove above the knee (2 cubes on all columns but the knee cap, which is 35 percent of the half width in the middle); a soft curve of up to 1.4 cubes at the sides of the shin under the knee, and a small lower edge for the knee cap. At most 2 cubes in a column. Clear at muscle 4, 15 percent of it at muscle 0, half of it at fat 4. The rows are smoothed along the height (median of 3).
- **Decision:** the owner, 15 December 2026: "the details can be painted, but shadows will come from lighting". The painted knee band and light patches are gone (ticket 07); the shape gives the light something to shade.
- **Numbers:** `rules/thigh.py` (`TH`, `GROOVE`, `SHIN`, `CAP`, `RELIEF_MIN`), called from `rules/legs.py`.
- **Test:** `tests/test_leg_relief.py`: the width, the front reach and the back reach of every row are as before (12 bodies, `tests/legs_before_relief.json`); the cubes taken away from the thigh at muscle 4 (at least 12) and at muscle 0 (at most 3); the groove above the knee and the knee cap in the middle; the shin curve; fat softer; no single cube sticks out; at most 2 cubes in a column. Without the rule 8 of the 12 checks failed.

## Rule 27. Gap between the legs, even leg edges

- **What:** light must show between the legs. On fat 0 the gap is 4 cubes from 3 rows under the crotch (muscle 0) or from 6 rows under it (muscle 4) down to the boots. With fat the legs come together evenly: the inner edge of the leg is 2.1 cubes from the middle at fat 0 and 1.0 at fat 4 (gap 4 at fat 0 to 2, gap 2 at fat 3 and 4, where the upper thighs may touch). The space comes from the inner side of the leg: the outer line (and the hip width) stays. The gap never gets narrower going down. The outer and the inner edge of the legs have no dent: a median of 3 rows, then the outer edge never goes in and the inner edge never goes out going up. This also takes out the small dents at the knees (M44).
- **Decision:** the owner, 15 December 2026: "the thighs are touching but fat 0 muscle 0, so there is no reason for that" (F00 and F04). Before, the gap was 2 cubes on F00 from row 59 to row 38, on F04 from row 59 to row 43, on M00 from row 58 to row 47 and on M04 from row 58 to row 52; a gap of 2 is black in the picture (1 pixel of outline on each leg).
- **Numbers:** `rules/leg_gap.py` (`OPEN_ABOVE`, `LOWER`, `INNER_LEAN`, `INNER_FAT`), called from `rules/legs.py`. 2.1 and not 2.0, because a cube centre on the edge counts out.
- **Test:** `tests/test_leg_gap.py` on the 8 corners and 7 bodies between them (150 to 200 cm): the gap of 4 on fat 0 from the opening row down; the legs come together with fat; the gap does not get narrower going down; no dent in the outer and inner edge; the outer line moves by 1 cube at most. On the old build the first test failed on 39 checks (4 bodies), the dent test on 5 and the "not narrower going down" test on 2.

## Rule 28. The trunk between the corners (the fast belly)

- **What:** (1) the trunk widths between the belt and the armpit (rows 74.5, 80, 86, 92) are mixed between the 4 corners by the size they give, as rule 25 does for the hips, not by their factors. (2) On women, in the soft part of the trunk (rows 78 to 93, with a ramp of 5 to 6 rows at each end), the belly grows fast with the first fat: at fat 2 it has 67 percent of the way from lean to fat, for the width, the front and the back. At the hips and the chest, and on men everywhere, it is 50 percent. Method 1's M22 has the fast belly too (waist 50), but the owner wants him slimmer (16 December 2026: "looks more fat than muscle 2 fat 2"), so his waist is 46, as wide as his chest, and his belly is up to 3 cubes less deep at the front. (3) Painted lines: fat 2 covers the abs, and the belly fold starts after fat 2. (4) The men's pec line has its full length, almost to the side, from muscle 2 (method 1's M22). A shorter line stays straight: with its end turned up in the middle of the chest it looked like a breast (owner, 16 December 2026).
- **Why:** M22's waist was 6 to 8 cubes too narrow and F22 had a dip of 6 cubes under the armpits (ticket 12). The MakeHuman middle body is slimmer than the mix of the corners, and method 1's middle bodies are fuller than the mix: the share of the way from lean to fat is 0.65 to 0.70 in the soft rows of M22 and F22, in width, front and back.
- **Numbers:** `BELLY_FAST`, `BELLY_ROWS` in `rules/__init__.py`, `SOFT_ROWS` in `rules/widths.py`, `ABS_GONE`, `BELLY_FROM` in `rules/detail_lines.py`. `BELLY_FAST` and `BELLY_ROWS` come from M22 and F22, so these two bodies do not test this rule any more at the belly. The 8 corners do not change (checked cube by cube at 160 and 175 cm).
- **Test:** `tests/test_middle_bodies.py` (M22, F22 against method 1) and `tests/test_belly.py` (all 50 steps of muscle and fat: more fat never gives a smaller belly, and no step jumps).

## Rule 29. A calm front outline (ticket 19, 16 December 2026)

Code: `rules/calm.py`; the arm part runs in `render/turn.py` after the arms turn, the leg and trunk parts in the body. Only the side edges of a part move, row by row (cubes are cut, or copies of the edge cube are added), so the side view does not change.

- Arm and fist: no tooth and no notch of 1 row (fist) or 1 to 2 rows (arm). The notch at the elbow stays.
- Under the elbow the outer edge goes out by 1 cube per row at most (no spike at the fist).
- The shoulder corner is round: the 3 outer columns lose 4, 2 and 1 rows.
- Thigh: the edge goes in by 1 cube per row at most.
- Over the boot the leg leaves the cuff by 1 cube in 2 rows at most. The boot does not change.
- The trunk has no dent in the 16 rows under the armpit.
- Side ab lines (rule 18) are drawn only when there are abs.
- Round 2: from the elbow to the fist an edge of the forearm does not go out and then in again (bulges up to 8 rows are cut).
- The inner edge of the forearm goes one way only (away from the hip), 1 cube in a row at most, with 3 rows or more between two steps. An edge that does
  so is not changed. The forearm gets at most 1 cube thinner.
- The outer edge of the upper arm has no small point under the round of the shoulder (bulges up to 8 rows are cut).
- The round shoulder does not hang over a longer dent (a run of up to 8 rows over it is cut).
- At the hem of the shorts the hip goes out by 1 cube per row at most (the shorts get wider, the thigh is not cut) and has no notch; holes of 1 to 3 cubes between arm and body are filled.
- Over the boot the shin is never further in than the cuff, up to the knee.

Round 4 (the owner picked variant D of the wrist, "Use D"; this replaces the round 2 line on the inner edge of the forearm):

- The forearm gives way, not the fist: the inner edge goes out slowly from the elbow, is on the inner line of the fist at least 6 rows over the hem, and is one straight line from there down.
- After the turn the outer edge of the forearm has no waist: from under the elbow to the fist it keeps one direction (no nub over the fist).
- The arm is turned out by the rest angle of rule 9 plus the smallest whole number of degrees, 0 to 3, that keeps a gap of at least 1 pixel between arm and body from the waist to the fist, and a wrist of at least two thirds of the fist width. This sum is `rest_abduction_deg` of the body and of the skeleton files (`render/turn.py` `smallest_turn`).
- Skin: on the whole forearm the two darkest skin codes of method 1's art become plain skin, on the fist the darkest one. The light still shades them; the finger and knuckle lines stay.

Test: `tests/test_front_outline.py` checks only these geometry faults on all 50 bodies. It does not measure the owner's taste.

## Rule 30. No spikes on a turned body (17 December 2026)

Owner: "the m44 and f44 hasve some spikes when turned at 45 degreee angle".

- A trunk row that gets wider stays round: every depth line grows from its own end (`rules/arms.py` `widen`). Before, all lines were filled to one edge, and the row was a box with sharp corners. The front picture keeps its colour codes.
- A corner cube that sticks out over the rows above and below is taken away (`rules/corners_turned.py`): trunk, head, thighs and shins, each alone and then joined (the shorts hem); upper arm and forearm after the turn. Only where the front and both side pictures keep a cube at its place.
- Outlines and front colour codes do not change. The light shade of some front pixels does, because it follows the 3D shape.
- Fists and boots are not touched: their small corners are part of their shape.

Test: `tests/test_turned_outline.py`.

## Rule 31. The cloth lies over the leg (17 December 2026)

- **What:** seen from behind at 15 to 75 degrees, on both sides, no row of a thigh is further out than the last row of the shorts on the trunk. The back corners of the thigh that are further out are taken away, down to the row where the thigh is thin enough by itself, so no new step appears lower down. A cube goes only where the front picture and both side pictures keep a cube at its place, and only when the thigh stays in one piece. Where a picture needs the cube, it stays (under 0.75 cube).
- **Why:** the owner saw a point under the butt of F44 and M44 in the curl ("slight buut spike on f44"), and accepted the new shape.
- **Not done:** the same rule at the front of the thigh was tried and taken out: it left up to 1.7 cubes on 9 bodies (the colours of the side views), and made 2-piece thighs.
- **Numbers:** `rules/hem_cover.py`, after rule 30 in `entry.py`.
- **Test:** `tests/test_hem_cover.py`, all 50 bodies at the 5 heights.

## Rule 34. No single-cube spike in any silhouette, as the last step (18 December 2026)

Owner: "m22 has spikes at hand, we've been over these spikes for so long, why do they still appear".

- **Cause:** rule 30 cleaned only the trunk, head, legs and the forearm, and only at 15 to 75 degrees. The fist and the boot were left out, the front and the side were not looked at, and steps that ran after it (the even legs, the hem, the turn of the arm, the hand cut and the forearm width of a short body) could make a new spike. So a spike came back after every change.
- **What:** `rules/no_spikes.py` is the last step of a body under 175 cm, in the straight and in the turned pose (rule 35). A spike is a cube that touches only 1 other cube of its silhouette (front, both sides, both 45 degree views). The cubes of its cell are taken away if the front and side pictures keep a cube at their place; if not, the cube moves 1 cube along the line of sight onto an empty place.
- **Only under 175 cm** (`no_spikes.SPIKE_FREE_BELOW`): the bodies of 175 cm and taller are the approved ones, cube by cube. They have 119 spikes on 37 bodies (fist and boot tips at 45 degrees and the sides), listed in `tests/spikes_known_175.json`. To clean them: set `SPIKE_FREE_BELOW` to 1000, empty that file and save `approved_175.json` again (the owner decides).
- **Test:** `tests/test_no_spikes.py`: no spike in 5 views on all 50 bodies at 150 and 162.5 cm; at 175 cm exactly the known ones.

## Rule 35. Heights: a short body is the finished 175 cm body made smaller (21 December 2026)

- The app has 5 heights: 150, 162.5, 175, 187.5 and 200 cm. The rules work for any height. Rows = height / 12.8 mm, rounded (117, 127, 137, 146, 156).
- **What:** a body under 175 cm is the finished 175 cm body of the same sex, muscle and fat, straight pose and turned pose, made smaller by u = height / 175 about the sole (`rules/smaller.py`). A small cube is there when half of it or more lies in the big cubes; it takes the part and the colour with the largest share. Then a cube that is off its part goes to a part that it touches by a face, or is removed (`smaller.one_piece`): the share rule left 1 to 3 loose cubes in some arms. Rule 34 runs last. No other step changes the shape. The finished 175 cm bodies are kept in `cache/small175/`, so a small body takes about 1 to 2 seconds.
- **Thin lines** (mouth, visor edge, ear, chest and ab lines, shorts hem) are thinner than a small cube, so `smaller.keep_lines` draws each of them at its own place times u, in the front, back and side views. It changes colours only.
- **Why:** owner, 21 December 2026: a small body must be the 175 cm body made smaller in every part. The rules that build a body use fixed cube counts, so a body built small got other arms, head and boots. Owner on the result: "the proportions are good on heights".
- **Test:** `tests/test_overlay.py` (each part within 1 cube or 8% of the 175 cm part times u), `tests/test_small_arm.py`, `tests/test_no_spikes.py`, `tests/test_fingerprint.py` (175 cm does not change).
- **Known:** 6 overlay rows are accepted (M23 fist depth and F32 forearm width at 150 cm, F21 upper arm depth at 162.5 cm; listed in `test_overlay.py`). `tests/heights_checks.py` checks outline and part sizes from 175 cm up only; under 175 cm the overlay test covers them, and it reads the drawn lines of trunk and legs as one group.

## Build details from the height work (bodies the rules build: 175 cm and taller)

- The boot width of a body over 175 cm grows with the square root of the height (`look_parts.BOOT_GROW`): the lower leg grows about half as fast as the height.
- The shoulder gap that trunk cubes fill is up to 6 cubes (`arms.SHOULDER_GAP`): short fat men have the widest one.
- When the arms turn, the shoulder line starts at the trunk column next to the arm only if that column reaches the upper half of the arm (`render/turn.py`): on short fat bodies it held only belly cubes and the upper arm was cut away.
- The wrist stays two thirds of the fist or more: the fist gets up to 2 cubes narrower (`rules/calm.py`). The arms turn up to 8 degrees more than the rest angle (`render/turn.py`).
- The pelvis joint is at most 3 cubes under the first trunk row (`rules/skeleton.py`).
- The two legs have the same box (`rules/even_legs.py`): a leg that reaches one cube further than the other one loses that cube.
- A knee, rib or blade mark that has two touching rows or columns at 175 cm has them touching at every height (`rules/detail_lines.py`): the mark gets longer, not broken.
- An ab bar keeps its length: where the shoulder steps widen the row of a bar, the new front columns are plain (`rules/detail_lines.py` gives these rows to `arms.widen`). The chest line wins on a shared row.
- **Test:** `tests/heights_checks.py` (run by name). Known faults that stay are in `tests/heights_known.json`.

## Checks on all parts

- `tests/test_parts.py`: all 14 parts exist, each part is one connected piece (cube faces touch), and no cube is in two parts (except the arm cubes that lie inside the hip, rule 11).
- `tests/test_inputs.py`: the entry needs no Blender and reads no method 1 file; the same inputs give the same body.
- `tests/test_body_list.py`: every body in `bodies.json` builds.
