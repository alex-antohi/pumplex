# Overhead press in the app: plan

Date: 5 Dec 2026. Status: plan only, nothing built. `docs/decisions.md` wins over this file.
Owner's request: when the exercise card is on an overhead press, the lifter does the press. A prototype; later one per move.

## 1. What was measured first (facts the plan stands on)

Run in a scratch script on today's `press.mjs`, all 50 bodies, no project file changed.

| fact | number | what it means |
|---|---|---|
| Outfit pixels on the moving arms | 0, in all 4 outfits and 50 bodies | The arm frames do not depend on the outfit. |
| Arm frames with an outfit vs without | identical (0 of 2,000 differ) | One set of arm frames serves every outfit. |
| Body without arms + the app's outfit layers on top | equals the prototype's body with outfit (0 px differ) | The outfit layers stay as they are. |
| Different arm drawings per body in one rep | 8 (plus the dip and the plate lag, which move no arm pixel) | 8 frames per body. |
| Ticks in one rep | **22** at 10 fps (2.2 s), not 19 | `WONKY.md` W3 raised it; `ADVICE.md` still says 19. The app reads the timing from the tool's file. |
| Arms reach outside the 104 x 128 body cell | 24 px left and right, 12 px above | Fits a cell of 160 x 144 (the hair layers already have the same 16 rows on top). |
| Prototype bar | 41 px left of the cell, 186 px wide (93 art px) | At the workout's lifter size that is 279 dp of a 360 dp screen, and the left plates are off the screen. The app needs a shorter bar and a small step to the right. |
| `assets/body/index/body.png` vs `assets/body/lifter/body.png` below the shoulders | 6 px differ in all 50 cells | The tool takes the rig from the first and the pixels from the second (the one the app ships). |

## 2. Decisions

### 2.1 How the frames reach the app: (a), made smaller

Precomputed index-colour sheets, coloured by the existing palette path (`PaletteAtlas`, `shaders/palette.frag`). No shader change, no palette change.

New folder `assets/body/anim/press/` (one folder per move later), 10 files:

| file | size | what |
|---|---|---|
| `still.png` | 520 x 1280, 5 x 10 cells of 104 x 128 | The bald body with both arms lifted off and the new ink edge. Replaces `body.png` while pressing. |
| `arms_0.png` .. `arms_7.png` | 800 x 1440, 5 x 10 cells of 160 x 144 | Both arms in one pose. Groups 0 (ink) and 1 (skin) only. The body cell sits at x 28, y 16 inside each cell. |
| `press.json` | small | Timing and, per body, where the hands are. See step 1. |

- Hair, beard, hair-back and the three outfit layers are not touched: 5 skins, 10 hair colours, 9 styles, beards and 4 outfits all work with no extra file.
- The bar is **not** in the sheets. The app draws it at the hand positions from `press.json` (the "hand sockets" of `animation-pipeline.md` 2b). So a dumbbell or kettlebell later is a new small drawing, not new body frames, and the bar can go behind the hair at the lockout.
- Rejected: one sheet per outfit (not needed, see section 1); new palette columns for the bar (changes `palette.png` for everything); doing the rig in Dart at run time (a 35 KB port with RotSprite, too risky for a prototype).
- Size target: all 10 files under 300 KB together. The tool prints the total and fails above 400 KB.
- Art check: add the 9 PNGs to `tools/app/art_base_sizes.json` by hand as art sizes, like the other lifter files: `still.png` `[260,640]`, `arms_N.png` `[400,720]`.
- `pubspec.yaml`: one new line, `- assets/body/anim/press/`.

### 2.2 Which cards count as "overhead press"

A card plays the press when its exercise has pattern `vpush` **and** the move word `press` (`chalkMoveWords['press']` on the base name, else the name), **and** its base name is not `Landmine Press`.
Today that is 26 exercises: Shoulder Press (20: barbell, dumbbell, kettlebell, cable, band, machine, Smith, seated, one-arm, alternating, neutral grip), Push Press (4), Arnold Press (2).

**Changed by the owner (5 Dec 2026):** only the Barbell Shoulder Press plays the press (lifterMoveCards in chalk.dart, D207). The other 25 stand still.
Not counted: Landmine Press, Bench / Chest / Floor Press, Leg Press, JM, Tate, Cuban, Pallof Press. A forged move follows the same rule.
Known gap of the prototype: every one of them shows the standing barbell rep, also the seated and the dumbbell ones.

