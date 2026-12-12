# MOVES plan: arm-only moves from the NEW parts (Step N2)

Date: 5 Dec 2026. Plan only, nothing built. One step at a time: **only N2 is planned**, later steps are one line each.
It follows `docs/moodboard/body-comp/NEW-PLAN.md` (N1, the parts) and reuses the press prototype (`press.mjs`, `WONKY.md`, `APP-PLAN.md`, D225).

Work only in this worktree. No Python, node only. Commit only when the owner asks. The worker starts no other agents.
Questions go in `docs/moodboard/body-comp/open-questions.md` under "Moves (N2)", never in chat.

All numbers are index px of the 104 x 128 body cell (2 per art px). `M04` = male, fat 0, muscle 4. Left arm = screen left; the right arm is the mirror (x -> 103 - x).

## 1. What was measured for this plan (parts.json of all 50, scratch scripts, nothing written)

1. Arm lengths: shoulder pivot row 39-44, elbow row 59, wrist row 76, hand ends at row 85 on all 50. Upper arm 15-20 px, forearm 17 px, grip point = wrist + 4 (row 80).
   `M04`: shoulder (17, 44), upper 15, arm top width `wTop` 19. `F44`: shoulder (18, 42), upper 17, `wTop` 15.
2. **The arm is too short to lock a bar out above the head.** Straight up, the grip reaches row -2 (thin bodies) to row 8 (`M04 M14 M24 M34 M44`); the head top is row 4 (M) or 6 (F). With the prototype's rule (bar 6 px above the head, wide grip) the arm must stretch 0-13 px; `M04`: 13 px = 36 %. `F44`: 6 px.
3. The arm parts have no ink inside them (`M04`, `F44`: 0 interior ink px). So an arm is its skin pixels plus an outline that can be drawn again after a turn, as the prototype does.
4. Outfits: 0 outfit pixels lie on shown arm pixels (4 outfits, both trial bodies). 30 (`M04`) and 78 (`F44`) outfit-top pixels lie on the shoulder cap and hidden arm pixels: a raised arm's cap is drawn over the outfit's shoulder until N4.
5. The N1 cap is not fully under the arm at rest (5-6 px), so it must not be drawn when the upper arm hangs.
6. Face rows from `cell()` of `tools/art/lifter_looks_draw.mjs` started with `assets/body/lifter/body.png`, `assets/body/index/beard.png`, `assets/body/lifter/palette.png`: chin 34, visor row 18, mouth 25 on the trial bodies. Bar rows as in the prototype: rack 37, chin 28, brow 10.
7. Lateral raise at 84 degrees: the hand reaches x -7 to -23 (`M44`), a dumbbell head 5 px more: inside the 32 px frame margin. Flex: the fist tip stays at x <= 22, the head starts at x 35: they never meet.
8. The flex in the app today is only a squash of the whole lifter (350 ms, `lifterPose(flex:)` and `LifterFxPainter` in `lib/views/area_life.dart`, bumped by `LifterFx.flex` on a logged set). There is no arm pose yet.
9. Catalog (`assets/exercises/exercises.json`): the standing, both-arms cards are listed in section 2.6.

## 2. Decisions

### 2.1 Four moves, one frame format

Every move is **8 arm frames per body** (f0 = start, f7 = end) and a tick list, the same shape as the press files. So one app player serves all moves (N5).

| move | kind | gear | loop | what it is |
|---|---|---|---|---|
| `press` | turn, hand on a line (IK) | barbell | yes | the prototype's overhead press, redone on the NEW parts |
| `raise` | turn, angles (FK) | 2 dumbbells, seen end-on | yes | lateral raise to just under shoulder height |
| `curl` | fold (no turning) | barbell **or** 2 dumbbells, same frames | yes | biceps curl: the forearm folds toward the viewer |
| `flex` | turn, angles (FK) | none | one shot | double biceps pose |

Loop timing (press, raise, curl), 22 ticks at 10 fps, frame per tick: `0 0 0 0 0 1 2 3 4 5 6 7 7 7 7 6 5 4 3 2 1 0`.
Press keeps its extras: `dip` on ticks 3, 4, 21 and `lag` on tick 11 (as `press.json` today). Raise and curl have no dip and no lag.
Flex, one shot, 14 ticks (1.4 s): `0 2 4 6 7 7 7 7 7 7 5 3 1 0`. On the mockup it loops with 6 rest ticks after it.

### 2.2 The rig: angles per frame

