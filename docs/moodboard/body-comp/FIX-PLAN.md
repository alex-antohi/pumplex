# Fix plan: today's 50 bodies, in steps

Plan only. Nothing here is built yet. One step at a time: each step ends at a stop, the owner looks and says go.
**Step 1 and Step 1b are planned.** The later steps are one line each and get their plan when the owner says go.

Work only in this worktree. Commit only when the owner asks.

All numbers are atlas px (2 px = 1 art px). A cell is 104 x 128. Bodies are named sex, fat, muscle: `M04` = male, fat 0, muscle 4.
Cell of a body in every atlas: column = fat, row = muscle (male) or 5 + muscle (female).
"Left" = the left side of the picture (x 0-51). Mirror of x is 103 - x.

## The steps

| Step | What | State |
|---|---|---|
| **1** | **The tooling, and today's 50 bodies split into parts that rebuild today's pictures exactly.** | **Batch 1.1 done (tooling, 5 bodies written, the split check passes for all 50). Batches 1.2-1.10 are done inside Step 1b.** |
| **1b** | **The clean-arm rules on all 50 bodies (six rules from the approved arms trial), and the split of the other 45.** | **Planned below. Waits for go. A stop after each batch of 5.** |
| 2 | Fix the odd spots the rules did not remove, on the parts. | Not planned. Waits for go. |
| 3 | The new heads and the neck fix, on the parts. | Not planned. Waits for go. |
| 4 | Rebuild every layer (hair, beards, outfits) with the one command, tests, check on the phone. | Not planned. Waits for go. |
| Later | Animation from parts (flex, squat, walk). | Not planned. |

## Decisions that hold for every step

1. **The base is today's hand-drawn body**, not the generated one. Source: `assets/body/index/` read through `init()` and `cell()` of `tools/art/lifter_looks_draw.mjs` (the bald body, `bg` / `bc`). Checked for this plan: it is pixel for pixel `docs/moodboard/body-comp/grid/today/body.png` (0 px differ in all 50 cells).
2. **Parts first.** The picture the app ships will always be "the parts put together at rest". Every later fix is done on the parts, so any later pose has the fixes in it.
3. **One tool, one data file.** `tools/art/lifter_fix.mjs` (new) and `tools/art/lifter_fixes.mjs` (new, data, hand editable).
4. The generator (`tools/art/lifter_bodies.mjs`, `tools/art/lifter_parts.mjs`) stays in the repo untouched in Step 1. Whether the one command (`node tools/art/lifter_looks.mjs`) runs the new tool is a later step.
5. A thing a worker sees that is not in this plan is **not changed**. It goes into `docs/moodboard/body-comp/open-questions.md` (one line: body, rows, columns, what). No questions in chat.

---

# Step 1: the tooling, and the split into parts

## Goal

Every one of today's 50 bodies exists as 19 separate parts, each with its pivot. Put together at rest, the parts give back today's picture **pixel for pixel**. Nothing is fixed, no head is changed.

Step 1 changes **no file the app uses**: nothing in `lib/`, `test/`, `assets/body/lifter/`, `assets/outfits/`, and not `tools/art/lifter_looks.mjs`, `lifter_outfits.mjs`, `lifter_bodies.mjs`, `lifter_heads.mjs`. It adds two tools files, one page, and three files in `assets/body/parts/` (that folder is not shipped: `pubspec.yaml` lists only `assets/body/lifter/`). It must not overwrite `body.png`, `beard.png`, `palette.png`, `checks.json` already in `assets/body/parts/`.

## The parts (19 per body)

| Part | Rows at rest | Pivot `[x, row]` | Parent |
|---|---|---|---|
| `shorts` (hips) | 67/68-83 | `[51.5, 76]` | root |
| `torso` | 32-67 | `[51.5, 67]` | shorts |
| `head` (head + neck) | 0-33 | `[51.5, 31]` | torso |
| `upperL`, `upperR` | 34-58 | row 39 | torso |
| `foreL`, `foreR` | 59-75 | row 59 | upper |
| `handL`, `handR` | 76-85 | row 76 | fore |
| `thighL`, `thighR` | 84-94 | row 85 | shorts |
| `shinL`, `shinR` | 95-107 | row 95 | thigh |
| `shoeL`, `shoeR` | 107-125 | row 107 | shin |

Pivot rows are `PIVOT_ROWS` of `tools/art/lifter_parts.mjs` (upper 39, fore 59, hand 76, thigh 85, shin 95, shoe 107). Pivot x of a limb part = the middle of the part's own pixels in the pivot row (`x0 + (w - 1) / 2`, as `docs/moodboard/body-comp/drawn/drawn.mjs` does). The cut rows are data: `CUT = { elbow: 59, wrist: 76, knee: 95, shoe: 107 }`.

## How a pixel gets its part (label rules)

Pixel kinds come from the colours, as `docs/moodboard/body-comp/measure.mjs` `cellClasses` does: skin = group 1 (red 1); shorts = fixed columns 6, 9, 10, 16, 20; ink = fixed column 0; other fixed colours are shirt above the shorts and shoe / sole below them; fixed colours in rows 0-31 are the face.

1. Rows 0-31: everything is `head`. Rows 32-33: skin is `head` (the neck in the collar).
2. Shirt pixels are `torso`. Shorts pixels are `shorts`.
3. Arm = skin in rows 34-83 that lies outside the cloth of its row (left of the first cloth pixel, right of the last). In rows 84-85: skin with x up to the hand's inner x of row 83 (left side; mirrored on the right) is still the hand. Rows up to 58 `upper`, 59-75 `fore`, from 76 `hand`.
4. All other skin from row 84 down is leg: x <= 51 left, x >= 52 right. Rows up to 94 `thigh`, from 95 `shin`.
5. Shoe and sole pixels (not skin, row 107 and below): `shoe`, split at x 51 | 52.
6. Ink takes the part of a non-ink pixel it touches (4 neighbours). If it touches several parts, the front one wins, in this order: hand, fore, upper, head, shoe, shin, thigh, shorts, torso. Ink that touches only ink or empty space takes the part of labelled ink next to it (repeat until every ink pixel has a part). Ink exactly between the two boots: left half to `shoeL`, right half to `shoeR`.
7. A body's entry can correct the rules: `relabel: [[x0, y0, x1, y1, 'part'], ...]` (a box of pixels, in cell coordinates).