### 2.3 How the app plays it

- **When:** while the current workout card is a press card. It loops (each rep starts with a 0.5 s hold at the rack). Any other card, the ADD EXERCISE card, the picking screen, the frozen intro, the minimised workout tile, the lifter profile and every setup screen: the normal lifter.
- **Timing:** from `press.json`: 22 ticks, 100 ms each, a `Timer` like the breath (no frames are scheduled between ticks).
- **With the other motions:** the breath pauses while pressing. The flex on a logged set and the bounce on a look change still play on top (they scale the whole lifter, bar included). The jump only happens in the area screen, where no press plays.
- **The dip** (3 ticks): the whole lifter gets half an art pixel shorter, feet fixed, the same trick as the breath. No extra frame.
- **Size and place:** the same pixel size as the standing lifter, feet on the same spot, frames drawn in register with the body cell. The height slider (D64) cuts or repeats the same pixel rows in `still.png` and in the arm frames, so they stay joined. While pressing the lifter stands a few art pixels to the right, just enough that the bar's left end is inside the lifter's box (7 art px for the default body, up to 16 for the widest).
- **The bar in the app:** the prototype's bar, shortened: collar 8 px from the hand (was 14), the big plate only, bar end 22 px from the hand (was 36). Colours as in `press.mjs`.
- **Fallback:** the 9 pictures and the JSON are loaded before the first press frame shows. If any is missing or fails, the lifter stays as it is today. No error on screen.
- **Animations off** (`LifeFx.on` is false: the phone's "remove animations", or tests): no press, the lifter stands still as today.

### 2.4 The tool

`tools/art/lifter_press.mjs`, run from the repo root with `node tools/art/lifter_press.mjs`. No packages.
It imports the rig from `docs/moodboard/lifter-anim/press.mjs` **unchanged** (so `check.mjs` keeps guarding the same code), starts it from today's source atlas `assets/body/index/` as `make.mjs` does, and writes the 10 files. Moving the rig into `tools/art/` is a later step.

### 2.5 Proposed decision row (the worker adds it in step 1; next free number is D207)

`| D207 | The lifter does the move of the current card: first the overhead press, a prototype. (1) Which cards: pattern vpush with the move word PRESS, not Landmine Press (lifterMoveOf). (2) Art: assets/body/anim/press/, made by tools/art/lifter_press.mjs from the rig of docs/moodboard/lifter-anim/press.mjs: the body without arms and 8 arm poses per body in index colours, coloured by the palette shader; hair, beard and outfit layers are unchanged, so every look works. (3) The bar is drawn by the app at the hands (press.json), shorter than on the mockup page, and the lifter steps right so it stays in view. (4) It loops while the card shows: 22 ticks at 10 fps; the breath pauses, the flex still plays. (5) Not in the minimised tile, the profile or setup; not with animations off; missing files: the standing lifter. |`

## 3. Steps

### Step 1 (one worker): the press plays on the press card

**A. Tool: `tools/art/lifter_press.mjs` (new)**

1. `init()` with `assets/body/index/{body,beard,palette}.png`, as `make.mjs` does. For every cell `[c, r]`: `R = rig([c, r])` (no outfit), `T = ticks(R)`.
2. Arm frames: the distinct `P.arms` maps of `T`, in the order they first appear. Fail unless there are exactly 8 for every body. Write each into `arms_N.png` at cell `[c, r]`: frame pixel `(x, y)` goes to cell pixel `(x - OX + 28, y - OY + 16)`; code to RGBA `(group, column, 0, 255)`. Fail if a pixel falls outside the 160 x 144 cell or is not group 0 or 1.
3. `still.png`: start from `assets/body/lifter/body.png`. Where `R.still` differs from the rig's own body code (arm lifted off, or new ink), write the rig's value (empty or ink). Everywhere else keep the shipped pixel. Print how many pixels changed per cell and the count of pixels where the two source atlases disagree below row `R.S` (expected 6 in total); list them in the report.
4. `press.json`:
   - `fps: 10`, `cell: [160, 144]`, `origin: [28, 16]`.
   - `ticks`: 22 entries `{ f, dip?, lag? }`, `f` = arm frame 0..7, from `TIMING`.
   - `bodies`: 50 entries in order `row * 5 + column`: `hands: [xl, xr]` (cell px), `bar: [8 y values]` (cell px, one per arm frame; negative is above the cell), `behind: [8 booleans]` (the prototype's `barBehind` rule), `left`: the leftmost arm pixel (cell px).
5. Checks inside the tool (exit 1 on failure): the files read back equal the rig for every body and frame; the arm frames of each of the 4 outfit rigs (`assets/outfits/<class>.png`) equal the no-outfit ones (so an outfit with sleeves later fails here, not on the phone); total size.
6. `node docs/moodboard/lifter-anim/check.mjs` must still pass (the rig is not edited).

**B. App**

| file | change |
|---|---|
| `pubspec.yaml` | `- assets/body/anim/press/` |
| `lib/game/chalk.dart` | `String? lifterMoveOf(CatalogExercise e)`: `'press'` by the rule of 2.2, else null. |
| `lib/views/area_life.dart` | `LifterFx.move = ValueNotifier<String?>(null)`. `lifterPose` gets `bool dip = false`: `sy *= 1 - 0.5 / rows`. |
| `lib/views/lifter_anim.dart` (new) | `LifterAnim`: loads and keeps `press.json` (static future), gives the tick list and a body's hands, bar rows, `behind`, `left`. `LifterBarPainter`: the bar of 2.3 as plain rectangles (a port of `drawBar`), plates 1 px late on a `lag` tick. A helper that turns a cell row into a screen row for the lifter's height (`heightRows`). |
| `lib/views/sprite.dart` | `CharacterSprite` gets `ValueListenable<String?>? move` (null: never animates). When it turns to `'press'` and `LifeFx.on`: precache `still` + 8 arm cells (`PaletteAtlas(asset, skin: skin, cell: at)`) and the JSON; only when all are there, start the 100 ms timer. While pressing: the body layer uses `still.png`; after the hair layer come the bar (or before the hair-back layer when `behind`) and the arm frame, key `ValueKey('lifter-press-arms')`; breath is 0; the transform adds the step to the right and the dip. `AtlasSprite` gets `artWidth` (default `spriteWidth`) so an 80 art px wide cell draws at the same pixel size; the arm layer uses `top: headroomRows` and the same `rows`. Keep `ValueKey('character-sprite')` on the body layer in both states. Stop and clean up on: move not `'press'`, animations off, look or body cell change (reload for the new cell), dispose. |
| `lib/main.dart` (`_world`) | Pass `move: _scene == Scene.workout && !_lifter && _intro == null ? LifterFx.move : null`. |
| `lib/views/workout.dart` | After `_current` is known in `build`: `final move = e == null ? null : lifterMoveOf(e.exercise);` and, if it differs from `LifterFx.move.value`, set it in a post-frame callback (the pattern of `area_scene.dart` line 157). Set null in `dispose`. |
| `docs/decisions.md` | Row D207 (2.5). |
| `tools/app/art_base_sizes.json` | The 9 PNGs (2.1). |

Rules for the worker: no `dart format` on whole files (the project is hand-formatted). Do not touch `press.mjs`, `palette.frag`, `palette.png` or the files in `assets/body/lifter/`. Do not depend on the body-parts worktree. Do not commit.

**C. Tests**

New `test/lifter_press_test.dart`:
1. `lifterMoveOf` on the real catalogue: `'press'` for Barbell Shoulder Press, Dumbbell Shoulder Press, Seated Barbell Shoulder Press, Barbell Push Press, Dumbbell Arnold Press; null for Landmine Press, Bench Press, Leg Press, a squat, a curl. The count of press cards is the number the test prints (expected 26).
2. Assets: `press.json` has 22 ticks and 50 bodies; `still.png` is 520 x 1280; each `arms_N.png` is 800 x 1440; every arm pixel is group 0 or 1.
3. `CharacterSprite` with `LifeFx.enabled = true` and its own notifier: at `'press'` the key `lifter-press-arms` appears and its frame changes over 100 ms pumps, and comes back to frame 0 after 2.2 s; at null it is gone and `character-sprite` shows `body.png`; at an unknown word (`'curl'`) nothing changes (the fallback); with `LifeFx.enabled = false` nothing plays.
4. Workout (use the helpers of `test/workout_flow_test.dart`): on a press card `LifterFx.move.value == 'press'`; swipe to another card: null; leave the workout: null.

Extend: `test/life_test.dart` (`lifterPose(dip: true)` is shorter with the feet fixed; breath is still 1 px without a press), `test/palette_atlas_test.dart` (one arm cell coloured with a skin row, CPU and shader path the same), `test/area_lifter_test.dart` (the lifter's rect is unchanged when no press plays).

Run only: `flutter test test/lifter_press_test.dart test/life_test.dart test/palette_atlas_test.dart test/area_lifter_test.dart test/app_test.dart`, then `flutter analyze lib test` and `node tools/app/art_check.mjs`. Not the whole suite.

**D. Phone check**

1. `powershell -File tools/phone/check.ps1 -Build -Out docs/moodboard/lifter-anim/phone -Name press`. This installs the test app and re-checks profile -> BODY and the head editor: the standing lifter must look as before (card inside the screen, shadow shows, nothing clipped).
2. Then by adb taps on `com.alex.pumplex` only (never `com.alex.gym_app.anca`, never uninstall, never clear data): open the workout, add "Barbell Shoulder Press" through ADD EXERCISE, stay on its card. Take 8 screenshots about 300 ms apart and a 5 s `screenrecord` into `docs/moodboard/lifter-anim/phone/`. Swipe to another card: one screenshot. Tap the lifter (profile opens): one screenshot of the minimised tile.
3. Read the shots: the arms and the bar are whole (not cut by the screen edge or the scene's top), the hands sit on the bar, hair is in front of the bar only at the lockout, the outfit is unchanged, the standing lifter is back on the other card, the tile shows the standing lifter.
4. Both flows: the press exists only in the workout, so "new character" has nothing new to show; widget tests cover it. For "edit character": change the hair and the outfit class in the profile, go back to the press card, one more screenshot: the press plays in the new look. Note the memory number the script prints, before and on the press card.

**What the owner sees after step 1:** on the phone, in the test app, the lifter presses a barbell over the head again and again while a shoulder press, push press or Arnold press card is in front, and stands as before on every other card. Plus the screenshots and the short video in `docs/moodboard/lifter-anim/phone/`.

### STOP: the owner looks at the phone

Questions for the owner (answers shape step 2):
1. The bar: is the short one-plate bar right, or the mockup's wide two-plate bar with the lifter further right?
2. Loop all the time, or one rep for each logged set and a hold at the rack in between?
3. The step to the right when the press starts: fine, or should the lifter always stand there in the workout?
4. Should machine, cable, band, seated and one-arm presses play it too, or only the standing free-weight ones?
5. Speed: 2.2 s a rep as on the mockup page, or slower?

### Later steps (one line each)

2. Apply the owner's answers (bar size, loop or per set, place, which cards, speed).
3. Polish from the prototype: the strain mouth on the two hard ticks, tall-hair and short-phone checks (signs over the scene).
4. Props by tool at the same hands: dumbbells, kettlebells, a machine handle; seated and one-arm versions if wanted.
5. Move the rig into `tools/art/` as one shared tool with a small file per move; make the next family (raise, shrug) with it.
6. When the split-parts bodies land (the other worktree), run the tool again on them and re-check all 50 bodies.
7. Trim the sheets if the app grows too much (about 0.2 MB per move today), then the full `flutter test` once and a commit when the owner asks.

## Step 1 notes

- Built as planned. Chosen where the plan was open: the step to the right is `ceil((23 - leftHandX) / 2)` art px from the hand x in press.json (7 for the default body); `left` is stored but not used yet. Positions in press.json are index px of the 104 x 128 body cell.
- The tool found 0 px where the two source atlases disagree below the shoulders (the plan expected 6); `still.png` changes 735 to 2016 px per body where the rig lifted the arms off.
- Total size 254 KB. `node tools/app/art_check.mjs` lists 23 `assets/icons/moves/*.png` as NEW: that was already so, not from this step. The new files pass.
- The dip scales the whole lifter (bar and arms too) by half an art row; the bar is not drawn smaller on it.
- Phone check (owner's instruction): only the press card was checked, not the full check.ps1 flow. Shots and video: `docs/moodboard/lifter-anim/phone/` (`press_rep_1..3.png`, `press.mp4`; `app_press_*.png` are from the one check.ps1 run before the instruction arrived).
