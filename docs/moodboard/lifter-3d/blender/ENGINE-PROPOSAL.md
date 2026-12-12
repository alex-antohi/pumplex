# Lift engine: proposal

Date: 9 Dec 2026. Thinking only. No code, no app file, no commit.
Read: `assets/exercises/exercises.json` (branch colour-shader), `lib/game/chalk.dart`, `assets/body/parts-new/parts.json`, this folder (`gen_moves.py`, `animate.py`, `moves.json`, `MOVES-RESEARCH.md`, `make_lifter.py`, `light_render.py`, joint files), `../PORT.md`, `../ANALYSIS.md`.

How sure this is:
- Counts of lifts, patterns, equipment: counted from the file. Exact.
- Body positions and my "families": I sorted the 144 moves by name and modifiers, by rule. Good to about +-10 lifts per row (some machine lifts say "standing" where a real machine has a seat).
- Sizes, build times, phone cost: estimates from the logs in this folder and from PORT.md. Marked "est.". Phase 0 measures them.
- Joint ranges: textbook values from memory (clinical range-of-motion tables, scapulohumeral rhythm about 2:1). Not looked up again. Phase 0 checks them against the 8 lifts.

## The answer, first

1. **533 lifts are really 144 moves.** The app data already says so: each lift has a `base` (the move) and `mods` (equipment, angle, grip width, hand, side, position, stance). The engine needs about 144 short move files and about 45 modifier rules. Not 533 animations.
2. **14 movement families cover all 144 moves.** 7 families cover 70 % of the lifts. A new lift is: pick a family, write 3 to 8 lines.
3. **A lift is a goal, not angles.** "Bar from the lower chest to over the shoulders, back on the bench, feet on the floor." Places are body landmarks, never pixels. The solver finds the angles for each of the 50 bodies. This is the only way 50 bodies can share one move: shoulder width goes from 36 to 79 px, the upper arm from 15 to 20 px, and all 50 skeletons differ.
4. **Solve on the PC, play in the app.** Blender is the workshop: solver, checks, review pages. The app gets small angle tracks (est. 2 to 4 MB for everything) and draws the lifter live (the PORT.md path). Frames for all lifts and bodies would be hundreds of MB. Not possible to ship.
5. **9 simple props** cover every lift that needs one.
6. **First thing to see:** one page, the 8 lifts we have, hand-keyed beside engine-made, plus one new lift written in 5 lines.

---

## 1. The lift catalogue

### 1a. The numbers

| | count |
|---|---|
| Lifts in the app | **533** |
| Moves (`base`: one card in the workout) | **144** |
| Lifts that are a variant of a move (move + modifiers) | 389 |
| Movement patterns in the data (`pattern`) | 25 |
| Lifts with a 2D move today (`lifterMoveCards`) | 6 |
| Lifts hand-keyed in 3D (`moves.json`) | 8 |

The 25 patterns of the data, by size: hpush 63, triceps 50, hinge 39, hpull 36, biceps 35, vpush 35, raise 34, vpull 33, flex 30, squat 30, single 26, rear 16, plyo 16, calves 15, fly 14, forearms 13, antiext 12, rotation 7, hamcurl 6, cardio 6, shrug 5, adductor 4, abductor 3, power 3, carry 2.

These are muscle-and-direction groups. For the engine I regroup them by **how the body moves**. A push-up and a bench press are both "hpush", but in one the hands are fixed and the body moves, in the other the body is fixed and the bar moves. That is a different solve.

### 1b. The 14 engine families (what the solver must know)

| # | Family | What moves | Lifts | Moves | Running % |
|---|---|---|---|---|---|
| 1 | Press, load moves | hands push a load away: overhead, bench, floor, chest press | 69 | 9 | 13 |
| 2 | Straight-arm arc | arm swings at the shoulder, elbow fixed: raises, flies, pullover, rotations | 53 | 16 | 23 |
| 3 | Row and pull, load moves | hands pull a load to the body: rows, pulldown, face pull, upright row, shrug | 52 | 12 | 33 |
| 4 | Curl | elbow bends, upper arm still (wrist curl too) | 45 | 10 | 41 |
| 5 | Trunk | spine bends or twists: crunch, sit-up, leg raise, twist, rollout | 42 | 20 | 49 |
| 6 | Triceps | elbow straightens, upper arm still | 39 | 7 | 56 |
| 7 | Hinge | hips fold, back straight: deadlifts, good morning, swing, bridge, hip thrust | 36 | 15 | 63 |
| 8 | Press, body moves | hands fixed, body moves: push-up, dip, handstand | 35 | 7 | 70 |
| 9 | Squat | both legs bend, feet planted: squats, leg press | 31 | 9 | 75 |
| 10 | One leg joint | leg extension, leg curl, calf raise, hip in / out, kickback | 31 | 7 | 81 |
| 11 | Pull, body moves | hands fixed, body moves: pull-up, inverted row | 28 | 4 | 86 |
| 12 | Dynamic | jumps, running drills, carries, throws, cardio machines, clean | 28 | 14 | 92 |
| 13 | Split legs | lunge, step-up, pistol | 26 | 4 | 97 |
| 14 | Holds | no motion: plank, hang, wall sit, L-sit, lever | 18 | 10 | 100 |

