# Body composition: what is wrong with the arms, and the fix

Page: `docs/moodboard/body-comp/index.html` (serve the repo, open `http://localhost:8139/docs/moodboard/body-comp/index.html`).
Numbers: `node docs/moodboard/body-comp/check.mjs` (add `cells` for one line per body).

All numbers are atlas px. The atlas is drawn at 2x, so 2 px = 1 art px.
Cells are named `fat,row`. Fat 0-4. Rows 0-4 male, 5-9 female, muscle 0-4 in each.
Measured on the shipped `assets/body/lifter/body.png` with `measure.mjs`.

## The owner's report, checked

- "The hand gets a lump when the waist is cinched in": **true.** Worst on the slim, muscular males `0,2 0,3 0,4`.
  In `0,4` the left arm is 18 px at the chest, 16 px beside the waist, 18 px at the shorts. The inner edge steps 2 px toward the hip where the shorts start.
- "Forearms and hands wider than the upper arms": **true on 15 bodies**, mostly thin ones. Worst `0,0`: upper arm 4 px, hand 10 px.
  On the muscular bodies it is the other way round (the upper arm is wider), but the hand still steps in.
- "The arm's inner edge follows the waist curve": **true on 40 of 50 bodies** (2 px or more), 19 bodies by 4 px or more, worst 6.3 px.
- One correction: the lump is **not the same on both sides.** On `0,2 0,3 0,4` the left hand is 2 px wider than the right. On the right side it is the shorts that grow toward the hand.

## Problems, ranked

| # | Problem | Today | Cells |
|---|---|---|---|
| 1 | The arm has no shape of its own. Its inner edge is the torso's edge, so it fills the waist and steps in at the hip. | 40 bodies >= 2 px, 19 bodies >= 4 px, worst 6.3 px | all but `1,0 2,0 2,1 2,6 3,6 2,7 3,7 3,8 4,8 4,9` |
| 2 | The hand steps toward the hip (the lump). | 23 bodies >= 2 px | `0,0 1,0 2,0 3,0 4,0 0,1 4,1 0,2 4,2 0,3 0,4 1,5 2,5 3,5 4,5 1,6 2,6 3,6 4,6 2,7 3,7 4,7 3,8` |
| 3 | The hand runs into the thigh. No outline under the hand: one skin blob. | 49 of 50 bodies | all but `4,0` |
| 4 | Hand wider than the upper arm (thin bodies). | 15 bodies | `0,0 1,0 2,0 3,0 0,1 4,1 0,2 0,5 1,5 3,5 4,5 0,6 1,6 3,6 3,7` |
| 5 | Left and right arm differ in width. | 9 bodies | `0,1 4,1 0,2 0,3 1,3 0,4 2,4 0,8 0,9` |
| 6 | Shorts sit off the middle of the chest. | 11 bodies, up to 1.5 px | `0,2 0,3 0,4` (1.5 px right), `2,0 4,0 4,3 2,4 4,5 3,8 4,8 1,9` (1 px) |
| 7 | One-row nicks in the arms' outline. | 50 nicks, 14 bodies with 2 or more | worst `0,9` (7), `0,4 1,4 3,4 4,3 2,9` (4) |
| 8 | Hip shelf: the thighs are wider than the shorts right above them. The hand hides it today. | 25 bodies >= 2 px a side, worst 8 px | 24 of 25 female bodies (not `0,9`), and `4,4` |
| 9 | Steps that go the wrong way or do not move (source art). | see below | see below |
| 10 | The head never grows. | 24 px male, 21 px female (28 / 23 at fat 75-100) | head : shoulders goes from 0.57 (`0,0`) to 0.27 (`2,4`) |

Problem 9 in numbers (widths per fat column 0..4):

