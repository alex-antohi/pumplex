# Lifter bodies: the parts, drawn (mockup)

Page: `docs/moodboard/body-comp/drawn.html` (linked from `index.html`), served at `http://localhost:8139/docs/moodboard/body-comp/drawn.html`.
Data: `drawn/sprites.mjs`, the pixel grids. This is the source: edit it by hand.
Build: `node docs/moodboard/body-comp/drawn/drawn.mjs` writes `drawn/out/` (atlas, exploded parts, pose frames, `drawn.json`).
`drawn/draft.mjs` is the one-time drafting step that wrote `sprites.mjs`. Do not run it again after hand edits.

Nothing in `assets/`, `lib/`, `test/` or `tools/` was changed.

## The body set: 4 corners per sex, 8 bodies

| Body | Cell | Arm set | Leg set |
|---|---|---|---|
| M thin (fat 0, muscle 0) | 0,0 | S | L16 |
| M strong (0, 4) | 0,4 | XL | L22 |
| M heavy (4, 0) | 4,0 | SOFT | L28 |
| M heavy + strong (4, 4) | 4,4 | XL | L34 |
| F thin | 0,5 | S | L16 |
| F strong | 0,9 | L | L22 |
| F heavy | 4,5 | SOFT | L28 |
| F heavy + strong | 4,9 | XL | L34 |

Why the corners: fat and muscle are two separate axes. The corners are their four extremes, so every other body lies between them. Each corner shows one look that no in-between body adds: thin arms and legs, a V-taper with defined arms, a soft belly with soft arms, and the widest body (the arms reach the cell edge). The middle body (2,2) was drafted at first and then dropped on the owner's request. It can be made from the corners (see below).

## Parts

Per body: torso (shirt) and shorts. Per side: upper arm, shoulder cap, forearm, hand, thigh, shin, shoe (with the sole).
The arms and legs are shared sets. 4 arm sets and 4 leg sets cover the 8 bodies:

| Part | Pivot | What is drawn |
|---|---|---|
| torso | - | One grid per body. The shirt's three light bands as today (light 20 %, mid, shadow 28 %). Hand-placed lines: pecs (with a light row above), breastbone, abs and their outer edge (strong), belly fold and navel (heavy), under-bust line and a short cleavage line (female). |
| shorts | - | One grid per body. Light waistband, seam, a dark split between the legs, dark hem. Flares from the waist to the hips. |
| upper arm | shoulder (middle, row 39) | Rounded top, deltoid wider by 1 px with a groove under it, lit bicep, shadow under it, elbow crease. |
| shoulder cap | fixed | The upper arm rows 33-45, behind the arm. Hidden at rest. When the arm turns, it keeps the shoulder round. |
| forearm | elbow (row 59) | Bulge under the elbow on the outside, taper to the wrist. |
| hand | wrist (row 76) | Fist: lit back of the hand, thumb on the inside, a knuckle line, rounded bottom. |
| thigh | hip (row 85) | Light band, a darker knee row with a lit kneecap. |
| shin | knee (row 95) | Calf on the outside, ankle shadow. |
| shoe | ankle (row 107) | Today's shoe: laces, toe flare, white sole stripe, dark sole, feet line on row 124. |

Arm sets (upper arm width): S 9, SOFT 13, L 16, XL 20 px. Leg sets (one thigh): L16, L22, L28, L34.

