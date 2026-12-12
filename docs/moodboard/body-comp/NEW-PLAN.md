# NEW plan: the 50 NEW bodies become parts for animation

Plan only. Nothing here is built yet. One step at a time: each step ends at a stop, the owner looks and says go.
**Only Step N1 is planned.** Later steps are one line each.

The owner's decision: the generated NEW bodies (`assets/body/lifter/body.png`, the boxy ones) are kept. Today's hand-drawn bodies are no longer the base. `FIX-PLAN.md` stays as the record of the owner's taste; its Step 1 tooling is reused.

Work only in this worktree. Commit only when the owner asks. The worker does not start other agents. Questions go in `open-questions.md`, never in chat.

All numbers are atlas px. A cell is 104 x 128. `M04` = male, fat 0, muscle 4. Cell: column = fat, row = muscle (male) or 5 + muscle (female). Left = x 0-51, mirror of x is 103 - x.

## What was measured for this plan (all 50 NEW bodies, scratch scripts, nothing in the repo written)

1. **Same format.** `assets/body/lifter/body.png` is 520 x 1280, index colours (red = group, green = palette column), the same as `grid/today/body.png`. Shorts columns are the same (6, 9, 10, 16, 20). Its palette is `assets/body/lifter/palette.png` (30 wide, not 28). No conversion is needed.
2. **The existing split already works.** `lifter_fix.mjs --split` pointed at the NEW picture, all 50 forced to split, no relabel boxes: P1 0 px differ 50/50, P2, P3, P4, P5, P6 pass 50/50, the heads are closed (head open 0 on all 50), P7 (left part against mirrored right part) is 0 for all six limb kinds on all 50.
3. **Symmetric.** Shape mirror: 0 px off on all 50 (whole cell).
4. **Arms.** Every arm hangs straight (0 degrees on all 50). No arm lies over the belly: the arm sits flush against the cloth (gap 0) or leaves a gap of 2 px or more with its own ink line (19 bodies, widest: `M04` 10, `M03` 9, `M14` 8). The inner edge steps out 1-5 px going down (the arm gets thinner on its inner side, around the belly). The hand is 1-4 px wider than the wrist. Outer edge: no jumps over 1 px, 3 one-row ticks in total (`M11 M41 F01 F11`). Widths at the shoulder: 8 (`M00 F00`) to 19 (`M04 M14 M24 M34 M44`). The arm's top ink row is 33 (not 34).
5. **No ink between arm and cloth** where they touch: the arm's darkest skin column lies against the shirt. So a lifted arm and the torso under it are both open there. Hidden closing ink is needed (the tool's seams do this).
6. **Thigh wider than the hem** on 23 bodies: `M11 M41` 1 px; females 1-6 px (`F41` 6; `F40 F42 F43 F44` 5; `F30 F31 F33 F34` 4). At rest the hem is behind the hand. A flare by the old rule H (2 rows per px) lies **fully behind the arm at rest on all 23 bodies** (0 flare px would show).
7. **Hand corner.** On 27 bodies (all females with a wide thigh, `M11 M41`) the hand's last rows (84-85) touch thigh skin with no ink between. The old label rule 3 gives 2-3 thigh pixels to the hand there (`F44`: (23,84), (22,85), (23,85)).
8. **Old rule S would damage NEW.** On `M22 M23 M24 M32 M34` the shorts edge looks like "in and out" only because the hand's ink lies over it. Rule S would cut 8-12 shorts px.
9. **The old clean-arm rule (A) would redraw 470-1020 px per body.** It is not wanted: the NEW arm is already a clean drawn arm.
10. **Raise 90 with the NEW arm kept** (rough test with the old cap rule): 27 of 50 pass at once, both trial bodies among them. The others: the raised arm is 1 row too high because the arm top is row 33 (20 bodies), 6-22 px touch empty space (`M03 M12 M20 M42 M44 F12 F33 F42 F43`), and on `M34 M43 M44` the raised arm leaves the 28 px margin of the test picture.

