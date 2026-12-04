# Lifter bodies from parts (prototype)

Page: `docs/moodboard/body-comp/index.html` (serve the repo, open `http://localhost:8139/docs/moodboard/body-comp/index.html`).
Generator: `node docs/moodboard/body-comp/parts/parts.mjs` writes `parts/out/`.
Numbers: `node docs/moodboard/body-comp/check.mjs` (the last block is PARTS).

All sizes are atlas px. The atlas is drawn at 2x, so 2 px = 1 art px.

## The idea

Today the arm is not a shape. It is the skin left between the outline and the torso, so it follows the waist and the hand runs into the thigh. The arm fix rebuilt the arm, but it became tapered and round, and the owner liked the boxy art more.

PARTS draws every body from simple boxes. Each part has a size from a small table, a pivot, a draw order and its own 1 px ink outline. The boxes are what makes it boxy. The outlines and draw order are what removes the lumps.

## Parts

| Part | Box (rows) | Width | Pivot | Notes |
|---|---|---|---|---|
| head + neck | 0-33 | today's | - | Copied pixel for pixel from `assets/body/lifter/body.png`. Hair and beards fit exactly. |
| torso (shirt) | 32-67 | chest, straight taper to waist | - | Chest box to row 44, taper to row 58, waist box to 67. |
| shorts (hip zone) | 66-84 | waist + 2, flares to hem by row 76 | - | Shows 68-83, ink hem on 84. Hem is never narrower than the thighs. |
| shoulder cap | 33-47 | upper arm | shoulder | Hidden at rest. Fills the corner when the arm turns. |
| upper arm | 33-60 | upper + 2 | shoulder (arm middle, row 40) | Hangs straight from the chest edge. 2 px corner cut on the outer top. |
| forearm | 57-78 | fore + 2 | elbow (row 58) | Elbow fold drawn in its own frame. |
| hand | 76-87 | hand + 2 | wrist (row 77) | 2 px cut on the bottom corners, knuckle line. |
| thigh | 82-96 | leg | hip (row 84) | Inner edge on the middle line. |
| shin | 95-107 | leg - 2 | knee (row 96) | Steps in 1 art px on the outside. |
| foot (shoe) | 107-121 | leg + 1 | ankle (row 107) | |
| sole | 120-124 | leg + 2 | ankle | White stripe, then the dark sole. Feet line stays on row 124. |

Left and right are mirrors. The outline mirrors exactly on all 50 cells (checked by the generator).

## Size tables

f = fat 0-4, m = muscle 0-4. `ev()` rounds to an even number, so both halves stay the same.

Male: chest `34 + 4m + 3f`, waist `28 + f(6 + 0.5m)`, hip `30 + 3.5m + (6 - 0.5m)f`, thighs `hip - 2`, upper arm `8 + 2.5m + 0.5f`.
Female: chest `26 + 4m + 2.5f`, waist `22 + 0.5m + f(4 + 0.5m)`, thighs `30 + 3m + 6.5f`, hip `max(32 + 3m + 6f, thighs + 2)`, upper arm `6 + 2.2m + 0.5f`.
Both: hem `max(hip, thighs + 2)`, forearm `upper - 4` (upper 12 or more) else `upper - 2`, at least 6; hand `min(upper, forearm + 2)`; one leg = thighs / 2.

Result (rows = muscle 0-4, columns = fat 0-4):

| | m0 | m1 | m2 | m3 | m4 |
|---|---|---|---|---|---|
| M chest | 34 38 40 44 46 | 38 42 44 48 50 | 42 46 48 52 54 | 46 50 52 56 58 | 50 54 56 60 62 |
| M waist | 28 34 40 46 52 | 28 34 42 48 54 | 28 36 42 50 56 | 28 36 44 50 58 | 28 36 44 52 60 |
| M hip | 30 36 42 48 54 | 34 40 44 50 56 | 38 42 48 52 58 | 40 46 50 54 58 | 44 48 52 56 60 |
| M upper arm | 8 8 10 10 10 | 10 12 12 12 12 | 14 14 14 14 16 | 16 16 16 18 18 | 18 18 20 20 20 |
| F chest | 26 28 32 34 36 | 30 32 36 38 40 | 34 36 40 42 44 | 38 40 44 46 48 | 42 44 48 50 52 |
| F waist | 22 26 30 34 38 | 22 28 32 36 40 | 24 28 34 38 44 | 24 30 34 40 46 | 24 30 36 42 48 |
| F hip | 32 38 46 52 58 | 36 42 48 54 62 | 38 44 52 58 64 | 42 48 54 60 68 | 44 50 58 64 70 |
| F upper arm | 6 6 8 8 8 | 8 8 10 10 10 | 10 10 12 12 12 | 12 14 14 14 14 | 14 16 16 16 16 |

Every table grows (or stays) along fat and muscle. Today's drawn source does not (ANALYSIS.md, problem 9). Male and female differ in shoulder : waist : hip: males have the wider chest, females the wider hips and thighs. The numbers stay close to today's measured widths (mostly within 2-4 px).

## Draw order and outlines

Back to front: legs and shoes (1), soles (1.5), shorts (2), shirt (3), head (4), shoulder cap (4.5), upper arm (5), forearm (6), hand (7).