Angles in degrees for the left arm, measured from straight down, positive = outward (90 = level to the side, 180 = straight up, more than 180 = up and leaning in over the shoulder). `U` = upper arm, `F` = forearm (both absolute, not relative). Wrist = 0 on every frame of every move: the hand is rigid with the forearm (the wrist column stays in the table for later moves).

| frame | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| raise U | 0 | 7 | 21 | 38 | 55 | 69 | 79 | 84 |
| raise F | 0 | 6 | 19 | 34 | 49 | 62 | 71 | 76 |
| flex U | 0 | 8 | 24 | 43 | 62 | 78 | 89 | 95 |
| flex F | 0 | 25 | 65 | 105 | 145 | 175 | 195 | 205 |
| curl bend | 0 | 12 | 37 | 68 | 98 | 123 | 141 | 150 |

- **raise**: slow-fast-slow. The forearm stays 8 degrees under the upper arm at the top (a soft elbow).
- **flex**: the forearm leads, so the elbow bends early; end pose: upper arm a little above level, forearm up and leaning in, fist beside the head.
- **curl**: `U` = 0 always (the upper arm is the rest upper arm, pixel for pixel). "bend" is the elbow angle. The forearm is **not turned**: it is drawn `round(17 x |cos(bend)|)` rows long (17 17 14 6 2 9 13 15), hanging under the elbow while bend <= 90, standing on the elbow (flipped top to bottom) after. The hand keeps its full size at the wrist end. The fist travels rows 76 -> 44, steps 0 3 7 9 7 4 2.
- **press**: not angles but the bar row per frame, as in the prototype: `rack, rack>chin 0.22, rack>chin 0.55, chin, brow, brow>lock 0.42, brow>lock 0.75, lock`. The hands stay on one column (the grip); two-bone IK gives `U` and `F` (elbow out); the shoulders rise 2 px near the lockout. The tool prints `U` and `F` per frame.
  Press reach, two variants, both made, the owner picks on the page:
  - **P1 (default): short stretch.** Grip = `floor(wTop / 2) + 3` px outside the shoulder pivot. The arm may stretch by at most 6 px (repeated rows: 3 upper arm, 3 forearm, never more than 2 px a tick, only from brow to lockout). Lockout row = head top - 6, or the highest row the arm reaches. Expected `M04`: grip 12, lockout row about 3; `F44`: grip 10, lockout row 0.
  - **P2: the prototype's rule.** Grip = `min(shoulder x + 12, wTop + 2)`, stretch as much as needed to reach head top - 6 (`M04` 13 px, `F44` 6 px).
  - Bar in front of or behind the head: behind the head and hair on frames where the bar row is at or above the `push` row (`round((brow + lock) / 2)`), in front on the others. It never covers the visor or the mouth (the jump from chin to brow stays one tick).

### 2.3 How a frame is made from the parts

Input: `assets/body/parts-new/parts.png` + `parts.json` (read only; another worker edits them). A body without `rest: true` and `hidden` in parts.json is refused.

1. **Still body** (same for all moves): the parts `thigh, shin, shoe, shorts, torso, head` in z order, each with its hidden pixels (alpha 128) drawn under its shown pixels. No arm parts, no caps. This is where the closing ink, the hip line and the notch fill of N1 show.
2. **Arm at rest**: the shown pixels of `upper + fore + hand` of one side. Frame 0 of raise, curl and flex is exactly this: no turning, no new outline.
3. **Turn moves (press, raise, flex), frames 1-7.** Copy these functions from `press.mjs` into the new tool unchanged (do not import them, do not edit `press.mjs`): `scale2x`, `rotSprite`, `lightMix`, `relight`, `gripOffset`, `rotPart`, and for the press `ik`, `band`, `shrug`, `cruise`, `clampLen`, `upperLen`, `lengthTable`, plus the clean-up block of `poseAt` (F7, W7, the outline, the boxed-in pixel rule).
   - The arm's skin = the rest arm minus its outline ink (ink pixels with a 4-neighbour outside the arm). Interior ink is expected to be 0; if a body has some, keep it and report it.
   - Two pieces, cut as the prototype's `part()` does, with `hw = floor(wTop / 2)`: **upper** = rows arm top .. elbow + hw, pivot = the shoulder pivot; **fore + hand** = rows elbow - hw .. 85, pivot = the elbow pivot, grip point = the middle of row 80. The overlap of `hw` rows on both sides of the elbow is what keeps the bent elbow closed. Stretch (press only) repeats rows between the pivots, as `part()` does.
   - Turn each piece with RotSprite on the index codes (Scale2x three times, nearest-neighbour turn, sample back): no blending, no new colours. Flip rule: upper as cut; fore + hand always flipped top to bottom in press and flex (it points up), as cut in raise. The light slides with `lightMix` / `relight` in quarter steps, never a sudden swap.
   - FK moves: the elbow = shoulder + upper length turned by `U` (rounded once), the forearm hangs from it at `F`. Press: as `poseAt` (the grip point lands on the hand).
   - Shoulder cap: the skin pixels of N1's `capL` / `capR`, not turned, drawn first, **only on frames with U >= 20**.
   - Draw order inside the arms layer: caps, upper arms, forearms + hands. Then the clean-up, then a fresh 1 px ink outline round the whole moved arm (it also lies over the torso where the arm crosses it), and the forearm's contour across the upper arm when the bend is 90 degrees or more (`SEAM`).