- Male waist at fat 0 goes 28, **24**, 30, 30, 30 over the muscle steps: it shrinks 4 px at muscle 25, then stops.
- Male hip at muscle 100: 45, 51, 55, **63, 62**. Chest at muscle 75: 46, 50, 52, **56, 56**.
- Female hip does not move from fat 0 to fat 25 at muscle 25, 50, 75 (34/34, 38/38, 42/42). At fat 100 it goes 54, 54, 54, **50**, 58 over the muscle steps.
- Upper arm, male muscle 0: **4**, 8, 8, 10, 11. The first step doubles the arm, the second does nothing.
- Shoulder : waist is 2.7 on `0,4` and 1.35 on `4,0`. That is the style, not a bug. Listed so the range is known.

Not problems: every body has the same row layout (shirt from row 33, shorts 68-83, shoes from 107), so layers and height rows line up. The outfits cannot sit wrong: they are the shirt, shorts and shoe pixels in other colours.

Already covered by `docs/moodboard/body-art/index.html` and not repeated here: skin ramps, the female head cut on the right, loose ink, scalp strands, the boot slab, height rows, weak muscle steps.

## Causes in the code

The chain is: `docs/moodboard/creator/body_atlas.png` (1x, 52x64 cells, **a drawn file, no generator**) -> `tools/art_hd/characters.mjs` (2x, detail) -> `tools/art/palette_index.mjs` -> `tools/art/lifter_looks.mjs` -> `assets/body/lifter/`.

1. **The 1x source draws the arm as "what is left over".** The arm sits flush against the torso outline in every cell. There is no arm width, no wrist, no hand shape. On thin bodies the hand is a block 1-2 px (1x) wider than the arm (`0,0`: arm 1 px, hand 4 px). This gives problems 1, 4 and part of 2.
2. **The inner-ink step in `characters.mjs`** (the block that starts `/* outline: keep the outer 1 px; inner ink rows become the deepest tone ...`, about line 226). Ink that does not touch empty space takes the colour of a neighbour. The neighbours are tried in a fixed order (below, right, left, ...) and the pixels are done left to right, each one seeing the ones before it.
   Between hand and shorts the source has two ink lines (the arm's and the shorts'), 4 px at 2x.
   - Left arm: 3 of the 4 px become skin, 1 becomes shorts. The hand grows 3 px toward the hip.
   - Right arm: 3 become shorts, 1 becomes skin. The shorts grow 3 px toward the hand.
   Beside the waist the arm has only its own ink, so it gains 1 px. That difference (1 px at the waist, 3 px at the hip) is the lump on the slim muscular bodies. It also gives problems 5 and 6.
3. **The same step eats the outline under the hand.** The ink row under the hand does not touch empty space on its upper half, so it becomes skin and joins the thigh (problem 3).
4. **The bulge loop** (`/* biceps and forearm bulge ... */`, about line 324) rounds the bulge per row on top of an outline that already has steps. That makes the one-row nicks (problem 7).
5. Problems 8, 9, 10 are in the 1x source drawing.

Checked: an unpatched copy of the chain (`ARM_FIX=0 node build.mjs`) writes files that are byte for byte the shipped `assets/body/lifter/body.png`, `palette.png`, hair layers and outfits. So the tools and the shipped art are in step.

## The fixes

Fixes 1-3 are one change, built and shown on the page (`body_fix.mjs`, called from a patched copy of `characters.mjs`, see `build.mjs` patches A, B, C). They run for all 50 bodies.

**Fix 1. Rebuild the arm as its own shape** (`rebuildArms`, after the 2x scale, before the inner-ink step).
- Take the old arm off. Give the torso a plain 2 px outline in those rows.
- Inner edge = a taut string from the armpit to the fingertips, around the torso. In maths: the largest convex line that stays outside `min(armpit x, torso outline x)` per row. A belly or wide hips push it out. A narrow waist cannot pull it in.
- Width from the arm only. `W0` = the upper arm as drawn in the source (middle value of rows 10-42 %) + 2, at least `MIN_W = 6`.
  `wrist = max(4, round(0.62 * W0))`, `hand = min(W0, wrist + 2)`.
  Shoulder to elbow (t <= 0.50): `W0`. Elbow to wrist (0.50-0.72): straight taper. Wrist: 0.72-0.83. Hand: from 0.83.
  Muscle bulge as today, `2 * m` px at the biceps and `1.5 * m` px at the forearm, but added before rounding.
  All of the taper is on the outer edge. Single-row steps are taken out.