The drawing rules: light from the top left, today's five skin tones and the cloth columns, 1 px ink only on the silhouette (filled in after the parts are put together), dark tones where parts overlap (no ink between arm and shirt). Skin pixels written as `5`-`9` are drawn details, for example the deltoid groove, the elbow crease, the thumb and the knuckles. They mirror with the shape. The right side uses the left grids, mirrored in shape, with each row's tones kept in the same order, so the light stays on the left (today's atlas does the same).

The head and neck are copied pixel for pixel from today's atlas, so hair and beards fit. The cell size, the shirt, shorts and shoe rows and the feet line are today's.

## Poses

Turned by nearest-neighbour sampling about the pivots. No part is drawn a second time. After the turn there is a clean-up:
1. Relight: if the grid's lit side faces away from the light, the tones of each row are reversed.
2. Holes: an empty pixel with 3 or 4 neighbours from the same turned part is filled.
3. Strays: a turned pixel with at most 1 neighbour from its own part, on the edge, is removed.
4. Outline: every body pixel that touches empty space becomes ink.
5. A 1 px slit between two parts is closed with ink. At rest this happens only where a hand's bottom corner sits next to a thigh.

The frames on the page:
- arm raise 0-165 degrees (M strong);
- curl 0-120 degrees (M strong);
- flex (M and F heavy + strong);
- raise and curl on F strong;
- curl on F thin;
- raise on M thin and F heavy;
- press lockout on M heavy + strong.

## Checked by eye and by script

- By script (`drawn.json`, `checks`), all 8 bodies: the outline mirrors left to right, no body pixel sits on the cell edge without ink, there are no 1 px slits, and there are no one-row nicks on the left outline.
- By eye (renders at 3x and 5x, light and dark skin, all 21 pose frames):
  - no lumps where the arm meets the waist;
  - the arms are straight;
  - the hands sit beside or over the shorts, never melting into the thigh;
  - M and F heavy + strong fit inside the cell (the arms reach x 2 and x 101);
  - the hair lines up on the head;
  - the relit raised arms stay lit from the top left.
- Seen and not fixed:
  - at some raise angles (30, 60, 120) the arm's top ink line shows as a dark notch at the shoulder;
  - turned edges are slightly jagged;
  - the female under-bust line reads close to a male pec line;
  - the V-taper of M strong steps 1 px every 2-3 rows, so the side looks staircased.

## The other 42 bodies

The 8 corners are drawn. The rest are made from them:

1. Shapes by interpolation. Fat f and muscle m (0-4) give weights for the four corners of the same sex. The torso and shorts silhouette (left edge per row), the arm and leg widths, and the line positions (pec row, belly arc points, under-bust arc) are blended and rounded to whole px. The shapes are data (edges per row and polyline points in `draft.mjs`), so this blend is cheap and stays symmetric.
2. Arms and legs come from a library, not a blend: pick the nearest set by width and softness. Today 4 arm sets and 4 leg sets exist. About 3 more of each make every step look different: arms 11 and 13 defined, 18 soft; legs 19, 25, 31. Each is about 30 rows of drawing. Sharing a set between neighbours is fine: the torso still changes.
3. Shading is not blended: tone bands are worked out again on the blended silhouette with the same split (the draft step does this), and the lines are redrawn at the blended points. After that, someone checks each new body by eye and fixes pixels by hand in `sprites.mjs`. Expect a few minutes per body.

So: more drawing for the limb library (about 6 sets), interpolation for the torsos and shorts, and a hand pass over each result.

## What shipping would take

1. Move `drawn.mjs` and the grids into `tools/art/`. Fill all 50 cells (above) and write `assets/body/lifter/body.png` and the index body. The format is the same, so the palette, shader and skin and hair rows keep working.
2. Outfits: rebuild the four class outfits with the shipped rules (`tools/art_hd/characters.mjs`) on the new shirt, shorts and shoe shapes, as `parts.mjs` already does for the boxes. The old outfit files will not fit.
3. Run `tools/art/lifter_looks.mjs` and check its proofs (the head is unchanged, so hair placement should hold).
4. Check the four height models: the app doubles or cuts art rows 19, 37, 48 and 50. These rows go through the deltoid groove, the elbow crease and the knuckle line, so a detail can be doubled or lost. The drawn details may need to move off those rows.
5. Animation: the press prototype can use the parts and pivots directly. For smooth raises, draw a second angle for the upper arm (at 90 degrees) and the cap. That would remove the shoulder notch and the jagged edges.
6. Tests: `test/palette_atlas_test.dart` checks sizes, rows and groups. These do not change. Not run here.

## Open questions for the owner

1. Are the muscle lines on the shirt (pecs, abs, belly) at the right strength, or too busy for the small size on the phone?
2. Female bodies: the under-bust line is close to the male pec line. Should the female torso get a clearly different shape (narrower shoulders, curved sides), or stay boxy like today?
3. M strong: is the V-taper (wide chest, narrow waist, shorts flaring out) right, or too much like an hourglass?
4. Poses: is the rotate-and-clean-up look good enough, or should the arm parts get a second drawn angle (90 degrees)?
5. Is a library of shared arm and leg sets OK (neighbours share a limb, only the torso changes), or should every body step get its own limbs?
6. Heavy bodies: the arms hang in front of the belly. Keep that, or angle the arms out a little in the rest pose (parts allow it, at the cost of a turned arm at rest)?
