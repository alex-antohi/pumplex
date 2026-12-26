# Art tools for sport loops and scenes (research, 13 Dec 2026)

> Audited 26 Dec 2026, when the report came to main. Corrected: the number of body parts, one line number, and Python. The ticket file is on the branch `wayfinder/more-sports`, not on main. `docs/decisions.md` was deleted; read it with `git show ae7eee4e~1:docs/decisions.md`.

Ticket: `docs/tickets/workout-buddy/02-art-tools-sport-loops.md`. Base: `origin/wayfinder/workout-buddy`.
Nothing was run or drawn. All facts come from reading the files named below.

## 1. Short answer

Partly. The tools can move the ARMS of the NEW boxy lifter. They cannot move the LEGS yet.
Run, walk, cycle, home cardio and climb all need legs. So each sport needs a new leg tool first.
The scenes have no tool that recolours by area palette. The lifter has that pipeline. The scenes do not.
The lifter has a front view only. Side and back views are not drawn.

## 2. What exists

### 2.1 The NEW boxy lifter (D226)
- `assets/body/lifter/` holds `body.png` (rest picture), `palette.png`, 5 faces, 8 hair, 4 outfits x 3 layers. D226: `docs/decisions.md:236`.
- 50 bodies, one cell is 104 x 128 index px (2 per art px). Colours come from the palette shader.
- `assets/body/parts-new/` holds the body split into 15 parts (head, torso, shorts, upper/fore/hand, thigh/shin/shoe, left and right).
  It has pivots per part (`parts.json`, key `pivots`: thigh row 85, shin 95, shoe 107), hidden pixels, `raised.png` (arms up) and `rest.png`.
- Made by `tools/art/lifter_fix.mjs` (`--src new --split --hidden`) and `tools/art/lifter_fixes.mjs`.

### 2.2 Move tools (arms only)
- `tools/art/lifter_moves.mjs` (650 lines, header lines 1-8) turns arm parts with RotSprite, light and clean-up. Moves: curl, raise, flex, press.
- `tools/art/lifter_moves_data.mjs:6` loop is 22 ticks at 10 fps, 8 arm frames (`:6`, `:27-37`). Data is a table of angles per frame.
- The legs never move in this tool: `lifter_moves.mjs:128-132` (`STILL_IDS`; the code says "the legs do not move: no hidden pixels for them").
  Leg parts have no hidden seam pixels, so a turned leg would open gaps at hip and knee.
- `tools/art/lifter_curl.mjs` and `lifter_press.mjs` pack frames for the app. Output: `arms_0..7.png` (168 x 144 cells, arm pixels only) plus a json with the hand points.
- Shipped: only the curl, `assets/body/anim/curl/` (D227, `decisions.md:237`). The press is OFF (D226). `lifterMoveCards` is in `lib/game/chalk.dart:290`.
- Not shipped: raise, flex and press variants are only mockups in `docs/moodboard/lifter-anim/moves/` (about 35 variants).
- The app plays arms over the app's own body, and draws the gear itself: `MoveAnim` in `lib/views/lifter_anim.dart:45`, `LifterGearPainter` at `:246`.
  So the format has an arm channel only. There is no leg channel.

### 2.3 3D lifter, phase 0 (`docs/moodboard/lifter-3d/`)
- `lifter3d.mjs` is a node renderer. Boxes from the parts, written as palette codes, so skins and outfits still work. Depths at `:16`.
- Legs stay still in the mockup: `lifter3d.mjs:209`. Moves are arms only (`:398`: stand, curl, raise, front raise, press).
- `ANALYSIS.md:112` plans "3D-5 legs" at 2-3 days. Outfits on the leg blocks are called "the hard part".
- Sides, top and back faces are generated placeholders. At 90 degrees the picture is "a plank" (`BUILD-PLAN.md:34`). Real side art is a drawing job (`ANALYSIS.md:113`).
- A second line, the Blender engine (`blender/engine/`), has hip, knee and ankle joints (`skeleton.py:223`) and a live voxel renderer in node (`live/live_core.mjs:44`).
  Its tracks are lifts only (curl, press, raise, hammer, shrug, upright). Blender is not on the PC (`ANALYSIS.md:14`). This line is a dead end for us.
- `ANALYSIS.md:99`: the 2D moves stay better where they work.

### 2.4 Idle and squat today
- Idle: a breath of 4 steps at 750 ms, a row squash of the whole lifter (`lib/views/sprite.dart:279`, `:462`). It works for any body and look.
- Generic lift (D233): a squat by taking leg rows out of every layer (`lib/views/lifter_anim.dart:337-370`, `squatSteps`, `squatLegRows`).
  It keeps only the timing of the old squat frames. It is a height trick, not a pose.
- The squat and idle frames in `docs/moodboard/animation/` are the OLD 52 x 64 bodies (`tools/moodboard/animate_all.mjs`, `poses.mjs`). They do not fit the NEW lifter.
- The flex is a squash (`lib/views/area_life.dart`) and `LifterFx.jump` is a hop. Both are generic.