- Both arms get the same rows, the same widths and the same inner line, mirrored on the middle of the chest.

**Fix 2. Same ink rule on both sides.** Where the arm touches the cloth, the torso's inner ink pixel becomes the cloth's deepest tone on both sides. Where 1 px is free, one ink line. The skin never takes the torso's ink.

**Fix 3. The arm keeps its own outline.** The arm's 1 px outline (also under the hand and beside the thigh) is protected from the inner-ink step.

Result (today -> after): inner edge follows the torso 40 -> 0 bodies (worst 6.3 -> 1 px). Hand lump 23 -> 3 (`3,0 4,0 4,1`: the arm coming back in under a big belly, a straight line). Hand wider than upper arm 15 -> 0. Left != right 9 -> 0. Hand into thigh 49 -> 0. Nicks 50 -> 0. Shorts off centre 11 -> 0. The thinnest arm goes from 4 to 6 px. Hands get smaller: `0,4` 18/16 -> 11/11.

**Fix 4 (optional, own switch `HIP_FIX=1`). Close the hip shelf.** Where the thigh is 2 px or more wider than the hem, the side of the shorts becomes a round hip: `x = top + (thigh - top) * sin(90 deg * min(1, t / 0.6))`, t = 0 at the waistband, 1 at the hem. Never narrower than today. Shelf 25 -> 0 bodies. It makes the wide female bodies look more pear shaped and pushes their arms out a little. This is a look decision for the owner. Shown in section 5 of the page.

**Not built, proposed** (they need the 1x source redrawn or generated):
- Fix 5. Monotone steps. Per sex, set chest, waist, hip from a table that never goes down along fat or muscle. Smallest change: waist `0,1` 24 -> 28; hip `4,4` 62 -> 64; female hip fat 25 = fat 0 + 2 at muscle 25-75; female hip `4,8` 50 -> 56.
- Fix 6. Upper arm from a formula in place of the drawn width: male `W0 = 8 + 2.5 * muscle + 0.6 * fat`, female `W0 = 6 + 2.2 * muscle + 0.6 * fat` (muscle and fat 0..4). It matches today within 2 px except `0,0` (4 -> 8) and makes every step visible.
- Fix 7. Head. Either leave it (chibi style) or grow it 2 px per two muscle steps. Hair layers would need a rerun and a look check. Low priority.

## What shipping takes

1. Move `rebuildArms` (and `armWidth`, `armWidths`, `tautString`) from `body_fix.mjs` into `tools/art_hd/characters.mjs`, and apply the three patches from `build.mjs`:
   A. call it before the inner-ink step, B. skip protected ink in that step, C. switch the old bulge loop off.
2. Run the chain: `node tools/art_hd/characters.mjs`, `node tools/art/palette_index.mjs`, `node tools/art/lifter_looks.mjs`. Both index tools keep their proofs (they passed on the patched copy: 6 sheets and 2496 looks rebuild).
3. Files that change: `assets/body/body_atlas.png`, `assets/body/looks/*`, `assets/body/index/*`, `assets/body/lifter/*` (16 files), `assets/outfits/*` (4 files). Same file names, same sizes (520x1280, hair and face 520x1440), same palette (`palette.png` is byte for byte the same).
4. Outfits: no hand redraw. They are rebuilt from the same shapes. About 4-6 % of outfit pixels change (edges where an arm touched; up to 9 % with the hip fix).
5. Tests: `test/palette_atlas_test.dart` checks sizes, palette rows, groups and the bald body. None of that changes, so it should pass. **Not run here.** No golden images were found in `test/`.
6. Check by eye after shipping: the four height models (rows 19, 37, 48, 50 of the art are cut or doubled; row 37 is now a plain wrist row on purpose), the cablemancer and scrapper outfits (not shown on the page), and the lifter-anim prototype, which cuts the arms out of this atlas and will see new arm shapes.
7. `docs/moodboard/creator/body_atlas.png` is still a drawn file. Fixes 5-7 need it redrawn or a generator written for it.