## Seams (hidden pixels)

A part cut out of the picture is open where it touched another part. So each part also stores **seam pixels**: not drawn at rest, drawn later when the part or its neighbour moves. They are made by rule on every run, never hand drawn.
- S1, everywhere: for every non-ink pixel of part A that touches a pixel of another part B, A gets a seam **ink** pixel at B's position.
- S2, joints (elbow, wrist, knee, ankle): each of the two parts also gets 2 rows of overlap past the cut (copies of the neighbour's 2 rows there, only the columns the part has in its last own row), and then its closing ink row. This is the overlap the drawn limb sets of `lifter_parts.mjs` have (upper 33-60, forearm 57-78, hand 76-87).
- S3, the thigh's top under the hand (rows 84-85): the thigh gets copies of its row 86 there, with ink on the outer edge.

## Files

| File | What |
|---|---|
| `tools/art/lifter_fixes.mjs` (new, data) | `CUT`, the pivot table, the ink order, and `BODIES`: one entry per body, `{ relabel: [], split: false, notes: '' }`. Later steps add fields; Step 1 uses only these. |
| `tools/art/lifter_fix.mjs` (new) | `node tools/art/lifter_fix.mjs --split`: reads today's 50 bald bodies, labels, makes the seams, writes the three files below, prints the checks, exit code 1 when a MUST fails. No npm packages; PNG through `tools/moodboard/png.mjs`. |
| `assets/body/parts/parts.png` | Every part of every body, cut out, in index colours as `body.png` (red = group, green = column). Alpha 255 = shown at rest, alpha 128 = seam. |
| `assets/body/parts/parts.json` | Per body, per part: `rect` (where it is in `parts.png`), `at` (its place in the cell at rest), `pivot`, `parent`, `z` (draw order, back to front: thighs, shins, shoes, shorts, torso, head, upper arms, forearms, hands), pixel counts shown / seam. |
| `assets/body/parts/checks_parts.json` | The check results per body. |
| `docs/moodboard/body-comp/parts-view.html` (new) | The page the owner looks at (below). Reads `parts.png`, `parts.json`, `checks_parts.json` and `grid/today/` live. |

## Checks (printed by the tool, per body)

- P1 MUST: **round trip.** The shown pixels of the 19 parts, drawn at their `at` in `z` order, equal `docs/moodboard/body-comp/grid/today/body.png` in the body's cell: 0 px differ, in colour and in emptiness.
- P2 MUST: every opaque pixel of the cell has exactly one part. No part is empty.
- P3 MUST: every part is one connected piece (4 neighbours). An exception needs a line in the body's `notes`.
- P4 MUST: every part, drawn alone with its seams, has a closed ink outline: no non-ink pixel touches empty space.
- P5 MUST: every pivot lies within its part's rows and between the part's first and last column in the pivot row.
- P6 MUST: `parts.json` and `parts.png` agree (every `rect` inside the image, pixel counts match), and a second run writes byte for byte the same files.
- P7 REPORT: left part against the mirrored right part: px that differ in shape, per pair. (Expected not to be 0: it is the input of Step 2.)
- P8 REPORT: widths of upper arm, forearm, hand (median of rows 40-50, 60-67, 76-82) and of the thigh, per side.
- At the end of every batch: `flutter analyze lib test` must still say no issues (nothing in `lib/` or `test/` changed, so this only proves nothing else broke). No flutter test is needed in Step 1.

## Batches (10, of 5 bodies each)

P1 and P2 run on all 50 from the first batch on and must pass for all 50 (they are automatic). P3-P5 must pass for a body when its batch sets `split: true`.

| Batch | Bodies | Also |
|---|---|---|
| 1.1 | `M00 M10 M20 M30 M40` | **The tooling**: both tools files, the three output files, the page, checks P1-P8. First proof of the split on these 5 bodies. |
| 1.2 | `M01 M11 M21 M31 M41` | |
| 1.3 | `M02 M12 M22 M32 M42` | |
| 1.4 | `M03 M13 M23 M33 M43` | |
| 1.5 | `M04 M14 M24 M34 M44` | |
| 1.6 | `F00 F10 F20 F30 F40` | |
| 1.7 | `F01 F11 F21 F31 F41` | |
| 1.8 | `F02 F12 F22 F32 F42` | |
| 1.9 | `F03 F13 F23 F33 F43` | |
| 1.10 | `F04 F14 F24 F34 F44` | Wrap-up: all 50 `split: true`, P1-P6 pass for all 50, the P7 and P8 tables in the report. |

**A short stop after batch 1.1**: the owner sees the first 5 bodies in parts and says go before 1.2-1.10 run.

Work of a batch, per body:
1. Run `node tools/art/lifter_fix.mjs --split`. Read the body's check lines.
2. Open the page for the batch. Look at the parts pulled apart: is every pixel on the right part?
3. Wrong labels: add boxes to `relabel` in the body's entry, run again. Never change a rule for one body.
4. Set `split: true`. Anything odd that is not a label goes into `open-questions.md`.

What to watch for (measured on today's bodies):
- Rows 84-85: the hand's last skin runs into the thigh with no ink between (49 bodies, not `M40`). Rule 3 decides where the hand ends. On the female bodies the thigh is wider than the shorts and lies under the hand: the thigh's top comes from seam S3.
- `M40`: the hand does not touch the shorts (a 2 px slit, rows 74-84). Fine.
- Gaps between arm and waist (`M02 M03 M04 M13 M14 F02 F03 F04 F14`, and 2 x 2 holes on `M01`): two ink lines there, the outer one is the arm's, the inner one the torso's.
- Muscle 3-4: the trapezius skin in rows 29-33 is `head`; the arm's top ink row is 34.
- Female heads (all 25): the head is cut on the right, with no ink there in rows 5-32. Rule 1 labels it `head` anyway. P4 will fail on the head for this reason: for the `head` part only, P4 is REPORT in Step 1 (the new heads come in Step 3).
- Between the boots: a hole at fat 3 (`M34 F30 F31 F32 F23 F33 F24 F34`, x 50-53, rows 108-115) and a 6 px ink slab at fat 4 (`M42 M43 M44 F40 F41 F42 F43 F44`). Split at x 51 | 52. On the hole bodies skin in row 107 touches the hole: note it, do not fix it.
- First shirt row is 32 on the strong bodies and 33 on the others; shorts start at 67 on `M01 F00 F01 F04` and at 68 on the others. The rules go by colour, not by row, so this needs no entry.

## What each batch delivers

- The entries of its 5 bodies in `lifter_fixes.mjs` (`split: true`, any `relabel`, `notes`).
- The rebuilt `parts.png`, `parts.json`, `checks_parts.json`.
- A report of at most 15 lines: the 5 bodies' check lines (P1-P8), how many `relabel` boxes each needed, what went into `open-questions.md`, and the page address. At most 2 small screenshots; read the page as text where that is enough.
- Batch 1.1 also: the tools and the page, and the P1 / P2 result for all 50.

## The check that proves Step 1 is done

`node tools/art/lifter_fix.mjs --split` ends with: 50 of 50 bodies `split: true`; P1 0 px differ in all 50 cells; P2, P3, P5, P6 pass for all 50; P4 passes for all parts but the 25 female heads. `git status` shows no change in `lib/`, `test/`, `assets/body/lifter/`, `assets/outfits/` from Step 1. `flutter analyze lib test`: no issues.

## What the owner sees at the stop

`http://localhost:8139/.claude/worktrees/agent-aba9a25e1d68018a5/docs/moodboard/body-comp/parts-view.html?batch=1.1` (any batch, or `?batch=all` for the grid).

Per body, big (6x), light skin:
1. today's picture;
2. the parts pulled apart (each part moved away from the middle, so the cuts show), hidden seam pixels in pink, pivots as dots;
3. the parts put together again, with "0 px differ" or the differing pixels in red;
4. the body's check lines, failed ones in red.

If the page gets PASS / FAIL marks or notes from the owner, they are kept outside the generated files, so a rebuild never loses them.

At the stop the owner is asked one thing: are the cuts and pivots where a moving lifter needs them (shoulder, elbow, wrist, hip, knee, ankle)? Then go for Step 2.

## Batch 1.1 notes

Choices the plan left open. All keep P1 at 0 px differ.

- **Source of the pixels:** the tool reads `docs/moodboard/body-comp/grid/today/body.png` directly (the plan says it is pixel for pixel the bald body), not through `init()` / `cell()`. Pixel kinds come from `cellClasses` of `measure.mjs` (imported).
- **P1 and P2 run on all 50 bodies and pass (50 of 50).** Parts, seams and checks P3-P8 are computed for all 50 too (`--all` prints them), but `parts.png`, `parts.json` and `checks_parts.json` hold only the bodies with `split: true` (batch 1.1: `M00 M10 M20 M30 M40`). P1 for these 5 is also computed again from the written files.
- **Skin inside the cloth span** (rows 34-83, between shirt / shorts pixels) is `torso` above the first shorts row and `shorts` from it. No body in batch 1.1 has any.
- **Ink rule 6** is run in passes: pass 1 gives ink the part of its non-ink neighbours (front first, `INK_ORDER`); later passes give still unlabelled ink the part of labelled ink next to it. A tie between a left and a right part (same kind) goes by x (<= 51 left).
- **Seam rule S2, side closing:** a seam pixel that is not ink and touches empty space (the sides of the 2 row overlaps) is turned into ink. Without it P4 failed by 2-8 px per limb part at every joint.
- **S2 columns** are the columns the part has in its last own row (cut - 1 for the upper part of a joint, `cut` for the lower), the closing ink row is `cut + 2` (upper part) and `cut - 3` (lower part).
- **Pivot x** of a limb part = middle of the first and last shown pixel of the part in the pivot row (`x0 + (x1 - x0) / 2`, so half pixels are possible). The thigh's pivot is biased a little to the outside where the hand's skin takes part of row 85.
- **`parts.json` shape** follows `drawn/out/drawn.json` of the earlier mockup: top `cell {w, h}`, `bodies.<name>` with `cell [cx, cy]`, `sex`, `fat`, `muscle`, `pivots` (here per part id, e.g. `upperL`), `parts[]` with `id`, `w`, `h`, `x0`, `y0` (box of shown + seam pixels, in cell coordinates), plus `rect` (box in `parts.png`), `pivot`, `parent`, `z`, `shown`, `seam`. Part ids are the earlier mockup's (`torso shorts thighL shinL shoeL upperL foreL handL`, and new: `head`); the mockup's `capL` (shoulder cap) is not part of this split. Top level also has `order` (draw order kinds) and `parts` (the 19 ids).
- **`parts.png`** is 1024 wide, parts packed in shelves, 1 px apart.
- **The page** also has a 4th view per body: the arms raised 90 degrees about the shoulder pivots ("raise 90" of the mockup, upperL +90, upperR -90, no clean-up, no seams), as a first proof the parts can move. The page lists every body found in `parts.json`; `?batch=` is accepted but not used to filter yet.
- **P4 on the other 45 bodies** (not part of this batch): the bodies with the hole between the boots (`M34 F23 F24 F30-F34`) already show P4 failures on `shinL` / `shinR` (2 px each, at x 50-53, row 107): skin in row 107 touches the hole, as the plan said to note.

---

# Step 1b: the clean-arm rules on all 50 bodies

Plan only. It replaces batches 1.2-1.10 of Step 1: the 45 bodies not yet split are split **in the same batch** that gives them the rules.
Why together: the split of all 50 already passes P1 and P2 by machine; what is left per body is looking at the labels, and that is the same looking, on the same page, that the rules need. The rules read the split parts, so a wrong label shows at once as a failed rule check. And the owner gets 10 stops, not 19. Inside a batch the order stays: first `split: true` (P1-P6 of Step 1), then the rules.

Base: the trial in `docs/moodboard/body-comp/arms/` (M30 and F30, round 2, owner: "looks right"). Today's bodies stay the base. Heads are not touched (Step 3). Thigh, shin and shoe pixels are not touched.

Step 1b changes no file the app uses (same list as Step 1).

## What was measured for this plan

The trial code was run once on all 50 bodies in a scratch folder (nothing in the repo written). It runs on all 50 with no crash. What it showed:

- **Three kinds of torso.** "Need" = how far the belly (rows 45-59) sticks out past the torso at the armpit.
  - **TURN (16 bodies, need 2 px or more):** `M20 M30 M40 M31 M41 M42 M43 F10 F20 F30 F40 F21 F31 F41 F32 F42`. Turn 4 to 32 degrees (`M40` 32.4, `M41` 25.1, `M30 F40` 22.6, `F30 F41 M42` 19.0, `F20` 15.4, `M43 F31 F42` 12.4, the rest under 8).
  - **STRAIGHT (17, waist at most 2 px inside the armpit line):** `M10 M11 M21 M22 M32 M33 M34 M44 F00 F11 F12 F22 F23 F33 F34 F43 F44`. No turn, the arm lies on the torso all the way.
  - **V (17, waist 3 px or more inside):** `M00 M01 M02 M12 M03 M13 M23 M04 M14 M24 F01 F02 F03 F13 F04 F14 F24`. No turn, a gap opens beside the waist (`F04` up to 11 px, `M04` 8, `F03 F14` 7, `M02 M03 F02` 6).
- **A bug in the trial rule on strong bodies.** Muscle 2-4 bodies have a chest bump 2 px wide at rows 42-44. The trial measured the armpit at row 39 only, so the bump swung the whole arm out 20.6 degrees on 22 bodies. Fixed below (rule A3). `M30` and `F30` do not change with the fix (685 and 623 px, as approved).
- **Today's arm has no ink line toward the shirt**: its darkest skin shade sits against the cloth. The clean arm's inner ink line is new on every body (as in the trial).
- **Today's arm has detail rows** the trial dropped: the elbow crease (one row of shade 1 at row 59-60), a shadow row under the armpit (row 43) and at rows 55-56, knuckle marks in rows 81-83.
- **Thighs wider than the shorts:** males 0-1 px (`M10` 3, `M44` 4); females 4-10 px (`F22 F32 F42 F33 F44` 8, `F43` 10). On the strong females the wide thigh top is hidden under today's hand.
- **Mirror:** making torso and shorts symmetric changes 2-42 px per body (20 or more on the torso of `M00 M01 M12 M13 M14 M24 F01 F02 F04 F14`, on the shorts of `M41 M02 M12 M03 M04`).
- **Px that differ from today** with the trial rule plus the fix: arms up to 10 px wide 493-776 (`M40` 1015); 11-12 wide 667-895; 13-16 wide 1258-1481; 18-20 wide 1513-1741. Of these, 40-300 px change the outline (`M40` 404, `F04` 396); the rest is shading and the new ink line.

## The rules, with conditions and numbers

Every rule runs on every body and decides by measuring the body, never by its name. The lists above are what to expect, not switches. All measures are taken on the LEFT side; the right side is the mirror.

Words: `edge(y)` = first cloth pixel of the torso or shorts in row y (after rules M and H). `lim(y) = edge(y) - 1` = the column of the torso's ink ring, the last column the arm may use. `I(y)` = the arm's inner ink column. Gap = `lim(y) - I(y)`.

### Rule T, torso owns the belly (all 50)
Today's shirt and shorts edge is kept. The torso and shorts get a closed 1 px ink ring on every empty neighbour, as in the trial (hidden under the arm at rest). The thighs' hidden top (seam S3, rows 84-85) and an ink ring on the thigh's outer side in rows 84-90 are shown where the new hand no longer covers them. No shirt pixel is invented.

### Rule M, mirror (all 50; runs first)
Torso (its own rows, 32/33 to the shorts) and shorts are made exactly symmetric in shape: the left side is kept, the right becomes its mirror; each side keeps its own shading, new pixels copy the row's edge pixel. A body's entry can say `mirror: 'right'`. Both choices always change the same number of pixels, so the count cannot pick the side: the eye does. Arms and caps are mirrors by construction (the left arm is built, the right is its copy).

### Rule H, shorts hem (every body whose thigh is wider than the hem; runs second)
`d` = hem edge in the last shorts row minus the thigh's outer skin edge in rows 84-87. If `d` is 0 or less: nothing. Else the hem flares in a straight line to cover the thigh, over `clamp(2 x d, 4, 16)` rows ending at the last shorts row, so the slope is at most 1 px per 2 rows (`F30`: 6 px over 12 rows, as approved). New pixels copy the shorts' own edge pixel of the row. Thigh pixels are not touched. Expected: males 1 px (a single step), `M10` 3, `M44` 4; females 4-8; `F43` 10 px over 16 rows (steeper than the limit, reported). An entry can set `hem: n` (px) to override.

### Rule A, the clean arm (all 50)
- A1 width at the shoulder: `w0` = today's arm skin width, median of rows 39-43. `wTop = max(5, w0 - 1)`: the innermost skin column becomes the inner ink line. The floor of 5 only lifts `M00` (today 4).
- A2 taper: `wTop` up to 7: none. Else `T = clamp(wTop - (hand0 - 1), 2, 4)` px, `hand0` = today's hand skin width (median of rows 78-82). T = 2: minus 1 at row 49, minus 1 at row 68 (the trial). T = 4: minus 1 at rows 46, 55, 64, 72. The hand is 1 px wider than the wrist and never wider than the elbow. Expected T = 4 on `M33 M43 M34 M44 F24 F34 F44`. The taper comes off the outer edge; the inner edge is the line the pose is built on.
- A3 the armpit line: `I0` = the smallest `lim(y)` over rows 34 to pivot row + 5 (not row 39 alone). This is the fix for the chest bump.
- A4 shoulder pivot row: 39, or lower on wide arms so a raised arm does not rise above the shoulder top: `max(39, 33 + ceil((wTop + 2) / 2))` (wTop 9: 39; 13: 41; 19: 44). Elbow 59, wrist 76 as in Step 1.
- A5 shading: each row takes today's shades of the same row: the 2 outer columns, the 2 inner columns, the middle cut or repeated to the width. So the elbow crease, the shadow rows and the knuckle marks stay. Cap rows 34-38 and the outer edge at the shoulder are today's. This differs from the trial (one profile from row 41) only inside the arm; outline and ink are the trial's.
- A6 the hand ends in the body's own last hand row of today (85 where measured), closed with an ink row.
- The arm is stored twice: straight (for every other pose) and at rest.

### Rule S, straight shorts sides (all 50; runs after M, before H)
The shorts' side edge never bumps out and back in. For each shorts row, the left edge is moved in to min(largest edge above, largest edge below) when that is larger than the edge itself (right side: the mirror). A flare that only goes out (the hem) is not touched. This removes the hip lump of today's M00 (rows 69-72, 2-3 px, today's hip shape, not the hem flare nor a seam); M10 and M20 do not change.

### Rule R, the rest pose (all 50)
- R1 upper arm (pivot row to 59): `I(y) = I0 - round((y - pivot) x t)`, `t` = the smallest value (steps of 0.001) at which `I(y)` is never past `lim(y)`. TURN bodies get t > 0; STRAIGHT and V bodies get t = 0: **the arm hangs straight down, no turn**.
- **R1b threshold (owner, after M20): a shoulder turn under 25 degrees (`RULES.straightBelowDeg`, was 10 until M30 was asked to hang straight; M40 at 32.4 degrees stays the turn) is not a turn. The body is STRAIGHT (or V by its waist) and hangs as in R3 for STRAIGHT and V. Where the belly and the hanging arm overlap, the belly is drawn in front: arm pixels that lie on torso or shorts pixels are cut off (the arm part keeps hidden closing ink, R-5 stays 0).**
- R2 limit: t at most 0.65 (33 degrees). `M40` (0.634) is the extreme. Above it the tool fails the body; it is not tuned.
- **R3 for STRAIGHT and V bodies (owner, after seeing M00): the whole arm, upper arm, forearm and hand, hangs as one straight vertical shape from the shoulder (inner ink column I0 on every row). No in or out moves of the forearm, no following of the waist, no gap snapping. The gap beside the waist is whatever the straight arm leaves; it is reported per row. TURN bodies keep R3 below.**
- **R3b (owner, after M30): below the widest belly row (the row with the smallest `lim`, rows pivot to 83) the forearm and hand never step out: the look-ahead stops there, the inner edge only moves in toward the shorts, and the outer edge never moves out (the hand is then as wide as the wrist, not 1 px wider).**
- R3 (TURN bodies) forearm and hand (rows 60-83): starts plumb at the elbow, then may move in 1 px per 2 rows toward `lim(y)`, never past it. New: it also moves out at most 1 px per 2 rows (a look-ahead, so the edge below never throws it out in one jump). Rows after 83 keep row 83's place.
- R4 the gap rule (TURN bodies only; STRAIGHT and V bodies are exempt, see R3): a gap of 1 or 2 px is never left: in those rows the arm's inner ink snaps onto the ring (the arm gets 1-2 px wider on its inner side; the widening changes by at most 1 px from row to row). A gap is therefore 0, or 3 px and more. No gap may be wider than 12 px. A short pocket (3 px or more wide, under 6 rows tall; the approved `M30` has one of 2 rows) is allowed and reported.
- R5 V bodies: nothing special. The plumb upper arm leaves the V gap beside the waist (it "looked fine and should stay"), the forearm leans in by R3 and the hand rests on the hip. The forearm no longer fills the waist (W8 goes away by construction; W4, W5, W6 and W11 too).
- An entry can override: `arm: { w: [top, wrist], t: 0.4, foreIn: 6 }` (width, turn, most px the forearm may move in). Every override needs a line in `notes`.

### Rule C, raised-shoulder cap (all 50)
A skin disc of radius `(wTop + 2) / 2` at the shoulder pivot, its torso half only, closed 1 px ink outline, shading continues the arm's bands; the straight arm's base is cut to the same round. Stored as two new parts `capL`, `capR` (parent torso, drawn between torso and upper arm, hidden at rest).

## Tooling: one tool, one data file

- **The rules are written into `tools/art/lifter_fix.mjs`** as a second stage after the split, and the numbers into `tools/art/lifter_fixes.mjs`. `arms.mjs` is not imported and not changed: it is trial code (it runs a patched copy of the tool, has M30 / F30 and fixed rows built in, writes a picture, not parts). Its logic is carried over function by function (mirror, hem, ring, arm, pose, cap) and the trial's output stays in the repo as the reference for check R11.
- Commands: `node tools/art/lifter_fix.mjs --split` works as today (today's picture, check P1). `node tools/art/lifter_fix.mjs --split --rules` runs split, then M, H, T, A, R, C, and writes the parts. `--all` prints every body.
- `lifter_fixes.mjs` gets a `RULES` block (every number above: rows, floors, clamps, limits) and per body `rules: false` plus the optional `mirror`, `hem`, `arm`. A body counts as done when `split: true` and `rules: true`.
- Files written (all in `assets/body/parts/`, not shipped): `parts.png` and `parts.json` now hold, per done body, the 19 parts after the rules plus `capL`, `capR` (21). Shown pixels = the rest pose, so "parts put together at rest" still is the picture. Each arm part also has a `straight` box, and the body has `rest: { class, t, degrees, pivotRow, widths, foreIn, hem, mirrorPx }`. New: `rest.png` (the new rest picture of every done body, same cells as `grid/today/body.png`) and `checks_rules.json`. A body with `split: true` only keeps its Step 1 parts.
- New page `docs/moodboard/body-comp/arms-view.html` (built like `arms/index.html`, reads the files above live). `parts-view.html` stays for the split.

## Checks per body (printed by the tool; exit code 1 when a MUST fails)

P1-P6 of Step 1 stay MUST for the split stage (P1 against today's picture). Added for the rules:

- R-1 MUST round trip: the parts at rest give `rest.png`, 0 px differ; a second run writes the same bytes.
- R-2 MUST (hanging arms: both limits grow by the number of arm px hidden behind the belly) **"N px differ from today"**, with the split by rows (34-45, 46-58, 59-75, 76-86) and the count that changes the outline. Limits by today's arm width `w0`:

  | `w0` (px) | all px, limit | outline px, limit |
  |---|---|---|
  | up to 10 | 850 | 320 |
  | 11-12 | 1000 | 320 |
  | 13-16 | 1600 | 320 |
  | 17-20 | 1900 | 320 |

  Named exceptions, set now: `M40` 1100 / 450 (the 32 degree turn), `F04` outline 450 (the widest V gap). Rows 0-33 and rows 91-127 must differ by 0 px. A body over its limit is not tuned: stop, show it.
- R-3 MUST symmetry: torso and shorts shape, 0 px off the mirror; arms and caps 0 px off (shape and colour).
- R-4 MUST closed outlines: P4 on every part alone (torso with its ring, both arm versions, caps, flared shorts). Heads stay REPORT.
- R-5 MUST the arm never covers cloth: 0 arm pixels on a torso or shorts pixel that is not ink.
- R-6 MUST gap rule (relaxed for STRAIGHT and V bodies, which only keep the 12 px maximum and report the gap per row): 0 rows with a gap of 1 or 2 px; no gap over 12 px. REPORT: pockets, widest gap against today's widest gap.
- R-7 MUST pose: t at most 0.65; forearm moves at most 1 px per 2 rows, in and out; the arm's outer edge has no one-row tick and moves at most 1 px per row.
- R-8 MUST hem: in the last shorts row the hem is at least as wide as the thigh (rows 84-87), both sides; thigh pixels 0 px changed. REPORT: slope over 1 px per 2 rows.
- R-9 MUST raise-90, no holes: both straight arms turned 90 degrees about the pivots, with caps. No skin or cloth pixel touches empty space; no closed-in empty pocket (the hole between the boots of the W10 bodies is exempt); the cap touches no head pixel; the raised arm stays below the shoulder's top row.
- R-10 MUST widths: `wTop` 5 or more; hand not wider than the elbow. REPORT: the four widths against today's.
- R-11 MUST trial match (`M30`, `F30`): outline and ink equal to `arms/out/arms.png`, rest and raised views, 0 px. Skin shades may differ only in the detail rows of A5; the count is printed. Run from batch 1b.1 on, for both.
- R-12 MUST the hand ends in today's row.
- `flutter analyze lib test` at the end of every batch. No flutter test.

## Batches (10, of 5 bodies; a stop after each)

Males and females alternate, weak to strong, so the hem rule and both sexes are proven early and the hardest arms come when the rules have settled.

| Batch | Bodies | Also |
|---|---|---|
| 1b.1 | `M00 M10 M20 M30 M40` (already split) | **The tooling**: the rules stage, `RULES`, the new files, the page, all checks. One V, one STRAIGHT, three TURN bodies incl. the extreme. R-11 for `M30` and `F30`. |
| 1b.2 | `F00 F10 F20 F30 F40` | The hem rule on real bodies. From here every batch also finishes the split of its 5. |
| 1b.3 | `M01 M11 M21 M31 M41` | |
| 1b.4 | `F01 F11 F21 F31 F41` | |
| 1b.5 | `M02 M12 M22 M32 M42` | First wide arms, first big V gaps. |
| 1b.6 | `F02 F12 F22 F32 F42` | First 8 px hems. |
| 1b.7 | `M03 M13 M23 M33 M43` | First taper of 4. |
| 1b.8 | `F03 F13 F23 F33 F43` | `F43`: the 10 px hem. |
| 1b.9 | `M04 M14 M24 M34 M44` | |
| 1b.10 | `F04 F14 F24 F34 F44` | Wrap-up: 50 of 50 done, all MUST pass, the tables of turn, widths, hem, px differ. |

The owner's go after 1b.1 and 1b.2 fixes the rules. A rule or number changed later re-runs every done body; the tool lists the done bodies whose picture changed, and the page shows them again marked "changed since you passed it".

Work of a batch, per body:
1. (from 1b.2) Split as in Step 1: run, look at the parts apart, add `relabel` boxes, set `split: true`.
2. Run `--split --rules`. Read the body's check lines.
3. Look at the page: rest against today, parts apart, arms raised.
4. A MUST that fails: first ask whether the labels are wrong. If not, use an override in the body's entry with a line in `notes`. Never change a rule for one body; never tune to get under a px limit.
5. Set `rules: true`. Anything odd that the rules do not cover goes into `open-questions.md` (it is Step 2 material).

What each batch delivers:
- The 5 entries in `lifter_fixes.mjs`; the rebuilt `parts.png`, `parts.json`, `rest.png`, `checks_parts.json`, `checks_rules.json`.
- A report of at most 15 lines: per body the class, turn, widths, hem px, mirror px, "N px differ" against its limit, failed checks, overrides used; what went into `open-questions.md`; the page address. At most 2 small screenshots; read the page as text where that is enough.
- 1b.1 also: the tool stage, the page, and the checks printed for all 50 (`--all`) as a forecast.

What the owner sees at each stop: `http://localhost:8139/.claude/worktrees/agent-aba9a25e1d68018a5/docs/moodboard/body-comp/arms-view.html?batch=1b.1`

Per body one row, big (6x), light skin, as in `arms/index.html`:
1. today;
2. the new rest pose (a switch shows the differing pixels in red), with "N px differ, limit L";
3. the parts apart: the closed torso, the flared shorts, the straight arms, the caps, pivots as dots;
4. the arms raised 90 degrees;
5. the numbers: class, turn in degrees, widths, hem px, mirror px, and the check lines, failed ones in red.

PASS / FAIL marks and notes are stored in their own file, which the tool never writes, so a rebuild keeps them. A PASS with a note is still a wish: the worker copies it into `open-questions.md`.

The check that proves Step 1b is done: `node tools/art/lifter_fix.mjs --split --rules` ends with 50 of 50 `split: true` and `rules: true`; P1-P6 and every R MUST pass (heads REPORT); `git status` shows no change in `lib/`, `test/`, `assets/body/lifter/`, `assets/outfits/`; `flutter analyze lib test`: no issues.

## Risks

- **The px limits are a forecast** from the trial code, before rules A2, A5 and R3 existed. They may be off by a few hundred. A limit is a "stop and look" line, not a goal; if a whole class sits over it for a good reason, the owner moves the limit at the stop.
- **Wide arms (13 px and more, 22 bodies) were never seen with the rules.** The trial covered arms 7 and 9 wide. A clean 17 px arm may look like a plank; a 21 px cap may look like a ball on the shirt.
- **The hem on strong females** (8-10 px a side): the flare pushes the hand out, because the arm may not cover the hem. This is where "thighs untouched" costs most.
- **The V gap grows** against today on the bodies whose forearm filled the waist (`M02 M12 F02 F03 F14`, `F04` up to 11 px).
- **Left is kept in the mirror.** Where the left side was the odd one, the odd shape is doubled.
- **`M00`:** the 5 px floor makes its arm 1 px wider than today at the shoulder.
- **Rule R3's look-ahead and rule A5 are new** against the approved trial. R-11 guards the outline; the shading of `M30` and `F30` will differ from the trial in the detail rows.
- **Outfits, hair and beards are cut from the old outline.** They will not fit until Step 4. Nothing shipped changes before that.
- The female heads still fail P4 (Step 3), and the hole between the boots stays (Step 2).

## What needs the owner's eye

- Batch 1b.1: `M30` beside the approved trial (same outline, now with elbow crease and knuckles); `M40` (the 32 degree turn and the old slit at the hand); `M00` (the thinnest arm, straight, with a V gap).
- Batch 1b.2: `F30` beside the trial; the hem flare on thin females (`F00 F10`, 4 px).
- Straight arms on STRAIGHT and V bodies: is "no turn" right, or does a strong thin body want a small turn out?
- The V gap on `F04 M04 F03 F14`.
- The cap and the raised arm on arms 13 px and wider.
- The 8-10 px hems (`F22 F32 F42 F33 F43 F44`).
- Any body where the mirror changed 20 px or more.

## The later steps (no detail yet)

- Step 2: the odd spots that the rules did not remove, on the parts.
- Step 3: the new heads with the neck fix, on the parts.
- Step 4: rebuild every layer (hair, beards, outfits) with the one command, tests, check on the phone.
- Later: animation from the parts (flex, squat, walk).

## Step 1b batch 1 notes

Batch 1b.1 (`M00 M10 M20 M30 M40`) is built: the rules stage in `tools/art/lifter_fix.mjs`, the `RULES` block in `tools/art/lifter_fixes.mjs`, `assets/body/parts/{parts.png, parts.json, rest.png, checks_rules.json}`, the page `arms-view.html` and its marks file `arms-marks.json`. `node tools/art/lifter_fix.mjs --split --rules [--all]`; all MUST checks pass for the 5 bodies (class and numbers: V 0 / straight 0 / turn 6.2 / turn 22.6 / turn 32.4 degrees). Choices the plan left open or that two checks forced:

- **`--split` alone** still writes the Step 1 files (19 parts); only `--split --rules` writes the rule parts and `rest.png`, `checks_rules.json`. `--all` prints a forecast for all 50 (rules run on the unsplit labels; nothing of them is written). Forecast MUST failures, for the next batches: R-9 on `M01 M02 M12 M31 M34 M41 M42 M43 M44 F02 F03 F21 F22`, R-3 on `F04`, R-2 on `F33`, R-11 on `F30` (6 px outline and ink in the rest view: R3's look-ahead moves the forearm differently from the trial). No body is over its px limit.
- **Rows 0-33 stay today's (R-2) and the trial is compared from row 34 (R-11).** The trial dropped 2-3 px of today's shoulder-corner ink at row 33 (they were labelled arm). R-2 forbids that, so those px stay in `upperL/R`. R-11 compares rows 34-127 only. For M30 the outline and ink match the trial in both views (0 px); skin shades differ in 26 px (8 rows, the detail rows of A5) in the rest view and 14 px in the raised view.
- **R-7 ticks.** The approved M30 has one-row ticks on the outer edge at rows 48-49 (the taper row 49 meets a step of the shoulder turn), and the hand row 76 gives the same at M40. A tick at a taper row (the row or the one above) or at the wrist is the rule's own 1 px step: it is reported ("planned ticks") and not failed. Any other tick fails R-7.
- **R-8 and the right thigh.** Today's right thigh is up to 1 px wider than the mirror of the left (M30, row 85). Rule H and R-8 measure the left thigh and use the mirror for the right (the hem is symmetric by rule M); the right thigh's extra px are reported (`rightThighOutPx`) and go to open-questions.md. Thigh pixels are never changed.
- **Rule H window.** When the flare window reaches above the first shorts row (16 rows on shorts that start at 68) it starts on the first shorts row instead; the slope then is a little steeper.
- **Rule T ring on the thigh:** the plan's "outer side" is "x at most 31" in the trial (|x - 51.5| >= 20). It is now measured from the thigh: `min(20, 51.5 - thighEdge - 2)`, so M00 (thigh edge 38) gets its ring too; M30 and F30 are unchanged (20).
- **Shoulder ears.** Ink of torso or shorts (rows 34 and below) that no longer touches any cloth pixel of its part after the mirror (today's shoulder corner ink on the right, 2-3 px) is removed before the ring is made. Without it the raised view had a closed 3 px hole at the right shoulder (M20) that the left side did not have.
- **Seams of the rule parts:** all non-head parts get hidden closing ink on every empty neighbour of every non-ink pixel (so R-4 holds with the arm's diagonal shoulder steps); the head's seams stay as in Step 1; the caps are not closed on the side that joins the arm (R-4 skips that edge).
- **Owner round 2 (M20, M30):** threshold 10 degrees (R1b) turns M20 into STRAIGHT (hangs, 720 px differ, outline 204 of 320, belly in front, 26 rows with a 1 px gap). R3b: M30 691 px differ (outline 192), rest view still equals the trial down to its widest belly row (R-11 rest is compared only to that row now: below it the trial is superseded by the owner; raised view still 0 px). M40 changes by 6 px (1022 px differ, outline 410): its hand also stepped out 1 px at row 76. Forecast kind changes (turn under 10 degrees to straight): `M31 F10 F21 F32` (and M20). Forecast MUST failures now: R-9 `M01 M02 M12 M31 M34 M41 M42 M43 M44 F02 F03 F21 F22`, R-2 `M01 M31 M04 M13 M14` (straight arms differ more from today), R-3 `F04`, R-11 `F30`. R-6 stays relaxed for hanging bodies (gap per row on the page).
- **Owner round 3.** M00: Rule S (above) removes the hip lump (20 px changed on M00). M10 and M20 are byte for byte unchanged. M30: threshold raised to 25 degrees, so M30 (22.6) hangs straight behind the belly (962 px differ, outline 536; R-2 limits now grow by the px hidden behind the belly, so no named exception is needed). Turn bodies in the forecast are now only `M40 (32.4)` and `M41 (28.5)`; bodies that changed kind to straight: `M30 M31 M42 M43 F10 F20 F21 F30 F31 F32 F40 F41 F42` (plus M20 from round 2). Forecast MUST failures now: R-9 `M01 M02 M12 M31 M34 M41 M42 M43 M44 F02 F03 F21 F22`, R-2 `M01 M04 M13 M14 F40`, R-3 `F04`; R-11 for F30 no longer applies (it hangs). M40 (pose kept, 974 px differ, outline 388): turn bodies only get (a) taper rows moved to the nearest row where the pose already steps (M40: 49 to 50, 68 stays) so the outer edge has no one-row tick, (b) the shade of a column that belongs to the next band is taken out of the middle of the row's shading before it is stretched (no 2/3 flicker of the lit band), (c) the inner edge is snapped to the ring, median-filtered over 5 rows and snapped again (no one-row widenings). The wrist step is gone with R3b. R-11 for M30 now compares the raised view only (the rest pose of the trial was superseded by the owner). No check was relaxed besides R-2 for hanging arms.
- **A2 for T = 3** (not needed by the five bodies): the width drops at rows 47, 58, 69. **A5:** each row takes today's shades of the same row, inner column dropped, 2 outer + 2 inner kept, the middle stretched by nearest value. **R4 snap** runs on every row from 35 down (the trial only below the pivot). **R3 look-ahead:** the forearm may move out 1 px per 2 rows with a look-ahead; if the elbow is already too far in, the tool jumps and R-7 fails (does not happen in this batch). **Overrides:** only `arm.t` and `arm.foreIn` are read by the tool; `arm.w` sets the top width; none is used.
- **Straight arm for STRAIGHT and V bodies (owner change after the first look at M00):** when t is 0 the arm hangs as one vertical shape (I = I0 on every row; widths, taper, shading rows, hand end unchanged). The snap of 1-2 px gaps is off for them, so R-6 only checks the 12 px maximum and the page lists the gap per row. TURN bodies (M20, M30, M40) are unchanged. Result: M00 759 px differ (outline 302 of 320), M10 482. R-5 (arm never over cloth) and all other checks stay green.
- **Class names:** `turn` when t > 0; otherwise `V` when the waist is 3 px or more inside the armpit line (rows 45 down), else `straight`.
- **Pivots:** the upper arm's pivot is the middle of its inner and outer ink at the pivot row (as the trial), fore / hand pivots are the middle of their rest pixels at rows 59 / 76. The straight arm is stored as a second box (`straight`) per arm part; the caps (`capL`, `capR`) are stored as hidden (seam) pixels. The raised picture on the page is built from these stored parts.
- **The marks file** is `docs/moodboard/body-comp/arms-marks.json` (the page reads it; the tool never writes it). The page keeps new marks in the browser's localStorage and shows a JSON text to copy into that file. A mark made before a rebuild shows "changed since you marked it" when the body's numbers changed.
- **`BODIES[...].rules` is set to true** for the five bodies, as the batch asks; the owner's PASS is not in the data (it is a mark on the page).

---

## Appendix: what was measured on today's bodies (facts for Step 2, not a plan)

Kept so the measuring is not done twice. No fix is decided here.

| # | Seen on today's bodies | Where |
|---|---|---|
| W1 | Female head = the male head with 3 columns cut off the right: off centre, no ink on the right (rows 5-32). | all 25 F |
| W2 | Hand runs into the thigh, no ink between (rows 84-85). | 49 (not `M40`) |
| W3 | Left and right arm differ: left forearm and hand 1-3 px wider, right upper arm sometimes 1-2 px thinner; `M10` right forearm dented 2 px in rows 57-72. | about 30 |
| W4 | One-row ticks on the arm's outer edge (rows 41-44, 47, 51-54, 61-65). | muscle 2-4, both sexes |
| W5 | Hand wider than the arm and sticking out past the forearm's outer edge. | `M00 M20 M01 F10 F20 F30 F40 F11` |
| W6 | Upper arm 4 px wide. | `M00` |
| W7 | Tiny holes between arm and waist (2 px wide, under 6 rows). | `M01 F02 F14` |
| W8 | Forearm fills the cinched waist (2 px or more wider than the upper arm). | `M02 M12 M23 M24 F12 F13 F14 F24` |
| W9 | Steps that go backwards: male waist at fat 0 (28, 26, 30); male hip at muscle 4 (63, 62); female hip at fat 4 (54, 50, 58); `F14` hip 46 under `F04`'s 47 and waist 34 under `F13`'s 36. | `M01 M44 F43 F14` |
| W10 | Between the boots: a hole at fat 3, a black slab at fat 4. | 16 bodies, listed above |
| W11 | Elbow thorn: outer edge jumps out 2 px in rows 53-58. | `F40` |
| W12 | Thin neck under a heavy head. | `M30 M40 F30 F40` |

Looked fine and should stay: the belly shapes, the arms bowing around the belly at fat 3-4, the V gap beside the waist on the strong thin bodies, the shading, the legs.

Also found, for Steps 3 and 4:
- The stopped build: `drawn.mjs` (a mockup tool) reads `assets/body/lifter/palette.png`, which the pipeline writes 30 wide. It should read `assets/body/index/palette.png` (28 wide, never written).
- `tools/art/lifter_outfits.mjs` was changed for the generated bodies (soles outlined with real ink). Today's bodies have sole-coloured end pixels: the removed `ends` rule has to come back when the outfits are rebuilt from today's bodies.
- The neck fix in `lifter_heads.mjs` (`NECK_NARROW`) gives the female neck lit pixels in rows 28-29 (read from `headGrid`, not built).