### 2.5 Scenes
- Five area scenes in `assets/areas/<id>/` (riptide, gainsgard, rustbelt, arcade, frostbite): background, floor, shadow, object, fx, burst, marks, sky. Plain RGBA PNGs.
- Made by `tools/moodboard/areas.mjs` (CSS boxes at 2 CSS px per art px, colours written in the code) and `tools/art_hd/areas_a.mjs`, `areas_b.mjs` (2x redraws, `shade()` hue ramp at `areas_a.mjs:11`).
- Packed to Dart by `tools/app/area_art.mjs`. The scene size is one constant: `sceneSize = 175 x 150` (`lib/game/area_art.dart:89`). The shell draws the scene at one scale (`lib/views/area_scene.dart:330`).
- An `Area` has only 3 colours (sky, floor, accent): `lib/game/content.dart:90`. There is no palette ramp per area and no recolour step. Each area was drawn by hand with its own colours.
- Allowed motion in an area: prop loops, particles, colour cycling (D206, `decisions.md:215`).
- Palette recolour exists only for the lifter: `tools/art/palette_index.mjs`, `lib/views/palette_atlas.dart`, `shaders/palette.frag`.

## 3. What is missing

1. A LEG rig. Parts and pivots exist. Needed: hidden seam pixels for hip, knee and ankle, a leg move table, and a leg frame channel in the app (today only `arms_N.png`).
2. Outfit layers for moved legs. `outfit_*_bottom` and `_shoes` are baked at rest. `tools/art/lifter_outfits.mjs` reads the colours of the body, so it can classify posed frames. This is likely, not proven.
3. A view for each sport. Run, walk and cycle read best from the side. Climb reads best from the back. Only the front is drawn.
   Front-facing loops are possible (arm swing, knees up, bob), but the owner must accept the stylised look. Side or back art would be new drawing for 50 bodies and all hair.
4. Props: a bike (and pedals that turn), a climbing wall with holds. None exists. The gear painter draws only bars and dumbbells. A bike is a new painter or sprite, with hands on the bars and feet on the pedals as a new grip rule.
5. A scene tool that takes a palette. Options: (a) a generator with palette parameters, like `areas.mjs`; (b) index-colour scenes through `palette.frag`, like the lifter. (b) matches "coloured with the area's palette" best, but needs a new scene palette per area.
6. Scene layouts: a scrolling or moving ground for run, walk and ride (the app has frame-by-frame fx only), and a vertical scene for the wall (the scene is one landscape constant).
7. Checks for leg moves. The V-1 to V-7 checks of `MOVES-PLAN.md` are written for arms.

## 4. Effort per sport (one worker, with these tools)

Shared first step for run, walk, cycle, cardio and climb: the leg rig, hidden seam pixels and the leg channel in the app. Medium to large, once. Count it in the first sport only.

| Sport | Loops | Scene | Total | Why |
|---|---|---|---|---|
| Home cardio | small | small | **small** (after the leg rig) | Jumping jacks and high knees work from the FRONT. Arms up use the raise, `raised.png` and the press range. The hop `LifterFx.jump` exists. Mat is a flat floor. |
| Walk | medium | small | **medium** | Front-facing walk in place: arm swing (a fold, like the curl) and alternate leg lifts. Track or path with a moving floor. Idle reuses the breath. |
| Run | medium | medium | **medium** | The same rig as walk, faster, with a bob (the row trick of D233 helps). Track scene with lane lines and a moving floor. A front run is weak; a side run is large (new art). |
| Climb | large | large | **large** | Arms up in turn (FK up to about 166 degrees exists in the press) and alternate feet. A wall scene needs a vertical layout: new `sceneSize`, new shell code, new holds art. Back view would be new drawing. |
| Cycle | large | medium | **large** | A seated pose shortens the legs, the pedals need a leg circle (new IK), hands go on the bars, and a bike prop is new art and code. A front view of a bike is hard to read. Road scene is medium (a moving ground). |

Scenes in one line each: mat small; track small to medium; road medium; wall medium to large.
All four need the palette step in item 3.5 (medium, once).

## 5. Rough order

1. Leg rig for the front view, with a squat or a knee lift as proof on 2 bodies (the bodies `M04` and `F44` like the curl). Medium.
2. Home cardio and walk (reuse the rig). Then run.
3. A decision on the view (front only, or drawn side and back art). This changes cycle and climb the most.
4. Scene palette step, then the four scenes.
5. Cycle and climb last.

## 6. Open points for the owner

- Is a front-facing buddy fine for run, walk and cycle? If not, the cost of cycle, run and climb grows a lot.
- Is a mat scene a flat floor with props, or a room?
- Does the app need an "idle" per sport that is more than the breath (for example stretching)? Idle is small if it reuses the breath and a prop.
- Blender was not found on the PC. Python 3.12 runs through `uv`. The art tools are node, no packages.
