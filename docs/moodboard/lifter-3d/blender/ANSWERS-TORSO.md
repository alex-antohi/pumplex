# Torso split: do we need it, how, for which moves

Date: 9 Dec 2026. Thinking only. Nothing built, no model or move changed, no commit.
Read: `assets/exercises/exercises.json` (533 lifts), `ENGINE-PROPOSAL.md`, `make_torso.py`, `make_lifter.py`, `torso_joints.json`, `torso_art.json`, `legs_joints_L-10.json`, `proportions.json`, `light_render.py`, frames in `frames_lifter_lightdetail_base/` and `frames_torso_lightdetail/`.

How sure this is:
- Lift counts: counted from the file by move name (`base`). Exact.
- Which group a move is in: my judgement of correct form. A few moves could sit one group up or down.
- Gap sizes: worked out from M04's depth profile in `make_torso.py`. Not rendered. The test page in section 5 is what proves the look.

## The answer, first

1. **Yes, split. But small: one cut, made by rule, no new drawing.** The torso becomes chest + belly. The shorts are already the pelvis. That gives a trunk of 3 blocks and 2 joints.
2. **38 lifts (7 %) need or gain from it.** 20 of them look wrong without it (crunches, side bend, back arch). 183 lifts need the opposite: a straight back. They are safe, because both spine joints are locked unless a lift opens them.
3. **Cut M04 under the lowest abs line** (between torso rows 25 and 26, frame y 72 | 73). All three abs rows and the vest edge stay whole on the chest. The belt stays whole on the belly.
4. **No cracks:** the belly gets a hidden neck of 7 rows that goes up inside the chest. When the chest tips, the neck shows on the open side. A hole can not open.
5. **Do it now.** It costs about 1 day on M04 and almost nothing per body if it is in the body builder before the other 49 are made. Later it costs a second pass over 50 bodies and a change of the app's part list.

---

## 1. Which lifts

### 1a. What we have today

| Block | Frame rows (y) | Joint below it |
|---|---|---|
| Torso (one block: shoulders, chest, abs, lower belly) | 47 to 84 | waist pivot at y 83 (the belt) |
| Shorts (= the pelvis) | 83 to 101 | hips at y 101 |

So the "one waist pivot" sits at the belt. The torso above it is one stiff plank, 38 rows long. With the pelvis as root (already in the engine proposal) the body can fold at two places: hips and belt. The split adds a third place, in the belly.

### 1b. Group A: the spine must curve (38 lifts, 18 moves)

| | Lifts | Moves | Names (lift count) | Why |
|---|---|---|---|---|
| **A1. Looks wrong without the split** | **20** | 11 | Crunch 7 (floor, decline, machine, ball, cable, seated cable, standing cable), Cross-Body Crunch 1, Bicycle Crunch 1, Oblique Crunch 2, Tuck Crunch 1, Heel Touch 1, Side Bend 2, Back Extension 2, Superman 1, Back Bridge 1, Hollow Body Hold 1 | In a crunch the low back stays on the floor and only the ribs lift. With one belt joint the whole plank lifts: it is a small sit-up, not a crunch. A side bend with one joint is a stick that snaps at the belt. |
| **A2. Works with one joint, better with two** | **18** | 7 | Sit-Up 4, Jackknife Sit-Up 1 (the V-up), Reverse Crunch 3, Leg Pull-In 2, Hanging Leg Raise 3 (knee raise, leg raise, pike), Russian Twist 4, Wood Chop 1 | Sit-ups are mostly a hip fold. Pelvis-tilt moves (reverse crunch, hanging knee raise) use the belt joint we already have: the shorts tilt under a still chest. A twist at the belt alone does not crack. Two joints only make these rounder. |

Not in the app's list: cat-cow, roll-up. The V-up is there as Jackknife Sit-Up.

Small spine part, fine with one joint (12 lifts, not counted above): Lying Leg Raise 1, Ab Rollout 3, Reverse Hyperextension 1, Prone Y-T-W Raise 1, Reverse Snow Angel 1, Ball Slam 1, Pullover 3, Burpee 1.

Two moves from the owner's list that I put on the straight side: **Bird Dog** and **Ab Rollout** (ab wheel). Correct form is a still, straight spine. The work is to stop it bending.