Families 1 to 4 and 6 (arm lifts with a load) are 258 lifts, 48 %. They need the same solve we already have for the press and the upright row: "hand on a path".

### 1c. Body positions

| Position | Lifts | Typical |
|---|---|---|
| Standing | 202 | curls, presses, raises, squats, deadlifts, lunges |
| Seated | 73 | seated presses, preacher, pulldown, cable row, leg machines |
| Lying on a bench (flat, incline, decline) | 64 | bench press, skullcrusher, fly, pullover |
| Lying on the floor, on the back | 39 | crunches, floor press, glute bridge |
| On hands or all fours | 37 | push-up, plank, pike push-up |
| Hanging | 35 | pull-up, hanging leg raise, inverted row |
| Standing, bent over | 25 | bent-over row, kickback, reverse fly |
| Moving (jump, step, walk) | 20 | jumps, running drills, farmer's walk |
| Kneeling | 15 | ab rollout, cable crunch, nordic curl |
| Support on bars or rings, upright | 13 | dip, L-sit |
| Face down (floor, pad, incline bench) | 10 | back extension, superman, spider curl |

11 positions. Each becomes one **position preset** in the engine (section 2e).

### 1d. Equipment

| Equipment | Lifts | For the engine |
|---|---|---|
| Bodyweight | 136 | no implement; hands or feet fixed to the floor, a bar, a wall |
| Dumbbell | 118 | two free loads, one per hand |
| Barbell | 76 | one rigid bar, both hands on it |
| Cable | 67 | a handle on a free path + a line to a pulley |
| Machine | 41 | handle or pad on a fixed arc or rail |
| Kettlebell | 28 | like a dumbbell, hangs below the hand |
| Smith machine | 19 | a barbell on a straight rail: easy |
| Bands | 18 | like a cable: a line from an anchor |
| Rings | 13 | like a pull-up bar or dip bars, on two lines |
| EZ bar | 10 | a barbell, hands turned in a little |
| Ball | 7 | a sphere to lie on or throw |

### 1e. Modifiers (the cheap 389)

| Modifier | Lifts | What the engine changes | New animation? |
|---|---|---|---|
| Equipment (11 values) | all | the implement model and its grip | mostly no: same goal, other object |
| Grip width (close, medium, wide) | 73 | hand distance, in shoulder widths | re-solve, automatic |
| Side (one arm, one leg, alternating) | 65 | one side works, the other rests; or the sides run half a rep apart | no |
| Angle (incline, decline) | 48 | the bench back angle, or feet up / hands up for push-ups | re-solve, automatic |
| Position (seated, standing, kneeling, lying) | 47 | swap the position preset | re-solve, automatic |
| Hand (neutral, reverse, overhand) | 31 | the forearm twist | re-solve, automatic |
| Load (weighted, band assisted, chains) | 22 | a small extra object (plate on a belt, a band line) | no |
| Stance (wide, narrow) | 9 | foot distance | re-solve, automatic |
| Attachment (rope, V-bar) | 8 | the handle model | no |
| Type (57 lifts, 34 values) | 57 | named sub-moves (Bulgarian, Pendlay, walking, knee...) | some need their own lines |

"Re-solve, automatic" means: nobody writes anything. The modifier changes one number in the goal and the solver runs again.

### 1f. The hard ones, and what to do

| Group | Lifts | Why hard | Proposal |
|---|---|---|---|
| Cables and bands | 85 | need a pulley and a line | Easy once the cable column prop exists. The handle is a free load on a path; the line is drawn from the pulley to the handle. Solve as dumbbell or bar. |
| Lever machines (press, fly, leg extension, leg curl, hip, calf, crunch...) | about 30 | each real machine is different | One generic machine: a seat, a pad or handle on an arm that turns about one pivot, a weight box. Do not model real machines. |
| Leg press, hack squat | 7 | a sled on a slope | One sled prop on a rail. The body is a squat lying back. |
| Smith machine | 19 | none | Barbell + two posts. The path is forced straight. |
| Two hands on one small object (goblet squat, one-dumbbell triceps extension, pullover, kettlebell swing, rope, V-bar, close grips, halo, twists) | est. 40 to 60 | **our arms are short and the shoulders wide: the hands can not meet in front of the chest** (MOVES-RESEARCH.md, section 1) | The biggest look risk. See 2c "reach rules" and question 1 in section 6. |
| Dynamic (jumps, running drills, burpee, clean, get-up, carries) | 28 | the body leaves the floor, or the move has several parts | Last phase. A "sequence" family: a list of key poses, each solved as a still goal; the root flies on a simple arc. No physics engine. |
| Cardio machines (bike, treadmill, rower, elliptical, stairs) | 5 | a big machine, an endless cycle | A generic pose loop without the machine (run, pedal, row), or keep a still lifter. Owner decides (question 4). |
| Holds | 18 | none | One pose + a small "breathing" loop. Cheap. |
| Odd single moves (Turkish get-up, muscle-up, wall walk, clock push-up, push-up to side plank, front lever, doorframe curl) | about 10 | long, many parts | Sequence family, hand-written key poses, at the end. Until then: the nearest family pose (get-up shows a kettlebell held overhead). |
| Partner lifts | 0 | | None in the list. |