## Decisions

1. **Input: a source switch, no conversion.** `node tools/art/lifter_fix.mjs --src new ...` reads `assets/body/lifter/body.png` and writes to `assets/body/parts-new/`. Without `--src` the tool does exactly what it does today (today's picture, `assets/body/parts/`).
2. **The rest picture never changes.** The parts put together at rest are the NEW picture, 0 px differ. Everything this step adds is **hidden** pixels (alpha 128 in `parts.png`), seen only when a part moves. So hair, beards and outfits in `assets/body/lifter/` keep fitting and nothing shipped changes.
3. **The Step 1b rules on NEW bodies:**

| Old rule | On NEW bodies | Why |
|---|---|---|
| Split into 19 parts, pivots, seams S1-S3, P1-P6 | **kept as is.** P1 now compares to the NEW picture. P4 on the head is now a MUST. | measured 2 |
| Label rule 3 (hand in rows 84-85) | **changed number:** a skin pixel in row y (84, 85) is hand only if x <= (hand's inner x in row 83) - (y - 83). Right side: the mirror. | measured 7 |
| Rule M, mirror | **check only** (0 px on all 50). Nothing is moved. | measured 3 |
| Rule S, straight shorts sides | **dropped.** | measured 8 |
| Rule H, hem at least as wide as the thigh | **kept, as hidden pixels:** the flare (same numbers: `clamp(2 x d, 4, 16)` rows) is stored as hidden shorts pixels. A flare pixel that no arm pixel covers at rest is not drawn and is reported. | measured 6 |
| Rule T, torso owns the belly, closed ring | **kept, as hidden pixels:** torso, shorts and thigh top get hidden closing ink wherever a moved arm would leave them open. No shown pixel changes. | measured 5 |
| Rule A, the clean arm (widths, taper, shading, A1-A6) | **dropped.** The NEW arm's pixels are the arm. Only A4 stays: the shoulder pivot row, with new numbers (below). | measured 9 |
| Rule R, the rest pose (turn, 25 degree threshold, R3, R3b, R4, belly in front) | **dropped as actions** (no arm turns, none lies over the belly). Measured and **reported** per body: step-outs below the elbow, hand against wrist, gaps. | measured 4 |
| Arm stored twice (rest and straight) | **dropped.** One arm: the rest arm is the straight arm. | measured 4 |
| Rule C, raised-shoulder cap | **kept.** Radius `(wTop + 2) / 2`, `wTop` = the arm's skin width, median of rows 39-43 (no "minus 1": the NEW arm has no inner ink column). | |
| R-2 "px differ from today", its limits and exceptions | **replaced** by "0 px differ from the NEW picture". | decision 2 |
| R-11 trial match (`M30 F30`), R-12 hand ends in today's row | **dropped.** | no trial for NEW |
| R-5 arm never covers cloth, R-6 gap rule, R-7 pose, R-10 widths | **report only** (they describe a picture we no longer change). | |
| R-3 symmetry, R-4 closed outlines, R-8 hem, R-9 raise 90 | **kept as MUST** (list below). | |

4. **New numbers** (block `RULES_NEW` in `lifter_fixes.mjs`): arm top row = the first row of `upperL` (33 expected on all 50); shoulder pivot row = `max(39, armTop + ceil((wTop + 2) / 2))` (`M04`: 44, `F44`: 42, `M00`: 39); elbow 59, wrist 76 as before; margin of the raised test picture 48 px (was 28).
5. **Today's parts are not touched.** `assets/body/parts/` (all files) must be byte for byte the same after this step.

---

# Step N1: the NEW bodies split into parts

## Goal

Every NEW body exists as 19 parts plus 2 shoulder caps, each with its pivot and its hidden pixels. Put together at rest they give `assets/body/lifter/body.png` pixel for pixel. An arm raised 90 degrees leaves no hole.

N1 changes no file the app uses: nothing in `lib/`, `test/`, `assets/body/lifter/`, `assets/outfits/`. It does not run `tools/art/lifter_looks.mjs` or `lifter_bodies.mjs` (they rewrite `assets/body/lifter/`). No `dart format`.

## N1.0: the tooling and the trial on 2 bodies. Then STOP.

**Trial bodies: `M04` and `F44`.**
- `M04` (lean, strongest): the widest arm (19 px, so the biggest cap and the lowest pivot, row 44), the widest gap beside the waist (10 px, 39 rows) with two ink lines and the closed ends of the gap at rows 45 and 57.
- `F44` (heavy): thigh 5 px wider than the hem (the hidden flare: 10 rows, 25 px a side), the hand corner on thigh skin, the forearm stepping out around the belly, the female arm set (15 px).

### What the worker writes

1. `tools/art/lifter_fixes.mjs`, added (nothing existing changed):
   - `SOURCES = { today: { src: 'docs/moodboard/body-comp/grid/today/body.png', out: 'assets/body/parts' }, new: { src: 'assets/body/lifter/body.png', out: 'assets/body/parts-new', palette: 'assets/body/lifter/palette.png' } }`
   - `RULES_NEW` (decision 4, plus `w0Rows: [39, 43]`, `hemClamp: [4, 16]`, `hemRowsPerPx: 2`, `raiseDeg: 90`, `raiseMargin: 48`).
   - `BODIES_NEW`: one entry per body, `{ relabel: [], split: false, hidden: false, hem: null, notes: '' }`. Set `split: true, hidden: true` only for `M04` and `F44`.
2. `tools/art/lifter_fix.mjs`, changed:
   - `--src new` picks `SRC`, `OUT` and `BODIES_NEW` from `SOURCES`. Default `today`: same behaviour as now.
   - In the new source only: the hand corner rule (decision 3) in `label()`; P4 counts the head as MUST.
   - A new stage `--hidden` (only with `--src new`; `--rules` with `--src new` is refused with a message). Write it as its own function beside `rulesStage`; do not edit `rulesStage`. Reuse `seamsFrom`, `raiseLeft`, `raisedPicture`, `openCount`, `layout`, `write`, `roundTrip`, `rectChecks`. It does, per body:
     a. keeps every shown pixel of the 19 split parts as it is;
     b. hem: `d` = hem edge in the last shorts row minus the thigh's outer skin column in rows 86-87 (left side; the right is the mirror). If `d` > 0, the flare of rule H as **hidden** shorts pixels (colour: the shorts' own edge pixel of the row). Only pixels covered by an arm pixel at rest; the others are counted (`hemOpenPx`) and not drawn. `hem: n` in the entry overrides `d`;
     c. seams: `seamsFrom(P, all parts but head, JOINTS, true, true)` (S1, S2, S3 and the closing ink on every open side), head seams as in the split;
     d. pivots: `wTop`, arm top row and the shoulder pivot row by decision 4. Shoulder pivot x = the middle between the arm's outer ink column and its inner closing column (own ink or hidden ink) in the pivot row. Elbow, wrist, leg pivots as in the split;
     e. caps `capL`, `capR` (hidden, parent torso, drawn between head and upper arm) from `raiseLeft` with the arm = shown plus hidden pixels of `upperL`, `foreL`, `handL` (where both exist the shown pixel wins);
     f. the raised picture (both arms 90 degrees, with caps) for the check and the page. The margin `M` in `raiseLeft` and in the raise check becomes `RULES_NEW.raiseMargin`.
   - `--all` prints the checks of all 50 as a forecast (nothing of the unsplit bodies is written).
3. Output, all in **`assets/body/parts-new/`** (new folder, not shipped: `pubspec.yaml` lists only `assets/body/lifter/`): `parts.png`, `parts.json` (same shape as today's; per body also `hidden: { wTop, armTop, pivotRow, hem, hemOpenPx }`; no `straight` boxes), `checks_parts.json`, `checks_hidden.json`.
4. The page `docs/moodboard/body-comp/new-parts.html`: copy `arms-view.html` and change what it reads. Marks file `docs/moodboard/body-comp/new-parts-marks.json` (start as `{}`; the tool never writes it; same localStorage and "copy as JSON" as `arms-view.html`).

Commands:
- `node tools/art/lifter_fix.mjs --src new --split --hidden` (the 2 trial bodies are written)
- `node tools/art/lifter_fix.mjs --src new --split --hidden --all` (also the forecast for all 50)

### Checks (printed per body; exit code 1 when a MUST fails)

- N-1 MUST rest: the shown pixels of the parts in z order equal the body's cell of `assets/body/lifter/body.png`, 0 px differ, in memory and from the written files. A second run writes the same bytes.
- N-2 MUST split: P2 (every pixel has one part, no part empty), P3 (each part one piece), P4 (closed outline with its hidden pixels, **head included**), P5 (pivots inside their parts), P6 (json and png agree).
- N-3 MUST symmetry: every left part against its mirrored right part, and torso, shorts, head against their own mirror: 0 px off in shape. Caps: 0 px off in shape and colour.
- N-4 MUST hand corner: the hand's last row is ink only; the hand's innermost skin column in row 84 is smaller than in row 83 (right side: the mirror).
- N-5 MUST hem: shown plus hidden shorts pixels in the last shorts row reach the thigh's outer skin column of rows 86-87, both sides; `hemOpenPx` is 0; thigh pixels 0 changed.
- N-6 MUST raise 90: no skin or cloth pixel touches empty space (rows 34-90); no closed-in empty pocket; the cap touches no head pixel; the raised arm does not rise above the arm's top row at rest.
- N-7 MUST nothing else moved: `git status` shows no change in `lib/`, `test/`, `assets/body/lifter/`, `assets/outfits/`. Every file in `assets/body/parts/` has the same SHA-256 before and after (take the hashes first; also run `node tools/art/lifter_fix.mjs --split --rules` once and compare again: today's path still writes the same bytes).
- N-8 REPORT (the owner's old taste rules, measured, nothing acted on): arm widths top / elbow / wrist / hand; px the hand is wider than the wrist; px the outer edge steps out below the elbow; rows with a gap and the widest gap; rows with a 1 px gap; one-row ticks; px the thigh is wider than the hem.
- `flutter analyze lib test`: no issues. No flutter test.

Expected for the trial (from the measuring; a different number means look, not tune):
- `M04`: wTop 19, pivot row 44, hem 0, gap rows 39, widest gap 10. Shown px: head 717, torso 1531, shorts 702, upper 495, fore 267, hand 145, thigh 242, shin 247, shoe 442.
- `F44`: wTop 15, pivot row 42, hem 5 px over 10 rows (25 hidden px a side), `hemOpenPx` 0. Shown px: head 593, torso 1837, shorts 888, upper 394, fore 216, hand about 124, thigh about 365, shin 391, shoe 670 (hand and thigh with the hand corner rule: 3 skin px move from hand to thigh, ink next to them may follow).

### Rules for the worker

- A MUST that fails on a trial body: first ask whether a label is wrong (then a `relabel` box in the body's entry, with a line in `notes`). If it is not a label: **stop and report it. Do not change a rule number, do not tune.**
- Never change a shown pixel. Never write into `assets/body/parts/`, `assets/body/lifter/`, `assets/outfits/`.
- A thing seen that is not in this plan is not changed: one line in `open-questions.md` under "NEW bodies" (body, rows, columns, what).

### The page the owner sees

`http://localhost:8139/.claude/worktrees/agent-aba9a25e1d68018a5/docs/moodboard/body-comp/new-parts.html?batch=trial`

Per body one row, 6x, light skin, no hair, no outfit:
1. NEW at rest (from `assets/body/lifter/body.png`);
2. the parts put together, with "0 px differ" (a switch shows differing pixels in red);
3. the parts pulled apart: hidden pixels in pink, pivots as dots, the caps beside the shoulders;
4. both arms raised 90 degrees, with caps;
5. the numbers: wTop, pivot row, hem px, the N-8 report, and the check lines, failed ones in red.
PASS / FAIL and a note per body, kept in `new-parts-marks.json` and localStorage, never lost on a rebuild. A PASS with a note is still a wish: the worker copies it into `open-questions.md`.

### What N1.0 delivers, then STOP

- The two tools files, the four output files, the page, the marks file.
- A report of at most 15 lines: the check lines of `M04` and `F44`; relabel boxes used; the forecast for all 50 as counts (how many pass each MUST, which bodies fail which); what went into `open-questions.md`; the page address. At most 2 small screenshots; read the page as text where that is enough.
- **STOP. The owner looks at the page.** The owner is asked one thing: are the cuts, the pivots, the cap and the hidden hem right for a moving arm? No further body is done before the owner's go.

## N1.1 to N1.10: the other 48 bodies, 5 per batch, a stop after each

Only after the owner's go on the trial. If the owner changed a rule at the trial, the plan gets the change first.

| Batch | Bodies |
|---|---|
| N1.1 | `M00 M10 M20 M30 M40` |
| N1.2 | `F00 F10 F20 F30 F40` |
| N1.3 | `M01 M11 M21 M31 M41` |
| N1.4 | `F01 F11 F21 F31 F41` |
| N1.5 | `M02 M12 M22 M32 M42` |
| N1.6 | `F02 F12 F22 F32 F42` |
| N1.7 | `M03 M13 M23 M33 M43` |
| N1.8 | `F03 F13 F23 F33 F43` |
| N1.9 | `M14 M24 M34 M44 F04` |
| N1.10 | `F14 F24 F34` and the wrap-up |

Per body: run the tool, read the check lines, look at the page (`?batch=N1.3`), fix labels with `relabel` only, set `split: true, hidden: true`. Each batch delivers the rebuilt files and a report of at most 15 lines, then stops for the owner. A rule changed later re-runs every done body; the page marks them "changed since you marked it".

Known from the forecast, to watch: raise 90 on `M03 M12 M20 M42 M44 F12 F33 F42 F43` (pixels touching empty space); `M34 M43 M44` (arm 3-6 px from the cell's left edge: the raised arm leaves the cell); the closed ends of the waist gap on the V bodies (`M02 M03 M04 M12 M13 M14 M23 M24 M34` and the thin females); the 1 px gap rows of `M33 F03 F04`; `F41` (the widest hem flare, 6 px over 12 rows).

**The check that proves N1 is done:** `node tools/art/lifter_fix.mjs --src new --split --hidden` ends with 50 of 50 `split: true, hidden: true`, N-1 to N-7 pass for all 50, `flutter analyze lib test` has no issues.

## Owner's answers applied (2026-12-05), measured in N1.0

- Hand wider than the wrist and the forearm stepping out around the belly: the NEW pixels are kept (N-8 only reports them).
- Hem: the shorts' hem is at least as wide as the thigh at rest too. The flare is part of the shorts part: pixels with nothing in front of them at rest are shown (alpha 255, they change the rest picture), pixels behind an arm are hidden. N-1 now says: 0 px differ from the NEW picture except flare pixels. Trial result: on F44 all 50 flare px (25 a side) lie behind the hand, so the rest picture is unchanged (0 px); the shorts part carries the hem. Forecast: 0 of the 23 bodies show a flare px at rest.
- Bigger frame: the body keeps its size on screen; the frame around it grows (as the press frames do: `assets/body/anim/press/press.json` has cell 160 x 144, origin 28 / 16). Measured on all 50: an arm raised 90 degrees leaves the 104 x 128 cell by 13 px (M00, thin) up to 29 px (M44, widest) at the side; a straight-up arm reaches row -7 at most (above the cell). **Chosen margin: 32 px left, 32 px right, 16 px top, 0 bottom, so the frame is 168 x 144 with the body's origin at (32, 16).** 32 is 29 rounded up to 4 px; an overhead press has its upper arm out to the side at most as far as the 90 degree raise and the hands over the head, so the side number is the 90 degree one; 16 on top is the press frame's own top margin and covers the 7 px of the tallest straight-up arm. The test picture of N-6 keeps 48 px (more than needed) so a touching pixel is never hidden by the frame. The numbers are `RULES_NEW.frameMargin` and `parts.json` -> `frame`.
- Today's parts (`assets/body/parts/`) and the pages `parts-view.html`, `arms-view.html` are kept. N-7 checked: all 9 files byte for byte the same after `--split --rules`.

## Risks

- **The cap and pivot on wide arms** (16-19 px, 11 male bodies) were only tested roughly. If raise 90 fails for a whole arm width, the pivot rule needs the owner, not tuning.
- **Raise 90 turns pixels by a right angle, so it is exact.** Flex and press need other angles; turned pixel art gets jagged. N1 does not answer whether rule-turned parts look good enough. That is step N2.
- **The cell is too small for raised arms** on the widest bodies and for hands above the head. The app's canvas for moving bodies is a later decision (it is in `open-questions.md`).
- **One torso column is lost under each arm** (the generator lets the arm cover the torso by 1 px on most bodies). The torso under a lifted arm is 1 px narrower a side than the generator's torso. Closing ink hides it. If it shows, the parts can later be taken straight from `tools/art/lifter_bodies.mjs`, which knows them.
- **The parts go stale** if someone runs the generator again with other data. N-1 fails then, by design.
- The outfit layers are whole pictures. They do not move with the arm yet (step N4).

## What changes in the later steps

- Old Step 2 (odd spots of today's bodies) and old Step 3 (new heads, neck fix) **go**: the NEW heads belong to the NEW bodies, they are closed and symmetric.
- Old Step 4 (rebuild hair, beards, outfits for a changed outline) **goes** for the rest pose: the rest picture does not change. What stays of it is cutting the outfit layers into the same parts.

Later steps, one line each:
- N2: arm poses on the 2 trial bodies: flex and overhead press as key frames from the parts (elbow joint, turned parts cleaned by rule, canvas size). Preview page, stop.
- N3: the two arm poses on all 50, batches of 5, a stop after each.
- N4: outfit tops and shoes cut into the same parts, so sleeves move with the arm. Hair and beards stay whole.
- N4 also: the outfit layers' bottoms (shorts, `outfit_*_bottom.png`) must follow the hem fix: each body whose hem is flared (23 bodies, `hem` in `checks_hidden.json`) gets the same hem pixels, hidden, in its bottom layer.
- N5: the app: part atlases and pose data as Flutter assets plus the Dart code that draws them, tests, check on the phone (both flows).
- Later: leg poses (squat, walk), then more animations.

## Hip line replaces the hidden hem flare (owner, after N1.1)

The thigh is wider than the shorts hem on 23 bodies (all F, M11, M41). The "hidden hem flare" (clamp(2 x d, 4, 16) rows) is replaced by a hip line: the shorts' outer side widens smoothly (straight, one px step every few rows, mirrored, with its outline ink) from the waist side edge to the thigh edge over clamp(3 x d, 10, 16) rows, ending on the last shorts row (`RULES_NEW.hipClamp / hipRowsPerPx`, switched on per body with `hip: true` in `BODIES_NEW`). Pixels in front of nothing show at rest (N-1 allows exactly these); pixels behind the hanging arm stay hidden in the shorts part and show when the arm lifts. Trial: F40 and F41 only; the other bodies (F00-F30, F44, M11 shown) keep the old flare until the owner approves the trial. Measured on F40/F41: the hanging arm (forearm and hand, x 19-30) covers the whole hip at rest, so 0 px change at rest.

Waist line (owner): F02 F03 F04 F12 have `waist: 'rest'`: the side edge of the shirt and shorts widens smoothly (F02: 1 px per 3.5 rows from row 50; the others 1 px per 2.5 rows) and this changes the rest picture. In the outfit step (N4) the tops and shorts of these 4 bodies must follow the new line.