### 1c. Group B: straight back is the correct form (183 lifts, 52 moves)

The spine must NOT round. One fold at the hips (or none) is right.

| | Lifts | Moves | Names |
|---|---|---|---|
| B1. Hip hinge | 35 | 13 | Deadlift 6, Deficit Deadlift 1, Rack Pull 1, Romanian Deadlift 7, Sumo Deadlift 2, Good Morning 2, Pull-Through 1, Swing 3, Glute Bridge 5, Hip Thrust 2, Glute Kickback 3, Glute-Ham Raise 1, Power Clean 1 |
| B2. Bent over or leaning, arms work | 43 | 10 | Bent-Over Row 12, T-Bar Row 4, One-Arm Row 2, Rear Delt Row 3, Reverse Fly 7, Triceps Kickback 6, Seated Cable Row 5, Chest-Supported Row 1, Nordic Curl 2, Concentration Curl 1 |
| B3. Squats and split legs (torso leans, back straight) | 57 | 14 | Squat 13, Front Squat 3, Goblet Squat 2, Box Squat 1, Zercher Squat 1, Hack Squat 3, Lunge 19, Pistol Squat 2, Shrimp Squat 1, Step-Up 4, Cossack Squat 1, Jump Squat 2, Jumping Lunge 2, Thruster 3 |
| B4. Body is one straight line | 48 | 15 | Push-Up 20, Clock Push-Up 1, Push-Up to Side Plank 1, Pike Push-Up 2, Plank 3, Side Plank 1, Renegade Row 2, Inverted Row 6, Front Lever 4, Mountain Climber 1, Bird Dog 1, Dead Bug 1, Pallof Press 2, Flutter Kicks 1, L-Sit 2 |

### 1d. The whole list

| Group | Lifts | Share |
|---|---|---|
| A1 needs the second joint | 20 | 4 % |
| A2 better with it | 18 | 3 % |
| Small spine part | 12 | 2 % |
| B straight back | 183 | 34 % |
| The trunk does not move at all (curls, presses, raises, machines...) | 300 | 56 % |

The split is for 38 lifts. Crunch is rank 11 in the app, so it is not a rare corner.

---

## 2. How to split

### 2a. Two blocks or three

| Option | Blocks | Joints | Verdict |
|---|---|---|---|
| Today | torso, shorts | belt | crunch = small sit-up |
| **Chest + belly (recommended)** | chest, belly, shorts | chest joint (new), belt (exists) | this already is "chest + belly + pelvis": the pelvis block exists, it is the shorts |
| Chest + 2 belly blocks | 4 blocks | 3 joints | not needed at this size: the belly is 12 rows |
| Belly as a fan of thin slabs | chest, 4 to 8 slabs, shorts | bend spread over the slabs | the roundest. Keep as the fall-back if the fold of the 2-block version looks too sharp (variant on the test page). |

### 2b. Where the cut rows fall on M04's torso art

Torso picture: 52 x 38, row 0 = frame y 47 (cell y 31).

| Torso rows | Frame y | What is drawn there | Block |
|---|---|---|---|
| 0 to 4 | 47 to 51 | shoulder tops, neck | chest |
| 5 to 12 | 52 to 59 | chest, start of the centre line | chest |
| 13 | 60 | **vest edge / under-chest line**, full width | chest |
| 17, 21, 25 | 64, 68, 72 | **the three abs rows** | chest |
| 6 to 27 | 53 to 74 | centre line (2 px wide, upright) | crosses the cut. An upright line over a level cut stays joined. |
| 16 to 27 | 63 to 74 | side muscle lines (slanted) | cross the cut near their end. Fine. |
| **cut: 25 \| 26** | **72 \| 73** | plain cloth, right under the lowest abs row | |
| 26 to 35 | 73 to 82 | plain lower belly, 38 px wide in every row. Navel marks at rows 28 and 30. | belly |
| 36 | 83 | **belt / hem line** | belly |
| (37) | 84 | ink outline, not part of the solid | |