Rule until a lift is done: the card shows the lifter standing still with the right equipment (as most cards do today). No lift is blocked by the engine.

---

## 2. The engine

Four layers, as agreed. Each is a small file or module.

```
joints.json      layer 1: the joints, their directions and limits        (one, for all bodies)
couple.py        layer 2: rules that tie joints together                 (one)
families/*.json  layer 3a: the 14 family templates                       (14)
lifts/*.json     layer 3b: one short file per move                       (144, most 3 to 8 lines)
modifiers.json   layer 3c: what each modifier value changes              (about 45 rules)
solver.py        layer 3d: goal + body -> angles per frame
checks.py        the automatic checks per frame
tune.json        layer 4: numbers tuned by eye against reference photos
```

Body data comes from what exists: joint places per body from `parts.json` (all 50 have their own), part shapes from the voxel parts.

### 2a. Layer 1: the joint model

Today's rig: torso (root), head, shoulder (slides up), upper arm, forearm, hand, hips, thigh, shin, shoe. The torso is one block. Shorts and legs hang from it. That stays. Changes:

- **The root moves to the pelvis** (the shorts). Today the torso is the root, so the legs can not stay planted when the torso leans. With a pelvis root the torso turns about the waist pivot that both joint files already have.
- **The shoulder block gets a second slide**: forward / back, beside up / down.
- **Each joint gets its limits in one file.** Today they sit inside `animate.py`.

| Joint | Moves it has | Range, real body (deg) | In our rig |
|---|---|---|---|
| Pelvis (root) | place x, y, z + lean, tilt, turn | free | placed by contacts and balance, never by hand |
| Waist (all of the spine in one joint) | bend forward / back, side bend, twist | 60 / 25, 30, 40 | one pivot between shorts and torso. Cap the bend at about 45 so no gap opens (to test). "Back straight" = this joint locked. |
| Neck | nod, tilt, turn | 45 / 45, 40, 70 | the head block on the neck socket. Exists (`head`). |
| Shoulder blade | up / down, forward / back | about 6 px up, 2 down, 3 forward, 3 back | the `shoulder_X` slide. Up exists (`lift`), forward / back is new. |
| Shoulder | swing forward / back, swing out, twist | 180 / 50, 180, 90 in / 90 out | as today (`up` = rx, ry, twist). Limits depend on each other: twist range shrinks when the arm is up. |
| Elbow | bend | 0 to 150 | as today (`el`). Never past straight. |
| Forearm twist | palm up / palm down | 85 / 80 | today the whole hand rolls (`wr` rz). Engine: half on the forearm block, half on the hand, so the wrist does not look snapped. |
| Wrist | bend, side | 70 / 70, 20 / 30 | hand rx. Default: straight under load. |
| Grip | not a joint | | 3 hand shapes: fist (bar, handle), hook (hang), flat (floor, wall). The hand block is swapped, the fingers are not animated. A grip has a place and a direction in the hand (`GRIP` today). |
| Hip | swing forward / back, out / in, turn | 120 / 20, 45 / 30, 40 / 40 | thigh on the hip pivot. Out and turn are new. |
| Knee | bend | 0 to 150 | shin. Never past straight. |
| Ankle | toes up / down | 20 / 50 | shoe on the ankle pivot. |
| Foot | not a joint | | the shoe is one block. Two contact modes: flat, or on the toe edge (calf raise, lunge back foot, push-up). |

About 40 numbers describe one pose: root 6, waist 3, neck 3, each arm 9, each leg 5. Fingers and toes: none. They are 1 to 2 px here.

### 2b. Layer 2: coupling rules

Rules the solver always applies, so a lift file never has to say them.

| Rule | In plain words | Why we need it |
|---|---|---|
| Shoulder blade follows the arm | When the arm goes above about 30 degrees, the shoulder block rises: about 1 part blade to 2 parts arm, up to 6 px at the top. | Real bodies do it. And our arm is too short to get a bar over the head without it. |
| Shoulder blade forward / back | Reaching forward (push-up top, bench lockout) slides the shoulder forward. Pulling (row end) slides it back. | Rows and presses look stiff without it. |
| Forearm twist is shared | Half the twist on the forearm, half on the hand. | No snapped wrist. |
| Straight wrist under load | The wrist stays in line with the forearm unless the lift says otherwise (wrist curl). | The main "looks wrong" fault. |
| Forearm under the load | In presses the forearm stays near vertical under the hand. | Sets the elbow place. Replaces today's hand-picked "elbow wish" points. |
| Trunk lean is shared | A forward lean comes from the hips first. The waist joins only if the lift allows it (crunch yes, deadlift no). | "Back straight" is the default. |
| Knee follows the foot | The knee points where the toes point. | No knock knees in squats and lunges. |
| Head looks ahead | The neck takes back about half of the torso lean. The head moves out of a bar's way (the press rule we have: tied to bar height). | The face stays readable. The bar never goes through the head. |
| Both sides mirror | Right = mirror of left, unless one-sided or alternating. | Half the work. |
| Elbow room | The spare freedom of the arm (how far the elbow sticks out) is set per family: tucked for curls, 45 to 70 for bench, high and wide for upright row. | One number per family instead of a target point per lift. |