4. **Fold move (curl), frames 1-7.** No RotSprite. Upper arm = the N1 part as it is (shown + hidden pixels). Forearm = the N1 `fore` part (shown + hidden): keep its top 3 rows and everything from the wrist row down; resample the rows between to the frame's length (drop rows evenly). Hand = the N1 `hand` part (shown + hidden) at the wrist end. Bend > 90: forearm and hand are flipped top to bottom and stand on the elbow row. Draw order: upper, forearm, hand. Then: every non-ink arm pixel that would touch empty space gets ink on that neighbour.
5. **Whole picture, back to front**: hair-back layer, gear if behind, still body, outfit bottom / shoes / top, beard, hair, arms layer, gear if in front. The arms are always in front of the hair, as in the app's press today.

### 2.4 The gear: drawn by the app at the hands, never in the frames

As the press bar today. Each move's JSON gives the hand per frame; the gear is plain rectangles in the colours `BAR` and `PLATE` of `press.mjs`. One small shared module draws it for the page (`moves_gear.mjs`); N5 ports it to Dart.

| gear | shape | where | used by |
|---|---|---|---|
| `bar` | the app's short bar (D225): collar 8 px from the hand, the big plate only, bar end 22 px from the hand, 6 rows thick | press: behind the arms layer (as today). Curl: in front of the arms layer, but not drawn in the columns of the two fists (`hx - hw .. hx + hw`), so the fists hold it | press, curl |
| `dumbbell side-on` | two heads, each 6 wide x 10 high with an ink edge, directly left and right of the fist, centred on the grip row; the handle is hidden by the fist | in front of the arms layer | curl |
| `dumbbell end-on` | one 10 x 10 head with the corners cut 2 px, centred on the grip point | in front of the fist | raise |

Flex has no gear.

### 2.5 Files

| file | what |
|---|---|
| `tools/art/lifter_moves.mjs` (new) | the tool: `node tools/art/lifter_moves.mjs` (the bodies with `trial: true`), `--all` later. Reads the parts, builds the frames, runs the checks, writes the output. Exit 1 when a MUST fails. |
| `tools/art/lifter_moves_data.mjs` (new) | data only: `MOVES` (the tables of 2.1, 2.2, kind, gear, flip flags, `cards` of 2.6), `PRESS_VARIANTS` (P1, P2), `BODIES_MOVES` (`{ trial: true }` for `M04`, `F44`; notes). |
| `docs/moodboard/lifter-anim/moves_gear.mjs` (new) | `drawGear(put, gear, hands, frame)`: the three gears of 2.4. Used by the page and by the tool's strip pictures. |
| `docs/moodboard/lifter-anim/moves/` (new, output, not shipped) | `still.png` (520 x 1280, 5 x 10 cells of 104 x 128; only the trial cells are filled); per move a folder `press/`, `press_p2/`, `raise/`, `curl/`, `flex/` with `arms_0.png .. arms_7.png` (840 x 1440, 5 x 10 cells of 168 x 144, the body cell at x 32, y 16; groups 0 and 1 only; code to RGBA `(group, column, 0, 255)`) and `<move>.json`; `checks_moves.json`. |
| `docs/moodboard/lifter-anim/moves.html` (new) | the page (below). |
| `docs/moodboard/lifter-anim/moves-marks.json` (new, `{}`) | the owner's marks. The tool never writes it. |

`<move>.json`: `{ move, kind, fps: 10, cell: [168, 144], origin: [32, 16], loop, ticks: [{ f, dip?, lag? }], gear: [...], gearFront, bodies: { M04: { hx: [8], hy: [8], hw, behind: [8], left, U: [8], F: [8], stretch } } }`. `hx`, `hy` = the left hand's grip point per frame in body-cell px (negative = outside the cell; the right hand is `103 - hx`, same `hy`); `hw` = half the fist's width; `left` = the leftmost arm pixel.

