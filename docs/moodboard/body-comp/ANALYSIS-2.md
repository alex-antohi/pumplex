# Body composition, analysis 2: the bodies made from parts

Page: `docs/moodboard/body-comp/before-after.html` (serve the repo, open `http://localhost:8139/docs/moodboard/body-comp/before-after.html`).
Numbers: `node docs/moodboard/body-comp/drawn/analyze_parts.mjs` (the parts' own shapes), `node docs/moodboard/body-comp/drawn/analyze.mjs` (the finished picture), `node docs/moodboard/body-comp/drawn/head_layers.mjs` (heads, hair, beards).
The numbers before the change are kept in `drawn/before/` (`analyze.txt`, `analyze_parts.txt`, `body.png`, `sprites.before.mjs`).

All numbers are atlas px. 2 px = 1 art px. Bodies are named sex, fat, muscle: `M04` = male, fat 0, muscle 4.

## What exists (read this first)

- The part-made set is **8 bodies, not 50**: the 4 corners per sex (`M00 M04 M40 M44 F00 F04 F40 F44`). The 42 in-between bodies were planned in `DRAWN.md` and never built. There is no 5 x 5 grid to measure yet.
- **Nothing ships.** The set is a mockup in `docs/moodboard/body-comp/drawn/`. No tool writes it into `assets/`. The app still shows the old atlas. So this pass changed no app file, and none could be updated.
- `drawn/sprites.mjs` had no hand edits before this pass: it was byte for byte what `draft.mjs` writes (checked on a scratch copy; `draft.mjs` was not run in place).
- The work sat on branch `colour-shader` (commit 72d8f5c), not on `main`. The worktree was pointed at that commit.

## The 10 earlier problems, on the part-made bodies

| # | Earlier problem | Part-made bodies, before this pass | Now |
|---|---|---|---|
| 1 | Arm follows the waist | Fixed. Worst dip 1.9 px (limit 2). | Same. |
| 2 | Hand steps toward the hip | Fixed. Step 0 or -1 px on all 8. | F00 +1 px (the hand is 1 px wider than the wrist; no lump). |
| 3 | Hand merges into the thigh | Almost. No shared edge, but on `F00 F40 F44` one hand pixel sits on thigh skin with no ink between (row 83 / 84). | **Open**, same 3 bodies, 1 px each side. |
| 4 | Hand wider than the upper arm | Fixed. Thin arm: upper 9, hand 9. | Same. |
| 5 | Left and right arm differ | Fixed. 0 px on all 8. | Same. |
| 6 | Shorts off centre | Fixed. Body rows mirror exactly on all 8. | Same. |
| 7 | One-row nicks | Fixed. 0. | 0. |
| 8 | Hip shelf (thigh wider than the hem) | Fixed. The hem is 1 px a side wider than the thighs (4 px on `F04`). | `F00` now 2 px a side. |
| 9 | Steps go the wrong way | Between the corners every width grows with fat and with muscle. Not even: see N1. | Same. |
| 10 | The head never grows | **Open.** The head was copied from the old atlas: 24 px male, 21 px female. Head : shoulders 0.50 (`M00`) down to 0.25 (`F44`). | **Left as it is, by the owner's choice.** A head 4 px wider at muscle 4 was tried and was too big on `M04`. No head grows now: male 24 px, female 20 px. Head : shoulders 0.50 down to 0.24. |

## New problems found

| # | Problem | Numbers | Now |
|---|---|---|---|
| N1 | Male arms do not add up. `M04` and `M44` share the XL arm (20 px). | Shoulders grow with fat by 30 px at muscle 0 and by only 10 px at muscle 4. With muscle: 42 px at fat 0, 22 px at fat 4. The cell is full: `M44` reaches x 2. | **Open.** Question 2. |
| N2 | Thin and heavy females read as males. | `F00` against `M00`: shoulders 46 / 48, hip 34 / 34, same arms, same legs. Only the head (21 / 24) and a bust line differed. On `F44` the arms were the male's. | Changed, see below. |
| N3 | The female hip flare is under the hands. | The arm lies over the shorts by 3 to 7 px on `F00 F40 F44`. At rest the outline at hip height is the arm, on every body. | **Open.** Question 3. |
| N4 | The female head was the male head with 3 columns cut off the right. | 21 px wide at x 40-60: 1.5 px left of the body's middle, 76 to 117 px not mirrored, no ink on the right of the neck, one loose ink pixel on top. | **Fixed**: 0 px not mirrored on all 8. |
| N5 | Pencil neck on the heavy bodies. | `M40`: neck 16 px under a 28 px head and 78 px shoulders. | `M40` 20 px, `F40` 16 px. |
| N6 | Edges step by 1 px and 3 px (half art px). | `M04` torso: 3, 1, 1, 1, 1 px. `F04`: 3, 1, 1. Row 34 steps 1 px on all 8. | **Open** (style choice). New edges use 2 px steps only. Question 4. |
| N7 | Legs are the same for both sexes. | Thighs 32, 44, 56, 68 px on M and F. Fat adds 24 px, muscle 12 px, at both ends: these add up. | Left as is. |
| N8 | Lips in skin tones did not read (first try). | The two darkest skin tones are close on ebony, and weak on light skin too. | **Fixed**: a fixed berry colour, #A83C66. Its smallest distance to a skin tone is 29.8 (delta E, tan, tone 1). |
| N9 | Doubled specks in hair on the wider heads. | New. `M04 M44`: bun and crop show a highlight twice where columns were repeated. | **Open**, small. A hand pass or a rerun of the hair rules fixes it. |

## What tells male from female

Measured before this pass, parts' own widths:

| Cue | Male | Female | Read at phone size? |
|---|---|---|---|
| Shoulders : hip | 1.41, 1.96, 1.34, 1.43 | 1.35, 1.38, 1.17, 1.31 | Only on the strong body. The hip is hidden by the arms (N3). |
| Waist : hip | 0.88, 0.83, 0.97, 0.89 | 0.82, 0.62, 0.86, 0.77 | Only on `F04` (a gap beside the waist). |
| Chest | pec line | bust line | Weak: `DRAWN.md` already says the two look alike. |
| Arm width | 9, 20, 13, 20 | 9, 16, 13, 20 | Only on the strong body. |
| Neck | 16 | 15 | No. |
| Legs | same | same | No. |
| Head | 24 | 21, cut on one side | Reads as a fault, not as female. |

So `F04` was the only body that read as female. The smallest set of changes that covers all four:

1. **Head, all 4 female bodies**: see "The female head" below.
2. **`F00`**: chest 30 -> 28, a waist of 24 px in rows 48-63 (a 2 px slit beside each arm), hips 34 -> 36. Shoulders : hip 1.35 -> 1.28, waist : hip 0.82 -> 0.67.
3. **`F44`**: arm set XL -> L (20 -> 16 px). Shoulders 92 -> 84 against the male's 100. Shoulders : hip 1.31 -> 1.20.
4. `F04` and `F40` keep their bodies: `F04` already reads, and on `F40` every hip change is under the arms.

All steps are 2 px. No curves, no in-between tones.

## What was changed

Source data only. Nothing in `assets/`, `lib/`, `test/` or `tools/`.

| File | Change |
|---|---|
| `drawn/sprites.mjs` | `F00` torso and shorts grids (made with `draft.mjs`'s own band rules on a scratch copy). `F44`: `arm: 'L', armX: 10`. The other 6 bodies and all arm and leg sets: not touched. |
| `drawn/heads.mjs` (new) | The head rules as a table (`HEADS`, `JAW`, `LIPS`). The head always comes from the male cell of the same fat and muscle. Narrow = delete columns 46, 47, 56, 57. Wide = repeat them. Female: narrow, and 2 px shorter (rows 10 and 11 go). No body uses wide. Fat 4 with muscle 0: the neck rows 30-33 get 4 px. Also the female face (jaw, nose, blush, lips) and the two new colours (`LIP_COL` 28, `BLUSH_COL` 29). |
| `drawn/drawn.mjs` | Only `headPixels`: it now asks `heads.mjs`. |
| `drawn/head_layers.mjs` (new) | Repairs the 14 head layers (9 hair files, 5 beards) for the 8 bodies into `drawn/out/`, with the same column and row changes, from the male layers. Female beards are cut to the new jaw. Also writes `drawn/out/palette.png`: the app's palette plus 2 columns (lips, blush). The app's `palette.png` is not touched. |
| `drawn/analyze.mjs`, `drawn/analyze_parts.mjs` (new) | The measuring tools. |
| `drawn/before/` (new) | The atlas, the source and the numbers before the change. |
| `before-after.html` (new) | The page. |

Results:

| Body | Head | Neck | Shoulders | Chest | Waist | Hip | Head : shoulders | Shoulders : hip |
|---|---|---|---|---|---|---|---|---|
| M00 | 24 | 16 | 48 | 32 | 30 | 34 | 0.50 | 1.41 |
| M04 | 24 | traps | 90 | 52 | 38 | 46 | 0.27 | 1.96 |
| M40 | 24 (jowls 28) | 16 -> 20 | 78 | 60 | 56 | 58 | 0.36 | 1.34 |
| M44 | 24 (jowls 28) | traps | 100 | 62 | 62 | 70 | 0.28 | 1.43 |
| F00 | 21 -> 20 | 15 -> 12 | 46 | 30 -> 28 | 28 -> 24 | 34 -> 36 | 0.46 -> 0.43 | 1.35 -> 1.28 |
| F04 | 21 -> 20 | traps | 72 | 42 | 32 | 52 | 0.29 -> 0.28 | 1.38 |

(`F44` head : shoulders: 20 px against 84 px is 0.24; with the jowls, 24 px, 0.29.)
| F40 | 21 (jowls 23) -> 20 (jowls 24) | 15 -> 16 | 68 | 52 | 50 | 58 | 0.34 -> 0.35 | 1.17 |
| F44 | 21 (jowls 23) -> 20 (jowls 24) | traps | 92 -> 84 | 54 | 54 | 70 | 0.25 -> 0.29 | 1.31 -> 1.20 |

Checks, all 8 bodies:
- `drawn.mjs`: 0 one-px slits, mirror true, no pixel on the cell edge without ink, 0 nicks.
- Heads: 0 px not mirrored, 0 skin px open to empty space.
- Hair and beards: 0 px differ from "the male picture with the same columns changed" above row 25, for all 14 layers. 0 beard px past the female jaw. Bald spots change only by the changed columns.
- By eye (3x to 8x, light skin; long hair on 6 bodies): heads sit in the middle, hair sits on the head, the female jaw and lips read, the `F00` waist slits read.
- Not checked by eye: the pose frames and the exploded view with the new heads. Dark skin was seen only by the agent that drew the lips.

## The female head (second round, after the owner's feedback)

Feedback: the female head on the strong body looked bigger than the male's; the lips did not read; the head should look more feminine.

Why it looked bigger: in the first round the head grew with muscle on both sexes. `F04` had a 24 px head on 72 px shoulders (0.33), `M04` a 28 px head on 90 px shoulders (0.31). The female head was 4 px narrower, but larger against its own body, and as tall as the male's.

The rule now: no head grows with muscle. The female head is the male head of the same fat and muscle, 4 px narrower and 2 px shorter.

Third round (owner): the 28 px head on `M04` was too big. `M04` is back to the 24 px head of `M00`. `M44` follows: a head that grows only on the heavy strong male would be a second rule for one body, and fat already gives it jowls (28 px). So no body widens the head. The widen rule stays in `heads.mjs`, unused.

| Corner | Male head (jowls) | Female head (jowls) | Smallest gap in any row |
|---|---|---|---|
| thin | 24 | 20 | 4 px |
| strong | 24 | 20 | 4 px |
| heavy | 24 (28) | 20 (24) | 4 px |
| heavy + strong | 24 (28) | 20 (24) | 4 px |

Head height: male 26 rows, female 24 rows. Neck: male 16 (20 heavy), female 12 (16 heavy). All centred: 0 px not mirrored.

Which cues read as female at 2x, in boxy art:

| Cue | Reads at 2x? | Used |
|---|---|---|
| A smaller head | Yes, the strongest. | All variants. |
| Lips in their own colour | Yes: 4 x 2 px, the only warm block on the face. | All variants. |
| A smaller chin, cut corners | Yes: the head ends narrow, the male's in a box. | A, B, C. |
| A thinner neck | Yes, with the chin. | All variants. |
| No nose line | A little: the face is calmer and the lips stand out. | B, C. |
| A blush block on each cheek | A little on light skin. On brown and ebony it shows as two light dots. | B, C. |
| A lash tick at the visor's corners | No. It reads as a hat brim or the arms of glasses. | C only. |
| Brows, lashes | Cannot be drawn: the visor covers the eyes. | - |

Three variants were shown. **The owner chose B.** A and C are not chosen and are out of the build ("the lashes are not visible so not necessary"). `heads.mjs` holds only B's rules now; the page shows male next to female B.
- A: soft jaw (2 px a side less in the two rows under the mouth, 4 px a side at the chin).
- B: A + no nose line (one nose tip stays) + a blush block on each cheek (#D98A8A).
- C: B + a lash tick at each top corner of the visor.

Hair and beards: rebuilt again with the female row change. 0 px differ from the male picture with the same changes above row 20, for all 14 layers. 0 beard px past the jaw. The full beard, goatee, long beard and stubble cover half of the lips; the moustache covers none.

Seen and not fixed:
- The lips are a 4 x 2 block and can read as an open mouth.
- `F04` with a full beard: a flat beard strip lies across the trapezius at row 30, wider than the chin.
- The chin and the neck are the same width on the thin female, so the head reads a little like a bulb.

## Steps over fat and muscle

With 4 corners per sex there are no single steps to check. What can be said:
- Every width grows from corner to corner along both axes, on both sexes. Nothing goes backwards.
- Even steps come for free only if the 42 in-between bodies are made by a straight blend of the corners (`DRAWN.md`, "The other 42 bodies"), and only for the torso and shorts. Arms and legs come from sets: 4 arm sets and 4 leg sets cannot give 5 even steps. The plan's 3 extra sets of each are needed.
- The head has 1 width per sex (plus jowls from fat 3 up, as in the old atlas). For the grid: +2 px at muscle 2 and +4 px at muscle 4 would be the even version, but +2 px is half an art px a side.

## To ship this, later

1. Build the 42 in-between bodies and the extra limb sets, then write `assets/body/lifter/body.png` and the index body (`DRAWN.md`, "What shipping would take").
2. Head layers: move the rules of `heads.mjs` into `tools/art/lifter_looks_draw.mjs` or rerun the hair rules on the new heads (that also removes N9).
3. **Outfits**: the class outfits are now index layers made by `tools/art/lifter_outfits.mjs`, which `tools/art/lifter_looks.mjs` runs as its last step. It reads `assets/body/index/` and fails unless the body's shirt, shorts and shoe pixels keep their fixed colours. This pass kept those colours: only the letters of `sprites.mjs` are used. `body-comp/build.mjs` copies `lifter_looks.mjs` and skips that step, so a reworked body needs `ART_OUT=<out> node tools/art/lifter_outfits.mjs` in the chain. The body and the outfit layers must be rebuilt together.
4. The head editor in `lib/` uses fixed art columns for the head (D196, D199). A head of another width needs those checked. Not touched here.

## Tests

- `flutter analyze lib test`: no issues.
- `flutter test test/palette_atlas_test.dart`: all 6 passed. (No app file changed, so this only shows nothing else broke.)

## Open questions for the owner

1. Answered by the owner: no head growth (the 28 px head was too big on the strong male). `M44` was set back too, to keep one rule. Say if the heavy strong male should keep a bigger head.
2. Male arms (N1): `M04` and `M44` share the widest arm because the cell is full. Give `M04` the 16 px arm (shoulders 90 -> 82), so fat still adds 18 px at muscle 4? It makes the strong thin male less extreme.
3. The female hips are under the hands (N3). Leave it, or turn the female arms out a little at rest (a turned arm at rest, as question 6 of `DRAWN.md`)?
4. Edges step by 1 px (half an art px) and 3 px in places (N6). Redraw all torso and shorts edges in 2 px steps? It is blockier and changes all 8 bodies.
5. Female face: answered, the owner chose B. Still open: is the blush wanted on dark skins, where it shows as two light dots? Should the lips be 1 row high (2 px) instead of 2? The two new colours add 2 columns to the palette when this ships (the shader and `test/palette_atlas_test.dart` need a check for the palette width).
6. `F40` (heavy female) kept her body. Should she get wider hips too, though the arms cover them?
7. The 42 in-between bodies and the app's files: is the next step to build the full grid from these corners and ship it, with the outfits and head layers rebuilt together?
8. The one hand pixel on thigh skin (`F00 F40 F44`, problem 3): the hands are shared sets, so the fix is either a rule in `drawn.mjs` (ink where a hand ends on skin) or a female hand set. Which?
