# PUMPLEX

A gym app where the player's workouts move a pixel-art lifter. These terms cover the lifter: its body and how it moves.

## Lifter bodies

**Body code**:
The name of one lifter body: sex, then fat level 0-4, then muscle level 0-4 (for example M04, F40). There are 50 body codes.
_Avoid_: body type, model number

**Front art**:
The drawn 2D front picture of a body, one for each **Body code**. It is the input of the **Shape rule**.
_Avoid_: sprite, 2D body

**Body engine**:
The part of the system that makes a lifter body: its 3D shape, its skeleton and its mass, from a **Body code**.
_Avoid_: body generator (alone), shape engine

**Shape rule**:
The set of rules that turned the **Front art** of a body into its 3D shape (the first method). It is now the source of the **Method 1 look** and the reference for checks, not the way bodies are made.
_Avoid_: old generator, art method

**Data generator**:
A second way to make bodies, from the ANSUR II body measurements instead of the **Front art**.
_Avoid_: new generator, realistic generator, ANSUR engine

**MakeHuman body**:
A body shape made from the free MakeHuman base body and its own sliders for sex, height, muscle and fat. It gives correct anatomy for any body, but not the game's look.
_Avoid_: option M (outside the history), template mesh, realistic body

**Method 1 look**:
The look of the bodies made with the **Shape rule**: cubes, a big head with hair and visor, square shoulders, boxy limbs, fists, boots, flat 3-tone light and a dark outline. It is the target look for every body. It does not include the faults of those bodies (unbalanced heavy bodies, a head that grows with muscle).
_Avoid_: old look, drawn look, blocky look

**Style rule**:
The rules that change a **MakeHuman body** into a body with the **Method 1 look**. The same rules apply to every body.
_Avoid_: style warp, style table (alone), conversion

**Style factor**:
The scale that the **Style rule** applies to the width or the depth of one body region. It depends on sex, muscle level and fat level.
_Avoid_: warp factor, multiplier

**Look parts**:
The parts taken unchanged from the **Method 1 look**: head with hair and visor, forearms, fists and boots.
_Avoid_: old parts, blocky parts

**Skeleton rules**:
The rules that make the skeleton of every body from M04's one measured skeleton.
_Avoid_: 50 skeletons

**Test body**:
One of the 8 bodies (M04, M00, M40, M44, F00, F04, F40, F44) built and shown to the owner to judge the **Shape rule** and the **Skeleton rules**. A test body is a check of the rules, not a product.
_Avoid_: pilot, pilot body, sample body

## Lifter movement

**Lift engine**:
The part of the system that calculates how a lifter body does a lift: grip, joint paths, balance, posture and timing, from real lifting technique.
_Avoid_: animation engine, moves engine

**Track**:
The joint angles of one body for each frame of one lift, as the **Lift engine** calculates them. The app draws the lifter from tracks.
_Avoid_: animation, clip