Why this row:
- No drawn mark is cut in half. Abs and vest edge ride on the chest, the belt rides on the belly.
- The fold falls right under a drawn line (abs row 25). The crease reads as that line.
- Rows 26 to 35 have the same width. The belly is a plain tube. A tube is the easy shape to extend and to bend.
- It is a landmark we already use: the narrowest band of the torso (cell rows 57 to 68 in `proportions.json`, the elbow target). The cut is the top of that band.
- Body sense: chest block 26 rows, belly 10 rows + belt. Like ribcage and loin.

Rule for the other 49 bodies: the cut is the top of the narrowest band below the chest. If a drawn level line lies within 2 rows, cut right under it. If the body has no narrow band (big bellies), cut at 2/3 of the torso height. One number per body, proposed by the script, checked on one contact sheet.

### 2c. The joints

Both pivots sit on the body's turning axis, about 3 px toward the back (the spine is at the back; to tune on the test page).

| Joint | Place (M04) | Forward | Back | Side, each way | Twist, each way |
|---|---|---|---|---|---|
| Chest joint (new) | frame y 73 | 35 | 15 | 15 | 25 |
| Belt joint (exists as `waist_pivot`) | frame y 83 | 25 | 10 | 12 | 10 |
| Both together | | 60 | 25 | 27 | 35 |

The sums match the one-joint limits in ENGINE-PROPOSAL 2a (60 / 25, 30, 40). Values are textbook shares from memory, to tune by eye.

Who uses what:

| Move | Chest joint | Belt joint | Hips |
|---|---|---|---|
| Crunch | 30 to 35 forward | 0 to 10 | still |
| Sit-up | 20 | 20 | the rest |
| Reverse crunch, hanging knee raise | 0 to 10 | 25 (the shorts tilt) | fold |
| Side bend | 15 | 12 | still |
| Russian twist, wood chop | 25 twist | 10 twist | still |
| Superman, back extension | 15 back | 10 back | 10 to 20 back |
| Deadlift, row, squat, plank, push-up (all of group B) | **locked at 0** | **locked at 0** | fold |

Limits we accept: a Back Bridge needs far more arch than 25. It will look like a flat table, not an arch. One lift.

### 2d. No cracks: the hidden neck

A flat cut with two stiff blocks opens a wedge. For M04, at the cut 25 | 26:

| Bend | Gap that opens on the far side |
|---|---|
| chest 35 forward | 6.7 px at the back |
| chest 15 back | 3.3 px at the front |
| chest 15 to the side | 5.1 px at the side |
| belt 25 forward | 4.0 px at the back |
| twist | none (the cut faces stay flat on each other) |

Far too big to ignore. Three ways to close it:

| Way | How | Verdict |
|---|---|---|
| **Hidden neck (recommended)** | The belly tube continues 7 rows up, inside the chest. Same shape as row 26, kept 1 px inside the chest so it never shows at rest. When the chest tips, the open side shows the neck: a real lit surface in belly colour. The same at the belt: the belly continues 5 rows down inside the shorts (the shorts are wider and deeper, so it is hidden). | Simple. One extra piece of mesh per block, made by rule. The neck is taller than the biggest rise (6.4 px), so a hole can not open. This is the trick the head already uses (neck in a socket). |
| Fan of slabs | The 10 belly rows become 4 to 8 thin slabs, each 1 row thicker than shown so they overlap. Each slab turns a little more than the one below. | Roundest. More parts for the app (16 becomes 20 or more). Fall-back. |
| Bending mesh (skinning) | One mesh, corners move with weights. | Not for us. The app draws stiff blocks. Cubes would shear. |

On the closing side nothing is needed: the chest slides over the belly and hides a few belly rows. That is what a real crunch does.

### 2e. LIGHT + DETAILS