### 2c. Layer 3: the solver

**What goes in:** one lift goal, one body, the props. **What comes out:** 13 poses per rep (frames 0 to 12, frame 12 = frame 0), about 40 angles each, plus the place of the implement.

How it works, per frame:

1. **Hard rules** (must hold to under half a pixel):
   - hands on the implement, at the grip places; the implement on its path;
   - contacts: feet on the floor (not sliding), hips on the seat, back on the bench, hands on the bar or floor;
   - locked joints stay at their value;
   - a rigid implement stays rigid: one bar, level, same hand distance in every frame.
2. **Soft wishes** (the solver gets as close as it can, with weights):
   - stay near the family's natural pose (the "preferred posture");
   - stay inside joint limits, with a margin (pushed away from the end of range);
   - centre of mass over the feet (2d);
   - no part inside another part, the gear or a prop;
   - change little from the last frame (smooth, no flips).
3. **Method:** damped least squares. It is what `gen_moves.py` already does for one arm (`solve4`), grown to the whole body. Start from the family's seed pose. Solve the key frames first (start, top, mid points), then the frames between, each starting from its neighbour.
4. The forward maths (angles -> part places) is written in plain numpy, not through Blender objects. Then it is fast and can be tested without Blender. Blender's Python has numpy (the scripts here already use it).

**Reach rules** (our body is not a real body):
- Before solving, the engine tests whether the goal can be reached on this body. If not, it relaxes in a fixed order and writes down what it did:
  1. more shoulder-blade slide (up to the limit);
  2. widen the grip or the object (a goblet dumbbell is held by its two ends; a "close grip" becomes "as close as this body can");
  3. move the path end (a bar "to the chin" stops at the collar);
  4. only if the owner allows it: stretch the arm a few px (question 1).
- Every relax is listed in the report: lift, body, what, by how much. No silent cheating.

**No mocap, no physics engine.** Where the body flies (jumps) the root follows a simple arc. Balance is a soft wish, not a simulation.

### 2d. Contacts and balance

| Contact | Used by | How |
|---|---|---|
| Feet flat on the floor | standing, seated, bench (feet down) | shoe sole on z = floor, no slide, no turn |
| Feet on the toe edge | calf raise, push-up, plank, lunge back foot | the shoe turns about its toe edge |
| Hips on a seat or bench | seated, lying | pelvis rests on the prop surface |
| Back and head on a bench or the floor | bench press, floor press, crunch start | torso back plane on the surface; may lift off when the lift says so (sit-up) |
| Hands on a fixed bar, rings, bars | pull-up, dip, inverted row | grip point fixed in the world; the body is what moves |
| Hands on the floor or a wall | push-up, plank, handstand | flat hand on the surface |
| Knees on the floor | kneeling, knee push-up | knee point on z = floor |
| Chest or thighs on a pad | preacher curl, chest-supported row, back extension | part surface on the pad |

Balance: each part's weight = its number of voxels (we have them). The load adds a set share of body weight. The centre of mass, seen from above, must stay inside the area of the supports, with a margin. This is what makes a squat lean forward the right amount and puts the bar over mid-foot, without anyone keying it. It is switched off where a prop carries the body (bench, seat, hanging).

### 2e. Position presets (11)

A preset = a seed pose + its contacts + what is locked by default + the default camera.

| Preset | Contacts | Locked by default | Camera (question 3) |
|---|---|---|---|
| standing | feet | legs, waist | front or 3/4 |
| standing_bent (angle) | feet | legs, waist; torso leaned from the hips | side or 3/4 |
| seated (back angle) | hips on seat, feet, back if a backrest | legs, waist | 3/4 |
| lying_bench (angle) | head, back, hips on bench, feet on floor | legs, waist, neck | side or 3/4 |
| lying_floor | back, hips, heels (or feet flat, knees up) | per lift | side |
| face_down (pad angle) | chest or thighs on the pad or floor | per lift | side |
| kneeling | knees, toes | hips, waist | side or 3/4 |
| on_hands (plank line) | hands, toes (or knees) | waist, hips, knees: one straight line | side |
| hang | hands on the bar | waist | front or 3/4 |
| support | hands on two bars or rings | waist | 3/4 |
| moving | changes per key pose | none | 3/4 |

### 2f. What a lift file looks like

Places are **landmarks**: `floor, mid_foot, knee, thigh_front, hip, navel, lower_chest, collar, chin, brow, head_top, shoulder, ear`. Lengths are body units: `sw` = this body's shoulder width, `arm` = its reach. No pixels anywhere. That is what lets one file serve 50 bodies.

**One full example: bench press** (family 1).
Plain words: lie on a flat bench, feet on the floor. Barbell, overhand, hands 1.5 shoulder widths apart. The bar goes from over the shoulders down to the lower chest and back. Elbows 45 to 70 degrees from the body. Down slow, up fast. Seen from the side.