Nothing else is written. Not touched: `lib/`, `test/`, `assets/` (all of it), `pubspec.yaml`, `tools/art/lifter_fix.mjs`, `tools/art/lifter_fixes.mjs`, `docs/moodboard/body-comp/new-parts.html`, and the prototype files `press.mjs`, `check.mjs`, `make.mjs`, `index.html`, `looks.mjs`. No `dart format`.

### 2.6 Which cards each move would play on later (N5; nothing changes in the app in N2)

Only cards whose default is standing, both arms together, with this gear, like the owner chose for the press. Exact catalog ids:

| move | gear | plays on | close, not added unless the owner says so (asked in open-questions.md) |
|---|---|---|---|
| press | bar | `Standing_Military_Press` (today, D225) | `Barbell_Push_Press` (owner said no in D225); with dumbbells: `Standing_Dumbbell_Press` |
| curl | bar | `Barbell_Curl` | `Reverse_Barbell_Curl`, `EZ-Bar_Curl`, `Close-Grip_Standing_Barbell_Curl`, `Wide-Grip_Standing_Barbell_Curl` |
| curl | dumbbells | `Dumbbell_Bicep_Curl` | `Hammer_Curls`, `Standing_Dumbbell_Reverse_Curl` |
| raise | dumbbells | `Side_Lateral_Raise` | none (the others are seated, one-arm, alternating, cable, band, machine, lying or incline) |
| flex | none | no card: on a logged set, with today's squash (`LifterFx.flex`) | |

Never: seated, incline, preacher, alternating, one-arm, cable, band, machine and kettlebell cards.

## 3. Step N2: the trial on `M04` and `F44`. Then STOP.

### 3.1 What the worker does, in order

1. Read `press.mjs` (rig, `poseAt`, clean-up), `WONKY.md`, `tools/art/lifter_press.mjs` (how frames are written and read back) and `docs/moodboard/body-comp/new-parts.html` (how parts.png and the palette are read on a page).
2. Write `lifter_moves_data.mjs` and `moves_gear.mjs` (2.1, 2.2, 2.4, 2.6).
3. Write `lifter_moves.mjs`: still body, rest arm, the fold move (curl) first, because it has no turning. Run the checks on curl.
4. Add the FK turn moves (raise, then flex). Run the checks.
5. Add the press (P1, then P2). Run the checks.
6. Write the page. Open it, read it as text where that is enough; at most 3 small screenshots.
7. Report and STOP.

### 3.2 Checks (printed per move and body, kept in `checks_moves.json`)

- V-1 MUST rest: still body + rest arms = the body's cell of `assets/body/lifter/body.png`, 0 px differ (N1's hip-line pixels are the only allowed difference). Frame 0 of raise, curl and flex is this picture.
- V-2 MUST no holes: in every frame (still + arms, no gear) no skin or cloth pixel touches empty space, and no closed-in empty pocket of 3 px or less exists. Bigger pockets are listed (the gap beside the waist is one at rest).
- V-3 MUST no stray pixels: each arm is one connected piece, joined to the body at the shoulder; no piece of 6 px or less; no boxed-in single pixel.
- V-4 MUST symmetric: the hands: `hy` left = right, `hx` mirrored exactly, every frame. The arms layer against its own mirror, in shape: 0 px for curl, at most 2 px a frame for the turn moves (the number is printed).
- V-5 MUST steady: from one frame to the next the arm's pixel count changes by at most 12 % (press: except the chin-to-brow frame); the hand's path never stops or turns back between f0 and f7; the upper arm's drawn length changes by at most 2 px a frame (press), 0 (raise, flex, curl).
- V-6 MUST colours and frame: the arms layer holds only groups 0 and 1 and only palette columns the rest arm already has; every pixel lies inside the 168 x 144 cell; the files read back equal to what was computed; a second run writes the same bytes.
- V-7 MUST curl is exact: the upper arm's pixels in every curl frame equal the rest upper arm.
- V-8 MUST nothing else moved: `git status` shows no change outside the files of 2.5; the SHA-256 of every file in `assets/body/parts-new/` is the same before and after the tool runs.
- V-9 REPORT layers: per outfit (4) and frame: still-body pixels that were under the arm at rest, are seen now and are not covered by the outfit layers; cap pixels drawn over outfit pixels; arm pixels drawn over hair (afro, long, pigtails).
- V-10 REPORT numbers: per frame `U`, `F`, hand position; press: grip, stretch, lockout row for P1 and P2; the leftmost arm pixel; the total size of each move's folder in KB.
- `flutter analyze lib test`: no issues (nothing in `lib/` changed). No flutter test.