| Topic | Rule |
|---|---|
| Rest pose | Must be the same picture as today, all 24 angles, 0 px different. This is the pass test of the build. |
| Smooth normals (LIGHT) | Work them out on the whole torso first, as today. Cut after. Then there is no light seam at rest. The neck rows get the normals of the tube they copy. |
| Bent pose | The chest's normals turn with the chest. So the light steps at the fold. That is right: it is a fold. The chest also casts its shadow on the belly (Blender does this by itself). |
| Drawn marks (DETAILS) | Sort marks from shade on the whole torso first, as today. Each mark stays on its own cube. The cut runs between two rows, so no mark is split. |
| Neck rows | Plain cloth, mid tone. Only the centre line may be carried on (2 px). No other marks. |
| Ink | The Blender render inks only the outer outline. Good: no line appears between chest and belly. The older box renderer (`lifter3d.mjs`) inks between boxes: chest and belly must count as one box for ink there. |
| Outfits (palette layers, D203) | They are the same rows of the same cell. They are cut at the same row. No outfit art changes. |
| Side and back colours | They are made by rule per row in `make_torso.py`. They follow the rows. Nothing new. |

---

## 3. Cost

### 3a. Art per body

| Item | Cost |
|---|---|
| New drawing | **none** |
| Cut row | 1 number per body, proposed by rule |
| Hidden necks | by rule, from the row at the cut |
| Looking | one contact sheet of 50 torsos with the cut line drawn on it |

The real per-body work is something else, and it is there with or without the split: `make_torso.py` has M04's row numbers written into it (depth per row, shoulder blades, under-chest line, side shades). The 49 other bodies need those as per-body landmarks anyway. The cut row is one more landmark in that same table.

### 3b. Engine

| Change | Size |
|---|---|
| `joints.json`: one more joint, 3 numbers. A pose goes from about 40 to 43 numbers. | tiny |
| Chain: pelvis > belly > chest > head and arms. (Today head and arms hang on the torso.) | small |
| Coupling rule "trunk lean is shared": hips first, then belt, then chest. Both spine joints locked by default. | small, already planned for one joint |
| New check for group B: both spine joints are 0 in every frame. | tiny |
| `make_torso.py`: write 2 meshes + necks. `make_lifter.py`: one more level in the tree. Part lists in `animate.py`. | half a day |
| App: 15 parts become 16. Track files: 3 more numbers per pose, dropped when they never change (most lifts). | tiny if in before the app player is built |
| Old solved moves | stay valid. Chest joint = 0 gives today's body exactly. |

About 1 day for M04 with the test page.

### 3c. Now or later

| | Now (before the 49 bodies) | Later (after the 49 bodies, or in phase 6) |
|---|---|---|
| Body builder | the cut is one more landmark in the first pass | a second pass over 50 bodies: re-run, re-look |
| Outfits and layers | cut once | re-cut and re-check per body and outfit |
| App part list and body data | 16 parts from day one | a format change after bodies and tracks are baked |
| Solved lifts | nothing to redo | nothing to redo (old tracks stay valid) |
| Risk | 1 day spent before the crunch is animated | the crunch test in phase 6 says "split", in the middle of other work |

Later is not a disaster, because every body is made by script. But now is clearly cheaper: the split rides for free on work that must be done anyway. And the answer in phase 6 is already known: 20 lifts can not look right with one joint.

---

## 4. Recommendation

1. **Split the torso into chest + belly, by rule, with a hidden neck.** Shorts stay the pelvis. Two spine joints.
2. **Both spine joints are locked by default.** Only the trunk family and a few named lifts open them. Group B (183 lifts) gets a check that they stay at 0.
3. **Do the geometry now on M04, and put the cut in the body builder** before the other 49 bodies are made.
4. **Animate the trunk lifts in phase 6 as planned.** The split does not move the plan. It only removes question 2 of the engine proposal.

## 5. The test page (the STOP before anything else is built on it)

One page, M04, LIGHT + DETAILS, 4 angles (0, 45, 90, 135). Variants on switches:

| Switch | Values |
|---|---|
| Trunk | A: one block (today). B: chest + belly with hidden neck. C: belly as a fan of slabs. |
| Cut row (for B) | under abs row 21 (y 68 \| 69), under abs row 25 (y 72 \| 73, recommended) |
| Pose | rest, crunch top, sit-up top, side bend, twist, back arch, deadlift bottom (spine locked) |

Pass rules:
- Rest pose of B and C = today's picture, 0 px different at all 24 angles.
- No hole and no see-through pixel in any pose at any angle.
- The abs rows, vest edge and belt are whole in every pose.
- Owner's eye: the crunch reads as a crunch, the deadlift back is a straight line.