```json
{ "id": "Bench Press", "family": "press_load",
  "position": { "preset": "lying_bench", "bench_back": 0 },
  "implement": { "type": "barbell", "grip": "overhand", "width": "1.5 sw" },
  "path": [ { "at": 0, "place": "above shoulder", "arms": "straight" },
            { "at": 1, "place": "above lower_chest", "gap": 1 } ],
  "elbow_out": [45, 70],
  "tempo": { "down": 2.0, "hold": 0.3, "up": 1.0, "rest": 0.5 },
  "camera": [90, 45],
  "rules": [ "forearm upright at the bottom, within 10", "bar level" ],
  "variants": {
    "angle":  { "Incline": { "bench_back": 30, "path.1.place": "above collar" },
                "Decline": { "bench_back": -15 } },
    "width":  { "Close Grip": { "width": "1.0 sw" }, "Wide Grip": { "width": "1.9 sw" } },
    "equip":  { "Dumbbell": { "implement": "dumbbell x2" },
                "Smith Machine": { "props+": "rails" } } } }
```

That one file gives all 28 bench press lifts. The family supplies the rest: contacts, locked joints, shoulder-blade rule, default checks.

**One short example per family.** Each row: what the family already knows, and what a lift adds.

| Family | The family template fixes | A lift adds (sketch) |
|---|---|---|
| 1 Press, load moves | hands push along a path; forearm under the load; shoulder blade rises overhead; head clears the bar | `{"id":"Shoulder Press","family":"press_load","position":"standing","implement":"barbell overhand 1.3 sw","path":["at collar","above head_top, arms straight"]}` |
| 2 Straight-arm arc | elbow locked at a small bend; the hand goes on an arc about the shoulder; torso still | `{"id":"Lateral Raise","family":"arc","implement":"dumbbell x2 neutral","elbow":15,"arc":{"from":"beside thigh","to":"shoulder height","plane":"20 in front of sideways"}}` |
| 3 Row and pull, load moves | hands pull along a path to a landmark; elbows lead; shoulder blades go back at the end | `{"id":"Bent-Over Row","family":"row","position":{"preset":"standing_bent","torso":40},"implement":"barbell overhand 1.4 sw","path":["arms hanging","at navel"],"elbow_out":[20,45]}` |
| 4 Curl | upper arm fixed (small drift allowed); only the elbow moves; wrist straight | `{"id":"Bicep Curl","family":"curl","implement":"barbell underhand 1.0 sw","elbow":[10,135],"drift":8}` |
| 5 Trunk | the waist joint is the mover; the pelvis or the chest is the fixed end | `{"id":"Crunch","family":"trunk","position":"lying_floor knees up","move":{"waist_bend":[0,35]},"hands":"across chest","fixed":"pelvis"}` |
| 6 Triceps | upper arm fixed in a set direction; only the elbow moves | `{"id":"Triceps Pushdown","family":"triceps","implement":"cable high, straight bar overhand","upper_arm":"down, at the side","elbow":[110,5]}` |
| 7 Hinge | the hips fold; waist locked; the bar hangs from straight arms and stays over mid-foot; balance on | `{"id":"Romanian Deadlift","family":"hinge","implement":"barbell overhand 1.2 sw","torso":[0,70],"knee":[5,20],"bar":"slides down the thighs to below knee"}` |
| 8 Press, body moves | hands fixed; the body is one straight line; the chest goes down to the hands | `{"id":"Push-Up","family":"press_body","position":"on_hands","hands":"1.3 sw, under shoulder","chest":["arms straight","2 px above floor"]}` |
| 9 Squat | feet planted; hips and knees bend together; balance on; knees follow the feet | `{"id":"Squat","family":"squat","implement":"barbell on upper back","depth":"thigh level","stance":"1.0 sw, toes out 20"}` |
| 10 One leg joint | one joint moves, the rest is held by a seat or pad | `{"id":"Leg Extension","family":"leg_joint","position":"seated","prop":"machine pad on shin","move":{"knee":[90,5]}}` |
| 11 Pull, body moves | hands fixed on a bar; the body rises; elbows come down and back | `{"id":"Pull-Up","family":"pull_body","position":"hang","grip":"overhand 1.4 sw","chin":["arms straight","above bar"]}` |
| 12 Dynamic | a list of key poses with times; the root may fly on an arc | `{"id":"Jump Squat","family":"sequence","keys":[{"pose":"Squat bottom","t":0},{"pose":"standing, toes","t":0.3},{"fly":12,"t":0.5},{"pose":"Squat bottom","t":1}]}` |
| 13 Split legs | one foot forward, one back on the toe edge; both knees bend; torso upright; balance on | `{"id":"Lunge","family":"split","step":"0.9 leg","depth":"back knee 2 px above floor","implement":"dumbbell x2 at sides"}` |
| 14 Holds | one pose, a small breathing loop | `{"id":"Plank","family":"hold","position":"on_hands","on":"forearms"}` |

### 2g. Tempo

