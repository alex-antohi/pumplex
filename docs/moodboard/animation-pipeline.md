# Lifter animation: how to make the art (proposal)

Date: 4 Dec 2026. Status: proposal, nothing decided. `docs/decisions.md` wins over this file.

## 1. The problem is the count, not the drawing

One lifter in the app is a stack of layers (`lib/views/sprite.dart`): body (50 cells: 5 fat × 5 muscle × 2 sexes),
5 heights made by cutting or repeating pixel rows (D64), skin × hair recolours, a beard, and one of 4 class outfits.

Hand-drawing every move for every lifter:

| | count |
|---|---|
| moves (CHALK move words) | 23 |
| unique frames per move (stepped, like `front_squat`) | about 5 |
| bodies | 50 |
| **body frames** | **about 5,750** |
| × 4 outfits drawn on top | about 23,000 more |

No artist draws that by hand. So the rule for every solution below is: **draw a few things, generate the rest**,
which is how the app already makes its art (`tools/art_hd/*.mjs`, `tools/moodboard/poses.mjs`).

## 2. Cut the work before drawing anything

**a. Animate motion families, not moves.** 23 moves share about 9 motions. The tool (barbell, dumbbell, cable,
kettlebell, machine) is a prop layer, not new body frames.

| family | moves | readable from the FRONT? |
|---|---|---|
| squat | squat, lunge | yes (`front_squat` already works) |
| overhead press | press, raise, shrug | yes |
| arm | curl, wristcurl, extension, pushdown | yes (kickback: no) |
| vertical pull | pullup, pulldown, dip | yes |
| hinge | deadlift | mostly: the bar rises shin to hip, the torso shortens |
| row | row | no |
| lying press | bench, fly, pullover | no |
| floor | pushup, plank, crunch, bridge, hipthrust | no |
| glute | kickback | no |

About 14 of 23 moves read in our front view. The other 9 need a side view (section 4).

**b. Props get hand sockets.** Every exported frame stores where each hand is (`"hands": [[x,y],[x,y]]` in the
animation JSON). The app draws the bar, dumbbell, kettlebell or cable handle at the sockets. One squat animation then
serves barbell, goblet and dumbbell squats, and a new tool costs one small sprite, not 50 bodies.

**c. Recolour in the app, not in files.** Today each skin × hair pair is its own PNG (`body_${skin}_${hair}.png`).
For animation, draw the body once with **index colours** (one colour per ramp step: skin 0-4, hair 0-4, ...) and swap
the palette in a small Flutter fragment shader (`FragmentProgram`, built into Flutter, no package). Skins, hair
colours and class tints then cost zero extra frames, and new skin tones become one row in a palette PNG.

**d. Few frames, good timing.** Keep the style of `front_squat`: 4-7 unique poses, held keys, "down slow, up fast".
Pixel animation reads through timing and holds, not frame count. Play one rep per logged set, then idle.

## 3. Three ways to make the frames

### A. Grow the current pose code (front view, cheapest)

`tools/moodboard/poses.mjs` already makes poses by editing the source pixels: it finds the shoulders, arms, hem and
legs, cuts rows and redraws arms. Add the front-view families (press, curl, raise, pull, dip, shrug, lunge, deadlift)
the same way.

- Good: works for all 50 bodies at once, matches the current look exactly, no new tools.
- Limits: arms are redrawn as straight blocks, so bent elbows and arcs (curl, raise) look stiff. Each new family
  is new hand-written pixel code.

### B. Cut-out rig with RotSprite (front view, best value) ← recommended first

Turn the pose code into a small **rig**:

1. Cut every body cell into parts once: head, torso, pelvis, upper arm, forearm + hand, thigh, shin + foot (the
   masks `analyse()` already finds). Cut each outfit and beard with the **same masks**, so the layers stay in register.
2. A motion is a short JSON of joint angles per key pose (shoulder, elbow, hip, knee) plus timing. Written once per
   family, used by all 50 bodies; height (D64) becomes limb and torso length, so all 5 heights come free.
3. Render: place each part at its joint and rotate it with **RotSprite**, the pixel-art rotation that Aseprite uses.
   It keeps hard pixels and clean outlines where a normal rotation would smear them. Snap angles to steps of
   about 11° so every body rotates the same way.
4. Clean up with code: redraw the 1-px ink outline around the joined shape, fill the joint seams, and re-apply the
   rim light the HD script uses (`tools/art_hd/characters.mjs`).
5. **Override folder:** a hand-fixed PNG for one body and one frame (for example `overrides/front_squat/male_fat100_muscle100_3.png`)
   wins over the generated one. A human fixes the 5% that look wrong, nothing else.

- Good: arcs and bent elbows look natural, any new front move is a JSON file, everything stays in our pipeline and
  our look.