Forecast, not written: run the checks with `--all --dry` over the 50 bodies and report counts only (how many pass each MUST per move).

### 3.3 Rules for the worker

- A MUST that fails: look for a mistake in the tool first. If the tool does what this plan says and it still fails: **stop and report it. Do not change an angle, a rule number or a threshold, do not tune.**
- Never change a shown pixel of the parts. Never write into `assets/`.
- A thing seen that is not in this plan is not changed: one line in `open-questions.md` under "Moves (N2)".

### 3.4 The page the owner sees

`http://localhost:8139/.claude/worktrees/agent-aba9a25e1d68018a5/docs/moodboard/lifter-anim/moves.html`

- One block per move, in the order curl, raise, flex, press. In each block `M04` and `F44` side by side, **playing** at 4x (a zoom switch: 3x, 4x, 6x), with play / pause, one tick back, one tick forward, and the tick's label (frame number, `U`, `F`, hand row).
- Under each: the 8 frames as a strip at 2x, frame number under each.
- One looks picker for the whole page: skin (the 5), hair style and colour, beard, outfit (none + the 4). The hair, beard and outfit layers are read from `assets/body/lifter/` (the shipped atlases and `palette.png`), so the page shows whether they still fit. Default: light skin, crop hair, no beard, no outfit.
- Curl: a gear switch (bar, dumbbells, none). Press: a switch P1 / P2. Raise: dumbbells on / off.
- A switch "show rest": the NEW rest picture next to frame 0, with "0 px differ".
- Per move and body: the check lines, failed ones in red; PASS / FAIL and a note, kept in `moves-marks.json` and localStorage, never lost on a rebuild. A PASS with a note is still a wish: the worker copies it into `open-questions.md`.

### 3.5 What N2 delivers, then STOP

- The files of 2.5 and the page.
- A report of at most 15 lines: the check lines of the 4 moves (press twice) on `M04` and `F44`; the forecast counts for the 50; what went into `open-questions.md`; the page address.
- **STOP. The owner looks at the page** and answers the questions under "Moves (N2)". No other body, no app code, no asset in `assets/` before the owner's go.

## 4. Risks

- **Turned pixel art gets jagged.** RotSprite on a 15-21 px wide arm at 20-200 degrees leaves ragged edges; the clean-up helps but the raise and the flex may still look rough beside the hand-clean rest arm. This is the main thing the trial answers. The curl has no turning, so it is the safe one.
- **The press on short, wide arms** (`M04`): P1 ends with the bar at the top of the head (behind it), P2 stretches the arm by a third. Neither may look right; the owner picks or asks for a third way.
- **The curl's middle frames** (forearm 2-6 rows long) can read as a stump for one tick. If so: skip a frame in the timing, not a new rule.
- **The cap** was made for a 90 degree raise. At 20-60 degrees it may stick out or leave a notch. V-2 and V-3 will say; it is reported, not tuned.
- **Outfits**: the cap is drawn over the outfit's shoulder (30-78 px), and torso pixels that were under the arm may show body colour beside outfit colour. Counted in V-9, fixed in N4.
- **The parts may change** while the other worker fixes waists (`F02 F03 F04 F12`): the tool reads them fresh on every run; the trial bodies are not among them.

## 5. Later steps (one line each)

- N3: the approved moves on all 50 bodies, batches of 5, a stop after each; the frames move to `assets/body/anim/<move>/`.
- N4: outfit tops and shoes cut into the same parts so sleeves move with the arm; outfit bottoms get the hip line.
- N5: the app: `lifter_anim.dart` plays any move (one reader, three gear painters), `lifterMoveCards` gets the ids of 2.6, the flex pose on a logged set, tests, phone check (both flows), decision rows.
- N6: legs (parts are there): squat, then walk.
- N7: more arm moves on the same rig: alternating and one-arm versions, front raise, upright row, shrug.

## Owner decision, 2026-12-05
Flex is skipped for now: turning parts cannot show the arm twist of a double biceps. Later step (after N5): a hand-drawn peak pose for the extreme bodies, in-betweens made from the parts. Until then the app keeps its squash flex. N2 continues with press, curl and lateral raise only.