Each family has a default (seconds, scaled to the 12-frame loop): slower down than up, a short hold. Curls 1 up / 2 down. Presses a short stop at the bottom. Shrug and raise hold the top. A lift can override it. This is the timing table of MOVES-RESEARCH.md section 4a, moved into the family files.

### 2h. The automatic checks, per frame

Today's checks stay (they are good). New ones are added. Each lift, each body, each frame.

| Check | Passes when | Today |
|---|---|---|
| Contacts hold | hands on the grip, feet not sliding, hips on the seat: error under 0.5 px | bar only |
| Joint ranges | every joint inside its limits | arm only |
| No clipping | no part inside another part, the gear or a prop | arm and gear (`bvhtree`) |
| Rigid implement | bar length, level and hand distance the same in all frames | yes |
| Path rules | the family's own rules (bar over mid-foot, forearm upright, elbow still, elbows not above shoulders...) | per move, by hand |
| Balance | centre of mass over the supports | new |
| Smooth | no jump in joint speed, no flip, frame 12 = frame 0 | yes |
| Symmetry | left = mirror of right when it should be | new |
| Visible | the working arm or leg and the implement are not hidden at the chosen camera; all inside the frame | new |
| Only palette codes | every pixel is a ramp colour | yes (look) |
| Reach report | lists every goal that was relaxed, per body | new |

Speed: the exact clipping test (`bvhtree`) is slow for 50 bodies. Plan: a cheap box test on all 50, the exact test on 5 extreme bodies (thinnest, fattest, widest, narrowest, most muscular).

One check stays human: the two key poses beside the reference photos. The app's list comes from free-exercise-db (public domain), which has a start and an end photo for most lifts. The review page shows them next to our frames.

### 2i. Layer 4: tuning data

`tune.json`: the numbers found by eye, in one place: natural pose per family, elbow room, tempo, how strong each soft wish is, the rig caps (waist bend, shoulder slide). The three `GYMSTREAK-REF-*.md` notes and MOVES-RESEARCH.md are the first inputs. Nothing copied from motion data.

---

## 3. Where it runs

All 50 bodies have their own skeleton (50 different joint sets in `parts.json`). So every lift is solved per body.

Count of things to make: about 300 different motions (144 moves plus the variants that change the motion: angle, width, hand, position, stance). The other 230 lifts reuse a motion with another object or one side resting.

| | A. Frames made in Blender | B. Angle tracks, the app draws live | C. Hybrid (recommended) |
|---|---|---|---|
| What ships | pictures: 12 frames per motion per body per camera | numbers: 13 poses per motion per body | numbers, as B |
| Size in the app (est.) | 300 x 50 x 12 frames x about 2 KB = **about 360 MB**, one camera. More if hair and outfits need their own layers per frame. | 300 x 50 x about 1 KB = 15 MB raw. Most angles never change in a lift; with those dropped and packed: **about 2 to 4 MB** | as B |
| Build time (est.) | solve + render 180 000 frames at 1.5 to 2.5 s (the logs here) = **75 to 125 hours** per camera | solve only: 195 000 frames at 0.05 to 0.2 s = **3 to 11 hours** for everything; a changed lift re-runs in minutes | as B, plus renders only for the review pages (a few bodies) |
| Phone cost | none (plays pictures, as today) | PORT.md: est. 3 to 8 ms per frame at 12 frames a second = under 10 % of one core; a still lifter costs nothing; about 150 KB to 2 MB memory per body | as B |
| Looks (skins, hair, outfits) | each look layer must be rendered too | free: the palette shader colours the live picture | free |
| Camera angle | fixed at build time | free, even turning under the finger | free |
| A new lift later | new pictures for 50 bodies: about 1 MB per lift | about 10 KB per lift | about 10 KB |
| Can the owner see and check before it ships? | yes | only if the PC shows the same picture as the phone | **yes: Blender renders the same tracks for the review pages** |
| Risk | size kills it | the live picture must match the chosen look (LIGHT + DETAILS) | same as B, found early |

**Recommendation: C.**

- **Blender is the workshop.** It builds the bodies, runs the solver and the checks, renders the review pages. Nothing of Blender ships.
- **The app is the player.** It loads the body's box model once, reads a track, poses the 15 parts, draws them.
- **Why not A:** 360 MB against 1.5 MB of assets today. And days of rendering for every change of the look.
- **Why not solve in the app:** the solver would exist twice (Python and Dart), and the owner could not see and check the result first. The bodies are a fixed 50, so everything can be solved ahead.

Two honest warnings:

1. **The live look is not proven.** PORT.md ports the older box renderer. The look the owner chose is made by Blender: real light, cast shadows, then 3 tones. A live copy needs: a normal per surface voxel (we have them), a light value, the same 3-tone cut. Cast shadows are the open part. Phase 0 has a test for this (step 0.6). If the live look can not match, fall-backs in order: (a) no cast shadows, owner looks and decides; (b) the phone draws each needed lift once and keeps the frames (a few hundred KB per lift used); (c) PC frames for a short list of lifts only.
2. **Only M04 exists in 3D.** All `make_*.py` scripts build M04. The other 49 bodies need the same build, by rule from `parts.png`. The solver does not wait for it (it needs only joints and part boxes, which `parts.json` has for all 50). The renders and the app do. This is its own work line, beside the engine.