- Cost: about one week of tool work before the first new move; after that, about half a day per family including
  fixes.

### C. 3D to pixel (side view and any move)

The way Dead Cells made its animation: animate a 3D body, render it small, and finish it as pixel art.

1. One base body with fat and muscle shape keys (MakeHuman exports are CC0; or a simple self-made mesh, which
   suits our chunky style better).
2. Animations: own keyframes in Blender, or library clips. Mixamo (free with an Adobe account) has some exercise
   clips; the 3D packs on the free-pixel-art page are references, and their licenses must be checked.
3. Render orthographic, side view, at native pixel size (52 × 64 body), with no anti-aliasing and a 3-band toon
   shader. Body, outfit and beard render as **separate passes**, so the layers match.
4. Post in Node: snap every pixel to our index colours, draw the ink outline, add the rim light. Same override folder.
5. Loop the shape keys: all 50 bodies and all 5 heights come out of one render job.

- Good: any move (bench, row, plank, push-up), true body shapes, automatic in-betweens.
- Cost: Blender setup and skill; renders look "3D" until the post step and the first cleanup round are tuned.
  Budget two to three weeks before it matches our look.

### Not recommended alone

- **Hand-drawing in Aseprite for every body:** the best quality, but section 1's count makes it impossible.
  Use Aseprite (or the free LibreSprite or Pixelorama) for the override fixes and for drawing the reference keys.
- **AI pixel generators:** fast drafts, but they drift between frames and bodies, need the same cleanup, and some
  free asset licenses (Mana Seed) refuse projects with AI-made content. Use them for ideas only, if at all.

## 4. The view question

Our lifter faces the camera. 9 of 23 moves (bench, row, push-up, plank, crunch, bridge, hip thrust, fly, kickback)
do not read from the front. Options:

1. **Front only.** Those moves play a generic "effort" loop (brace, strain, exhale) with their prop at the sockets.
   Cheapest; honest about the limit.
2. **Turn for the lift.** The lifter turns to a side view (or 3/4) only while a side move plays, made with route C.
   The side body set is new art; route C makes all 50 bodies from one model.
3. **3/4 view for everything.** Redo the lifter at 3/4, which reads both ways. The biggest change: the body atlas,
   outfits and creator all change.

My advice: 1 now, 2 later if the side moves matter.

## 5. Craft rules for every frame

- Whole-number scale and nearest neighbour only (as today). Feet stay planted on the same pixel row: the floor is
  the anchor the eye checks.
- Squash on the bottom of a rep (1 px lower, 1 px wider at fat 50+), stretch on the lockout.
- A heavy bar bends 1 px at the plates at the bottom; a light one never does. Free "heavy" signal for PRs.
- Strain face: a head swap (eyes closed, mouth tight) on the hardest frame, one small layer per head look.
- Secondary motion, 1 px and late by one frame: hair, belly at fat 75-100, plates swing on the way up.
- A smear frame (stretched arm or bar) only on fast moves (swing, clean, jump).
- Sweat drops and the exhale puff as an fx layer, not baked into the body.

## 6. How it lands in Flutter

- One sheet per motion family per **body cell**: `assets/anim/<family>/<sex>_fat<F>_muscle<M>.png` plus the outfit
  sheets in the same layout. The app loads only the user's body. Size, roughly: 9 families × 5 frames × 50
  bodies = 2,250 body frames at 2-4 KB, about 5-9 MB; the outfit frames are mostly transparent, maybe 1-2 KB each,
  so 4 outfits add about 9-18 MB. 15-25 MB in all is a lot for a phone app: a reason for the on-device render below.
- `assets/anim/anim.json`: frames, ms per frame, loop, hand sockets per frame, which rows D64 cuts per frame.
- Draw with the same layer stack as now (body, beard, outfit), then the prop at the sockets, then fx. Palette
  swap in one shader for skin, hair and class colours.
- `node tools/app/art_check.mjs` checks the sheet sizes, like the rest of the art.
- Later, optional: port the rig (route B) to Dart and render the user's own body on the phone, once, then cache it.
  No body sheets in the app at all, and no snapping to the nearest slider stop.

## 7. Suggested order

1. Route B rig on the 3 front families that exist as moodboard tests (idle, squat, flex), compared with today's frames.
2. Hand sockets and two props (barbell, dumbbell) in the app's world view.
3. Palette-swap shader; drop the per-look PNGs.
4. The other front families (press, arm, pull, hinge).
5. Decide the view question (section 4) for the 9 floor and lying moves; route C only if "turn for the lift" wins.

## Questions for the owner

- Should the lifter do the real move of the exercise on screen, or is one "lift" loop per family enough?
- Front view only, or may the lifter turn sideways for bench, rows and floor moves?
- Is it fine if a few bodies use a hand-fixed frame (the override folder) and so look slightly different from the
  generated ones?