One rule makes the outlines. A part's pixel is ink where it touches empty space, or a part that is behind it (or level with it) and not joined to it. So:
- The arm, in front, gets a 1 px ink line along the shirt. At the waist that line faces empty space. The arm never follows the waist: there is just a clean gap.
- The hand gets its own outline over the shorts and the thigh. It never runs into the thigh.
- Joined parts get no line between them: upper arm and forearm, forearm and hand, thigh and shin, shin and foot, foot and sole, shirt and shorts, shirt and neck.
- The two legs are level, so both draw a line: a 2 px dark line between the legs.

## How it stays boxy

- Every part is a box. Corners are cut by 2 px (1 art px) at most: outer shoulder, hand bottom, shoe toe.
- Widths change in whole steps: the forearm steps in 1 art px a side, the shin 1 art px on the outside.
- The torso is a chest box, one straight taper and a waist box. No curves.
- Light from the top left, in the same five skin tones as today: a light band and a bright line on the lit side, two shadow tones on the far side. Shirt, shorts and shoes use the same cloth columns as today, with simple pec, breastbone, ab and belly lines.

## The index format

`parts/out/body.png` is 520 x 1280, 5 x 10 cells of 104 x 128, red = group (0 fixed, 1 skin), green = palette column, blue 0. It uses only columns that are already in `assets/body/lifter/palette.png` row 0 (the generator stops if a colour is missing). So the palette, the skin and hair colours and the shader work unchanged. The page draws it with the shipped palette.

## How parts help animation

Each moving part has a pivot: shoulder, elbow, wrist, hip, knee, ankle. A pose is a list of angles, for example `{ upperL: 95, foreL: 85 }` for a flex. Each child's pivot rides on its parent's turn. The generator draws every part straight from its box at any angle, so there is nothing to cut out and no RotSprite step. Light is worked out after the turn, per edge, so a raised arm still has its light side up and left.

The page plays 22 frames made this way: arm raise 0-165 degrees, curl 0-120 degrees, flex, press rack and lockout, also on a female and a heavy body.

What the press rig (`docs/moodboard/lifter-anim/press.mjs`) could drop:
- the flood fills that cut the arm out of the atlas, and their bugs (thigh strips taken with the hand, skin left on the hips, a noodle arm on thin bodies: ADVICE.md P1, P6);
- making a new torso edge where the arm was, and making a new outline round the moved arm;
- guessing the elbow row and the arm length from the mask, and stretching repeated rows (P4);
- the left/right differences from two separate masks (P5);
- the light flip and the relight table (WONKY.md W1), since light is drawn after the turn;
- the invented shoulder cap, replaced by the cap part.

What it keeps: the IK, the bar, the timing, the frames.

## What shipping takes

1. Move the generator into `tools/art/` (for example `tools/art/body_parts.mjs`). It writes the bald index body straight into `assets/body/lifter/body.png`. The head is copied from today's bald body, so it must read the current file first (or the head gets its own small source).
2. Outfits: they are made by rules in `tools/art_hd/characters.mjs` (shirt, shorts and shoe pixels, coloured by shade, with trims by distance from the edges). They are not hand drawn. The old files do not fit PARTS: about 21,000 px are off across the 50 cells (the page marks them pink). `parts.mjs` already runs the same rules on the PARTS shapes and they fit. Shipping means moving the outfit rules out of `characters.mjs` into a shared module and feeding them the PARTS classes.
3. `tools/art_hd/characters.mjs` and `tools/art/palette_index.mjs` then no longer make the body. `tools/art/lifter_looks.mjs` reads `assets/body/index/body.png` to find the visor and mouth and to place hair; that should keep working, since the head is unchanged, but it must be run and its proofs must pass.
4. Check by eye: the four height models (the app cuts or doubles rows 19, 37, 48, 50 of the art, now inside the arm and shirt boxes), all 8 hair styles, and the scrapper and cablemancer outfits.
5. Tests: `test/palette_atlas_test.dart` checks sizes, palette rows and groups. These do not change, so it should pass. Not run here.
6. The press prototype would be rewritten on parts (see above).

## Risks

- The look moves toward a "toy figure": straight arms with a gap at the waist, and ink lines between arm and shirt and between the legs, where today there is soft shadow.
- The shirt has less drawn detail than today's hand-made shading.
- The height models stretch or cut rows. With boxes that is safe in most rows, but the elbow fold and the knuckle line sit on fixed rows and could be doubled or lost.
- The neck is today's, cut at row 33. On the widest bodies a few shirt pixels sit beside the neck on row 32 (a small step).
- On `4,4` (fat 100, muscle 100) the arms reach the cell's edge (x 0 and 103). Any wider and they clip. Today's widest body is 98 px; PARTS is 104.
- Raised arms show a square shoulder; the cap part helps but is plain.
- A body with hips much wider than the chest (heavy female) has the hands over the shorts. It reads as "arms in front", but it is a change.

## Open questions for the owner

1. Ink line between arm and shirt, and between the legs: keep it (cleaner, better for animation) or use a dark skin shadow like today?
2. Straight arms with a gap at the waist: good, or should the arms angle out a little on wide hips?
3. Is the simpler shirt shading OK, or should the muscle lines be richer?
4. The forearm is 1 art px a side narrower than the upper arm on strong bodies, and the hand 1 px a side wider than the forearm. Keep this step, or one width for the whole arm?
5. Should the head also become a part (so it can nod or turn), or stay as today's drawing?
6. Female hips: the shorts flare out to the thighs. Is the pear shape right, or too wide?