---

## 4. Props

Nine props cover every lift that needs one. All are boxes and rods in the same voxel style, same light, own palette ramp (as the bar and dumbbells have today). Each has a few numbers the lift file sets.

| # | Prop | Numbers | Covers | Lifts (about) |
|---|---|---|---|---|
| 1 | Floor line + mat | mat on / off | everything; lying and kneeling lifts | all |
| 2 | Bench | back angle (-15 flat 30 45 60 85), seat on / off, pad add-on (preacher, chest support) | bench lifts, seated lifts, incline curls, hip thrust, bench dip, one-arm row | about 140 |
| 3 | Posts with a bar or rails | height, with hooks (rack), fixed bar (pull-up), two side bars (dip), rails (Smith) | squat rack, bench rack, pull-up bar, dip bars, Smith machine, inverted row | about 90 |
| 4 | Cable column | pulley height (high, mid, low), handle (straight bar, rope, V-bar, single grip), line colour (cable or band) | all cable and band lifts; with prop 2 as the seat: pulldown, seated row | 85 |
| 5 | Lever machine | seat (prop 2) + an arm on one pivot with a handle or a pad + weight box | machine press, fly, leg extension, leg curl, hip in / out, calf, crunch, back extension | about 30 |
| 6 | Sled on a rail | slope | leg press, hack squat | 7 |
| 7 | Box | height | step-up, box squat, box jump, deficit, feet-up push-up | about 15 |
| 8 | Wall | | handstand, wall sit, wall walk, ball pass | 5 |
| 9 | Ball | size (big to lie on, small to throw) | ball lifts | 7 |

Hanging lines (rings, bands from above) are the line of prop 4.

Free weights are **implements**, not props (the hands hold them): barbell (long, short, EZ, trap), dumbbell, kettlebell, plate, ab wheel. Bar and dumbbell exist (`gear.py`). Each implement has grip places and a weight.

Rule for all props: generic and small. A prop shows where the body is held, not what brand of machine it is. If a prop hides the working limb at the chosen camera, the "visible" check fails and the prop is drawn thinner or the camera turns.

---

## 5. The plan

Who does what: Fable writes each step's brief (short, with the numbers and the pass rules). Sonnet workers build. Each step ends at a **STOP**: a page for the owner, with every variant on switches. Nothing goes to the app before phase 0 is accepted. Times are rough and count working days with the owner's looks.

### Phase 0: the engine core, and the 8 lifts again

| Step | What is built | Verified by | Time |
|---|---|---|---|
| 0.1 | `joints.json` (section 2a) and a skeleton per body: joints and part boxes for all 50 from `parts.json`; weights from M04's voxels | a printed table; M04 matches the joint files here to 0.5 px | 0.5 day |
| 0.2 | Forward maths in numpy: pelvis root, waist, neck, shoulder slides, arms, legs. Coupling rules (2b). | the 8 hand-keyed moves of `moves.json` fed through it land the fist where Blender puts it (under 0.1 px) | 0.5 day |
| 0.3 | The solver (2c) for arms with a standing body: hard rules, soft wishes, reach rules. Lift file loader. Four families: curl, press_load, arc, row. | fist error under 0.05 px; every pose inside limits | 1 day |
| 0.4 | Checks (2h): today's, moved out of `animate.py`, plus contacts, symmetry, visible, reach report | the old moves give the same check numbers as `frames_moves/checks.json` | 0.5 day |
| 0.5 | **The 8 lifts as 8 lift files** (curl bar, curl dumbbell, hammer, lateral raise, shrug, press bar, press dumbbell, upright row), solved, rendered with `animate.py`'s renderer. **Plus one new lift in 5 lines** (front raise). Plus the same files solved on 4 extreme skeletons (numbers only, no render, until those bodies exist in 3D). | all checks pass. **STOP 1: the page** (below). | 1 day |
| 0.6 | Live-look test (can run beside 0.3 to 0.5): the track file format; M04's parts drawn live with the LIGHT + DETAILS rule, first in node on the PC, pixel-compared with Blender's frame; then one lift in the test app on the phone, with the frame time measured | **STOP 2:** side by side picture + ms per frame. Owner decides: live, live without cast shadows, or fall-back. | 1 to 2 days |

**The first thing the owner can SEE (STOP 1):** one page. For each of the 8 lifts: left the hand-keyed animation, right the engine's, playing in step, at 4 angles (0, 45, 90, 135), with the check numbers under each. Below: the front raise, which nobody keyed, with its 5-line file shown next to it. Pass rule: the engine version is as good or better on at least 6 of 8 by the owner's eye, and all automatic checks pass. If it is worse on 3 or more: stop, and we talk before anything else is built.

Phase 0 total: about 4 to 5 days.

### Phases 1 to 7

The order: what needs the least new engine first, then by how many lifts it opens. Inside a phase, moves go by the app's own `rank` (most common first), so the top lifts (bench press, squat, shoulder press, push-up, curl, row) come early.

| Phase | What is new in the engine | Props | Lifts opened | Running total | Time | STOP page shows |
|---|---|---|---|---|---|---|
| 1 Standing arm lifts, free weights and bands | families triceps; kettlebell, EZ bar, band line; modifiers width, hand, side | none | 72 | 72 (14 %) | 2 days | 24 moves on M04, all variants on switches |
| 2 Bench and seat | presets seated, lying_bench, lying_floor (arms only); contacts hips and back; angle modifier | bench, posts (rack) | 88 | 160 (30 %) | 3 days | bench press family first, then the rest |
| 3 Legs and leaning torso | leg solve with planted feet; balance; waist lock; families squat, hinge, split, leg joint (free); preset standing_bent; toe-edge contact | box | 110 | 270 (51 %) | 5 days | squat and deadlift first: the two that prove balance |
| 4 Cables and machines | handle on a line; machine arcs; sled | cable column, lever machine, sled | 103 | 373 (70 %) | 4 days | pushdown, pulldown, cable row, leg press first |
| 5 Body moves on hands and bars | hands as the fixed end; presets on_hands, hang, support; families press_body, pull_body, holds | posts (pull-up, dip), wall | 79 | 452 (85 %) | 4 days | push-up and pull-up first |
| 6 Floor and trunk | waist as the mover; family trunk; preset face_down; bridges | mat, ball | 43 | 495 (93 %) | 3 days | crunch, sit-up, glute bridge first |
| 7 Dynamic and odd | family sequence; flying root; walk and run loops | | 38 | 533 (100 %) | 4 days, or generic poses | jump squat, burpee; cardio per question 4 |

Each phase has the same steps: (a) Fable's brief with the family rules and pass numbers; (b) Sonnet builds the family and props, solves M04; (c) checks; (d) STOP: owner page; (e) fixes; (f) solve on all 50, the wonky list (lift x body pairs that fail a check or needed a relax); (g) STOP for the wonky list only if it is long.

Beside the phases, two work lines that are not the engine:
- **Bodies:** the other 49 bodies in 3D, by rule (needed for renders and the app). Size unknown until one more body is tried; a test with 3 extreme bodies should come right after phase 0.
- **App:** after STOP 2, the player and the live drawing in Flutter, behind the test app only (`com.alex.pumplex`), one lift first. Then lifts flow in phase by phase with no new app code: a lift is data.

Total: about 5 to 6 weeks of working days for the engine and all families, if the looks go well. Phases 1 to 3 (half of all lifts, and most of the top 30) are about 2 weeks after phase 0.

---

## 6. Risks and open questions

### Risks

| Risk | How bad | What we do |
|---|---|---|
| **Short arms, wide shoulders.** Hands can not meet in front. Many lifts want that. | high: 40 to 60 lifts may look odd | reach rules (2c) + the report. Question 1. |
| **The live look does not match Blender's.** | high for the app path | tested in phase 0 (step 0.6), before any family is built on it. Fall-backs in section 3. |
| **One torso block.** Crunches and sit-ups bend at one waist joint. May look like a hinge, not a curl of the spine. | medium, 42 trunk lifts | try it in phase 6 on the crunch. If poor: split the torso into chest and belly (art work on 50 bodies). Question 2. |
| **49 bodies do not exist in 3D yet.** | medium: blocks the app, not the engine | own work line, test 3 bodies early. |
| **The solver picks an odd but legal pose** (a twisted arm that still reaches). | medium | seed poses, the natural-pose wish, the flip check. We already met this (upright row "twisted branch") and beat it with a seed. |
| **Props hide the lifter.** A bench press from the front is a bench end and two feet. | medium | camera per lift, and the "visible" check. Question 3. |
| **Fat and muscular bodies clip** where M04 does not (belly and bar, thighs and each other). | medium | checks on 5 extreme bodies; the solver's "no part inside another" wish moves the path a little per body. |
| **Scope.** 144 files and 14 families is a lot of looking for one owner. | medium | inside a family, the owner sees the 3 to 5 top moves in full; the rest on a contact sheet (start, mid, top). |

### Questions for the owner (only these)

1. **Short arms.** When hands must meet (goblet squat, rope pushdown, close grips), which do you accept: (a) the object gets wider and the hands stay apart, (b) the arms may stretch a few px in those frames, (c) all arms get longer for good (the "+4 px" from the press research)? I would show (a), (b) and (c) on one page with 3 lifts, in phase 1.
2. **Trunk.** One waist joint for crunches, as built now, and we look in phase 6? Or split the torso now, while the 49 other bodies are still to be built (cheaper now than later)?
3. **Camera.** One fixed angle per lift, chosen by us (side for bench and squat, front or 3/4 for curls)? Or may the user turn the lifter with a finger? Live drawing allows both. Fixed is less to check.
4. **Cardio machines and the 10 odd moves.** Generic loop without the machine, a still lifter, or skip?
5. **Order.** The plan goes by "least new engine first". The other choice is "top lifts first" (bench press, squat, push-up, pull-up in the first two weeks), which builds bench, legs and hanging early and leaves many easy lifts for later. Which do you prefer?
