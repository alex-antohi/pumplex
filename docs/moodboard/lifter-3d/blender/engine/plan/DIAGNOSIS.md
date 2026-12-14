# Lift engine: diagnosis of the failed round, and the plan

Planning only. No engine file, lift file, track or picture was changed. Everything here is numbers from `fk.py` on the skeletons (M04 and the extremes F00, M44, M00, F44).
Nothing was rendered: nobody has LOOKED at the new press path or the new row grip yet. The numbers say they are possible, not that they are pretty.

Scripts (all in `engine/plan/`, read-only, run with `blender -b -P engine/plan/<name>.py`):

| Script | What it measures |
|---|---|
| `exp0_dump_tracks.py` | The failed round's tracks, frame by frame |
| `exp1_baseline.py` | The failed tracks and the `.bak` solver, measured without Euler angles |
| `exp2_time.py` | Where the solve time goes |
| `proto_ik.py` | PROTOTYPE: the arm solved in closed form (one free number). Self-test against `fk.fk` |
| `proto_rep.py` | PROTOTYPE: a whole rep as one path (table + cheapest connected path), re-timing, face-hidden measure |
| `exp3_press.py`, `exp3b_face.py` | Press geometry, the routed bar path, the lockout seen from the side |
| `exp4_upright.py`, `exp4b_…`, `exp4c_…` | Upright row grip: what the wrist must do, which limit blocks |
| `exp5_balance.py` | Centre of mass over the feet, and the ankle lean that corrects it |

## 0. Three findings that change the picture

1. **The "last good" solver was never free of flips.** `solve_before_clearance.py.bak` on the old flat lift files (`lifts_flat/`), 12 frames:
   press_bar turns the upper arm 88 deg in ONE frame and the elbow 66 deg; upright turns the shoulder 63 to 68 deg in one frame (at u = 0.5).
   The old check said 0.65 for press_bar and 0.59 to 0.62 for upright (pass) because it is a RATIO of speed changes to the peak speed, on Euler angles. A big jump with a big peak passes. At 24 frames the same solver gives 0.73 to 0.80 on these lifts.
   So the clearance round did not create the flips. It made an old fault visible.
2. **The `.bak` does not run on today's lift files.** `families.json` now has elbow wishes without `fwd` / `up`; the `.bak` stops with `KeyError: 'fwd'`. Step 0 of the plan has to deal with that.
3. **The step check must stop using Euler angles.** The same shoulder pose has two sets of angles (flex f, abd a, twist r) = (180 - f … , a + 180, r + 180). A track can switch between them with no visible move, or be pinned by a limit that only exists in one of them (see 3c). The honest measure is the world turn of each arm block between two frames.

Numbers of the failed round, M04, measured without Euler angles (`exp1`):

| Lift | Biggest turn of an arm block in one frame | Elbow step | Forearm twist step | Fist step |
|---|---|---|---|---|
| press_bar | 68 deg | 82 deg | 62 deg | 7.2 px |
| press_db | 52 | 63 | 48 | 8.0 |
| upright_safe / ref | 78 / 85 | 20 | 24 / 27 | 4.8 / 4.7 |
| curl_bar, hammer, raise, front_raise (clean lifts) | 16, 17, 15, 12 | 15, 16, 0, 0 | 0 to 15 | 6.6 to 8.0 |

---

## 1. PRESS geometry

### Can M04 put the upper arm beside the ears at lockout?

**From the side: yes. From the front: no, and no joint limit is the reason.** It is the proportions (`exp3` part A):

| Body | Shoulder joint from the middle | Head half width | Gap arm to head, front view, arm straight up | Lean-in needed to touch the ear | Arm (to the wrist) | Fist over the head top, no shoulder rise / with the 6 px rise |
|---|---|---|---|---|---|---|
| M04 | 34.5 px | 11 | 15 px | 31 deg | 38 | 2.6 / 8.6 px |
| M44 | 39.5 | 17 | 12 | 26 | 38 | 1.4 / 7.4 |
| F44 | 33.5 | 15 | 10 | 25 | 40 | 7.7 / 13.7 |
| F00 | 18 | 10 | 3 | 9 | 43 | 14.3 / 20.3 |
| M00 | 19 | 12 | 2 | 6 | 43 | 12.3 / 18.3 |

- Shoulder flexion 180 and abduction 180 are enough to point the arm straight up. They do not block.
- The scapula coupling does not block and does not help: the solver never sets `upward_rotation` (it is missing from `arm_pose`), and in `fk.py` that turn pivots ON the shoulder joint, so it cannot move the joint toward the head. Only the 6 px rise moves the joint (up). That rise is what gives the lockout its height: 2.6 px over the head without it, 8.6 px with it.
- Front view, M04: to touch the ear the arm would lean in 31 deg, which puts the hands 0.37 shoulder widths apart. The press grip is 1.25. So with the front view the owner likes (wide grip, arms in a narrow V) there is always a gap of about 15 px between arm and head. "Beside the ears" can only be a SIDE view rule.
- Side view, M04: the arm is 16 px deep (y -8..8), the head 24 px (y -13..11). An arm straight up from the shoulder joint leaves only the front 5 px of the face free. That is why the face disappears at lockout.

### What frees the face at lockout (`exp3b`, M04, share of the front half of the head side not hidden by the near arm)

| Lockout | Face free |
|---|---|
| Bar 1 px behind the shoulder joint, nothing else | 30 % (3 to 4 px strip) |
| Bar 3 px behind the joint + shoulder blade 3 px back (retraction) | 51 % |
| The same + head 8 deg FORWARD ("through") | 69 % |
| The same + head 12 deg forward | 78 % |
| The failed round (head 4.5 deg BACK at the top, 20 to 22 deg back just before) | 47 % at the top, 2 to 20 % in the frames around it |

So the lockout rule is: bar over the back half of the head (fist 6 px behind the rest shoulder line), blades back 3 px, head 8 deg forward, elbow bend 8 to 10. Tilting the head BACK hides the face; it was the wrong tool.

### The right side-view path of the bar

Built from landmarks of the body, not typed numbers (`press_goals` in `exp3_press.py`):

1. Start: on the collar, fist 1.9 px in front of the chest (as today). M04: y -16.9, z -35.2.
2. Straight up, in front of the face. The line is `min(start y, face front - bar radius - 1.5 px)`. M04: y -16.9, the bar keeps 2.1 px from the face.
3. A round corner over the brow (7 px), starting when the bar is `bar radius + 1.5 px` over the head top.
4. Back and up to the lockout: 3 px behind the shoulder joint. The HEIGHT is not typed: it is the highest point this arm reaches with 8 deg left in the elbow. M04: fist z +3.6 = 8.6 px over the head.

M04: path 55 px, bar never closer than 1.16 px to the head box, with the head NOT moving while the bar passes (GymStreak's head does not move either; a test with 8 deg back gained nothing: 15 of 24 frames either way).

Solved with the prototype (one free number per frame, whole rep as one path, 24 frames, tempo 0-7-1-8-0):

| | Failed round | Prototype, M04 | F00 | M44 | M00 | F44 |
|---|---|---|---|---|---|---|
| Biggest block turn per frame | 68 deg | 24.5 (20.2 with up = down = 8) | 23.4 | 26.9 | 24.7 | 22.9 |
| Fist step per frame | 7.2 px | 9.05 (8.34) | 8.76 | 9.21 | 8.92 | 9.93 |
| Speed jump (on block turns) | 0.96 | 0.47 | 0.55 | 0.54 | 0.51 | 0.48 |
| Fist off its goal | 0.68 px | 0.000 | 0.000 | 0.000 | 0.000 | 0.000 |
| Bar to head, smallest gap | (head yielded 20 deg) | 1.16 px | 1.05 | 2.19 | 0.96 | 2.30 |
| Forearm lean from vertical, side view, while the bar is beside the face | up to 42 deg | 12 | 24 | 22 | 19 | 16 |
| Face free at the lockout frames | 0.47 | 0.54 | 0.92 | 0.51 | 0.91 | 0.60 |
| Face free, low half of the rep (worst frame) | 0.67 | 0.80 | 0.86 | 0.54 | 0.92 | 0.83 |
| Frames with the face under 40 % free | 10 of 24 | 9 | 2 | 8 | 4 | 7 |
| Joint limit excess (soft limits in the prototype) | 0 | 0.0 | 9.5 | 1.4 | 11.9 | 0.7 |

Face numbers: the failed round column is the mesh check of `checks.py`; the prototype columns use the part boxes (`proto_rep.face_visible`), arm only. They are close, not identical.

Honest limits of this result:
- **The face IS hidden for 3 to 5 frames each way, on every solution.** The near arm (16 px deep) has to cross the face (24 px deep) when the bar goes from in front of the face to over the head. No path avoids it. The rule "face readable" has to be: readable in the low half and at the lockout, hidden only while the arm crosses.
- F00 and M00 go 9.5 and 11.9 deg past the shoulder twist range, because the prototype treats limits as a strong wish. The builder must make them hard (step 4). The thin bodies will then take more forearm lean.
- With plain limits (+-90) on M04 the excess is 1.6 deg and the side lean in the face-pass frames grows from 12 to 17 deg.
- The cost weights were tuned by hand on M04 in one sitting.

### Hard rule or wish

| Hard (never broken, reported if impossible) | Wish (in this order) |
|---|---|
| Fist on the path; bar level, rigid, x fixed (front view = a straight vertical line, as now) | Forearm vertical from the side while the bar is beside the face (14 deg or less on M04) |
| Bar never inside the head or chest (1 px gap; chest may be touched for u < 0.3) | Forearm leans in about 10 deg from the front (the front view the owner likes; 20 at most = wrist limit) |
| Hand's handle axis on the bar | Lockout: bar 3 px behind the shoulder joint, blades 3 px back, head 8 deg forward |
| Joint limits; elbow never straighter than 8 deg (the goal comes from the reach) | Head still while the bar passes (0 deg back; 6 at most if the owner wants it) |
| Elbow below the hand | Forearm twist near its easy middle |

---

## 2. UPRIGHT ROW grip

### What the hand does on a real bar

The bar is rigid and lies left-right. The fist wraps it, so the hand's handle axis lies ON the bar. From that, with a rigid hand (`proto_ik.py`, exact):

- **Wrist ulnar deviation = the forearm's lean toward the middle, seen from the front.** No other joint can take it. (Turning the forearm keeps the handle axis at 90 deg to the forearm; bending the wrist turns the hand round the handle axis itself.)
- Wrist flexion is free: the hand may turn round the bar. In a row the hand hangs under the wrist, so flexion = the forearm's forward lean (20 to 45 deg), knuckles down.
- Real top position: elbows out and above the hands, forearms hanging down and in about 45 deg (GYMSTREAK-REF), wrists bent both ways, at their limit. That is why real upright rows hurt wrists.

### Is the check measuring the wrong thing? No. The solver aimed at the wrong thing.

- `grip_roll_error` compares the hand axis with the world X axis. For a bar that IS the bar axis. The 46 to 48 deg were real: the fist sat 39 to 42 deg skew on the bar (`exp4`).
- The solver aimed at "X, made perpendicular to the forearm". That is what a straight wrist can reach, not where the bar is. With the forearm leaning in 58 to 59 deg, that target is itself far off the bar. The open wrist then used only 19 to 20 of its 30 deg (weights).
- Where the check IS wrong: free dumbbells with a neutral grip. Hammer 132 deg and raise 75 deg are false alarms. In a hammer curl the handle turns with the forearm (it is vertical at 90 deg of elbow bend); no world axis describes it.

### The definition, for every grip

Two handle rules. The lift's implement picks one, a family may override it:

| Handle rule | Used by | Target (hard) | Check |
|---|---|---|---|
| `bar_axis` | Every bar. Press with dumbbells ("two handles on one line"). Front raise. | Hand's handle axis = the line through the two fists (X in the chest frame). over: thumbs toward each other. under: thumbs out. The wrist takes the forearm's lean (deviation), inside the family's wrist limits. | Angle between the hand axis and the real bar line `fist_R - fist_L`: 2 deg or less |
| `forearm` | Free dumbbells: curl, hammer, lateral raise | Forearm twist = the grip's value (over -80, neutral 0, under +85), wrist straight. Where the handle points in the world follows from the arm. | Twist within 10 deg of the grip value; wrist within the straight-wrist limits |

### What M04 can and cannot do (`exp4c`, top pose, hand exactly on the bar)

Highest elbow that stays inside the limits (wrist ulnar 30, flexion 55, forearm twist -80..0, elbow outside the shoulder):

| Grip | joints.json as it is | Wrist ulnar opened to 45 |
|---|---|---|
| 0.96 shoulder widths (today) | **No elbow place at all** | Elbow 8 to 9 px BELOW the fist, 10 px out |
| 1.15 | Elbow 6 to 8 px below the fist, 12.7 px out | Elbow level with the fist (-0.7 to -2), 16.7 px out, forearm leans in 43 |
| 1.30 | Elbow 0.7 to 2.2 px ABOVE the fist, 18 px out, forearm leans in 29, ulnar 29 | Elbow 6.5 to 7.8 px above, 19 px out |

- The limit that blocks is the wrist's ulnar deviation (30 deg). Shoulder twist and forearm twist do not matter here.
- Cause: the wrist sits 31.6 px from the middle at grip 0.96, the shoulder at 34.5, and the upper arm is only 19 px. An elbow "out to the side" is at once 45 to 60 deg of forearm lean.
- The failed round asked for elbows 15.6 px out with the hands at 0.96: lean 58 deg. Not reachable by any overhand grip.

**So "normal overhand grip + elbows above the hands + hands at shoulder width" does not exist on this body.** The owner has to pick (rule: show all variants):

- V-wide: grip 1.30. Correct grip, elbows level with or just above the bar. The short bar (80 px) is too short for it (hands at +-45): use a 100 px bar.
- V-wrist: grip 1.15 and a cartoon wrist (ulnar 45 in the row family only). Elbows level with the bar, forearms converge 43 deg (closest to the reference look).
- V-low: grip 0.96 to 1.05, real wrist. Elbows stay 8 to 10 px under the bar. Reads as a high pull, not as an upright row.

The elbow height at the top must be a RESULT of the grip rule, never a typed wish that can fight it.

---

## 3. The arm FLIPS

Causes, by weight (all visible in `exp0` / `exp1`):

a. **Wishes that switch on and off along the rep.** Row: the elbow wish exists only from u = 0.5. At u = 0.5 the solver jumps from "elbows back" (flex -20, abd -2, twist 9) to "elbows out" (flex 1, abd 46, twist 52): 61 to 78 deg in one frame, in the `.bak` AND in the failed round. Press: the elbow wish ends at u = 0.8, the lockout weight starts at 0.7, the forearm wish fades by 0.8.

b. **Goals on the edge of the reach.** The last 2.3 px of reach cost 40 deg of elbow (reach = 38 x cos(bend / 2)). The path asks for a full reach from u = 0.85. Elbow 82 to 0 deg in one frame (failed round), 66 to 1 (`.bak`).

c. **A limit that is wrong for this angle set.** `rot_range` shrinks the shoulder twist to +-35 overhead. But a normal press needs about 90 deg of outward twist in these angles (prototype: -81 to -99 with the arm at 90 to 128 deg). The failed round has the twist pinned at -35.0 in frames 8, 9 and 14 (the `.bak` at 24 frames: 7 frames in a row), and the forearm twist does the rest: -37, +22, +50, +65 (62 deg in one frame, and a forearm turned palm-up in an overhand press).

d. **A grip target that cannot be met** (section 2), weighted against the elbow wish: two valleys, the solver changes valley.

e. **Clearance as `max(0, …)` terms.** Kinks in the cost; with the head as a new unknown the cheapest answer was "head back 20 deg", not "bar round the head".

f. **Starting each frame from the last one does not help** when the valley the last frame sat in ends. That was already in the `.bak` (warm start + a 0.04 weight).

g. **The check was blind** (finding 1), so none of this showed before.

The solver change that prevents them (`proto_ik.py`, `proto_rep.py`; self-test: 684 random poses, fist error 6e-14 px against `fk.fk`):

1. **Solve the hard things exactly, not by weights.** Given the shoulder slide, the fist goal and the handle axis, the arm has ONE free number: the swivel (where the elbow hinge points). Elbow bend, shoulder angles, forearm twist and both wrist angles follow in closed form.
2. **Solve the rep as a whole path.** Sample the half rep finely (41 samples), try 72 swivel values per sample, fill a table of costs (wishes + limits), and take the cheapest CONNECTED path through the table (dynamic programming; the step between neighbours costs elbow travel and twist change). No starting guess, no valley to fall out of.
3. **Goals from the reach** (lockout height = what the arm reaches with 8 deg of bend).
4. **Shoulder angles written out on the branch nearest the previous frame**; limits tested on both branches.

One warning from the row test: a whole-path search turns a flip into a fast sweep, it does not remove the reason. With today's row goals (not reachable inside the wrist limit) the prototype swept the wrist through 56 deg of deviation in 5 frames. The goals must be feasible first (section 2), and limits must be hard in the table.

---

## 4. TIMING

- **The 5 px rule cannot hold at 24 frames.** Up phase = 24 x 7/16 = 10.5 frames. Even the gentlest ease has a peak of 1.33 x the mean speed. So any fist path longer than 5 x 10.5 / 1.33 = 39 px fails: curl 52 px, press 50 to 55 px, raise 61 px. Only the row (34 px) and the shrug pass. 5 px needs about 40 frames per rep.
- Measured on the press prototype: 24 frames: 9.05 px / 24.5 deg (8.34 / 20.2 with up = down = 8). 30 frames: 7.5 px / 19.6 deg. 36 frames: 6.6 px / 16.4 deg.
- **Rule proposed for 24 frames per rep:** fist step at most 0.25 arm lengths (M04: 9.5 px), biggest block turn at most 25 deg per frame, speed jump at most 0.6 (measured on block turns). The clean lifts sit at 6.6 to 8 px and 12 to 17 deg today. If the owner wants about 6.5 px: 36 frames. That is her call; it costs 50 % more frames in the app.
- **Ease shape:** a trapezoid with sine ramps. Speed 0 at both ends, 25 % ramp in, constant, 25 % ramp out, no kink. Peak = 1.33 x mean (smoothstep: 1.5). Down longer than up (7 : 8). Hold: 1 frame curl / raise / press, 2 shrug, 0 row.
- **Apply the ease to the MOTION, not to u** (re-timing, `proto_rep.retime`): solve the path finely, measure the motion of each fine step (`max(block turn / 25 deg, fist travel / 9.5 px)`), place the frames at eased steps of that sum. This is what tames the lockout (a lot of elbow for little fist travel) without touching the path.

---

## 5. BALANCE correction

Measured (`exp5`), M04, centre of mass of body + load (load shares from `families.json`), no correction: press -6.5 .. +0.1, curl bar -8.5 .. -4.6, front raise -12.7 .. -3.6, shrug -4.9. Foot: toe -20, heel +9. Standing, no load: -0.9.

**The correction is one closed-form number per frame, after the arm solve:**

1. Lean the whole body by `theta` about the line through the two ankles: `pelvis.flexion_extension = theta`, `pelvis translate = (R(theta) - I)(pelvis joint - ankle point)`.
2. Turn both ankles back by `theta` (`dorsiflexion = theta`): the shoes stay flat and do not move. Measured toe slide: 3e-14 px.
3. `theta = error / (height of the centre of mass over the ankles)`, repeated 3 times (4 `fk` calls per frame). Error left: 0.00 px.
4. The arm goals live in the body's frame, so the arm solve is untouched; bar and body lean together.

**Which error:** not "back to the standing value" (that asks a 5 deg lean just to hold a shrug bar, and 12 deg in the front raise). Use a comfort zone on the foot with a soft edge: `err - band x tanh(err / band)`.

- Tested: zone centre = middle of the foot, band 12 % of the foot length. Press leans 0 to +2.7 deg (forward at lockout: the "through"), front raise -5.0 to +0.5 (back), curls -1.2 to +2.4, shrug 0. Extremes: press up to +3.7, front raise down to -6.7 (F00). Flaw: the standing pose itself (0.9 px behind the ankle line) gets about 2 deg.
- Proposed instead, not yet run: zone = from toe + 35 % to heel - 25 % of the foot (M04: -9.9 .. +1.8), soft edge 2 px. Standing, press, curls, raise, row, shrug need 0. The front raise leans back about 3 deg (2.9 px outside, centre of mass about 50 px over the ankles). That is the honest size of the effect with these loads.
- Limit 6 deg. If a lift needs more, report it (then the lift is too heavy for its path), do not add a second strategy yet.
- The check keeps its hard zone (toe + 15 % .. heel - 15 %) and gains: lean within 6 deg, lean step under 1 deg per frame, toe slide 0.

---

## 6. Solve time

Measured alone, one process (`exp2`): failed solver, press_bar, M04: **31 s** (the 70 to 300 s were 4 Blender processes at once, 5 bodies each, plus the mesh checks).

- 15 755 cost evaluations x 1.28 ms. `fk.fk` is 0.92 ms of that (the whole body, both arms, legs, centre of mass, for every small change of one arm angle). Clearance itself is only 0.20 ms.
- Why more evaluations than the `.bak` (11 s at 24 frames): 10 unknowns instead of 7; 22 different u values instead of 13 (the new tempo is not the same up and down, so no frame is shared); the kinks of the clearance terms keep the solver from settling, so it runs all 80 rounds with 6 tries each; 3 extra passes whenever the fist is more than 0.02 px off, which the clearance trade-off makes the normal case.

How to make it seconds:

1. No `fk.fk` inside the search: the closed-form arm needs 3x3 matrices of one arm only.
2. One table per half rep: 41 samples x 72 swivel values. Up and down use the same solved path (re-timing picks the frames), so the cost does not grow with frames per rep or with the tempo.
3. Clearance by construction (the path is routed round the boxes) plus one check pass over the frames (24 box tests = milliseconds).
4. Prototype as written: 6.3 s per lift and body (2.3 ms per arm solve, plain Python, 8 inner rounds for the hand). Solving all 72 swivel values at once with numpy arrays and reusing the hand direction of the neighbour should bring it under 1 s. Target in the plan: 3 s.

---

## 7. THE PLAN

Rules for the builder (Sonnet):

- One change per step. A step is done only when its test passes on M04 AND on F00, M44, M00, F44. If a test fails, stop and report; do not start the next step and do not "fix" it with a second change.
- **No full render, and no mesh check, before step 12 passes.** All tests before that are numbers from `fk.py` (seconds). One Blender process at a time.
- Tests go in `engine/tests/step<N>.py`; each prints PASS / FAIL per line with the number. Lift files stay short: every new value goes in `families.json`.
- Each step waits for the owner's OK only where it says "owner picks".
- Numbers below are from the prototypes on today's skeletons. "(M04)" = that body only; no mark = all five.

| # | Step (one change) | Pass test |
|---|---|---|
| 0 | **Restore.** `solve.py` := the `.bak` (keep the failed one as `solve_round2_failed.py.bak`). Only addition: an elbow wish part that the family leaves out is "not wished" (today's `families.json` breaks the `.bak` with `KeyError 'fwd'`). | All 10 lift keys solve on 5 bodies with no exception. Fist error 0.05 px or less, or a reach note. Under 15 s per lift and body at 24 frames (measured 1.5 to 11.3 s). Save the numbers as the baseline. |
| 1 | **Honest checks** (`checks.py` only, solver untouched): `turn_max_deg` (biggest world turn of upper arm / forearm / hand block between neighbour frames, loop closed), `fist_step_max_px`, speed jump on block turns, limits tested on both shoulder angle sets, grip check by handle rule (section 2), bar-to-head gap, face free at lockout / low half. | Run on the STORED tracks of the failed round, M04, and get: press_bar turn 68.4, elbow step 81.9, fist 7.21; upright_safe turn 78.1; curl_bar turn 15.8, fist 6.62; upright hand 42 / 39 deg off the bar; hammer and raise grip PASS (no more 132 / 75). All within 0.5. |
| 2 | **Drop the shrinking shoulder twist limit** (`rot_range`): plain +-90 from `joints.json`. | press_bar (M04): no frame with the twist sitting exactly on a limit that moves (was 7 frames at -35.0). Forearm twist step 25 deg or less (was 62). Curl, hammer, raise, front raise, shrug: every angle within 1 deg of step 0. |
| 3 | **Closed-form arm** as `engine/ik.py` (port of `plan/proto_ik.py`), not wired in. | 600 random poses per body: fist error under 1e-6 px, handle axis error under 1e-3 deg, elbow place under 1e-6 px, both shoulder angle sets give the same pose. 1 ms per call or less. |
| 4 | **Whole-rep path search** as `engine/rep.py` (port of `proto_rep.solve_path`), wired for `press_bar` only (family key `"solver": "path"`), on today's waypoints as they are. Limits HARD in the table (if no swivel value is inside, take the least excess and report it). | press_bar: fist error under 1e-6 px; turn 30 deg or less; elbow step 30 deg or less; limit excess 2 deg or less, every excess reported; the two halves of the rep use the same path. Time under 10 s. Other lifts: byte-equal to step 2. |
| 5 | **Frames placed by motion** (re-timing) + trapezoid with sine ramps, for the path lifts. | press_bar (M04): turn 25 deg or less, fist step 9.5 px or less, speed jump 0.6 or less (prototype 24.5 / 9.05 / 0.47). Extremes: turn 27, fist 10, jump 0.6. Rest frames at u = 0, hold frames at u = 1. |
| 6 | **Press path routed round the head**, as a family rule built from landmarks (section 1: face front, head top, reach with 8 deg of elbow), shoulder rise 0 to 6 px between u 0.15 and 0.65. Head scripted 0. | Bar to head 0.9 px or more in every frame AND every fine sample (M04 1.16). Bar to chest 0 or more, touching only for u < 0.3. No sample out of reach. Lockout elbow 8 to 11 deg. Fist 8 px or more over the head top (M04), 7 or more (M44). Forearm side lean while the bar is beside the face: 14 deg or less (M04), 24 (others). |
| 7 | **Press lockout recipe** (family values): bar 3 px behind the shoulder joint, blades back 3 px from u 0.6, head 8 deg forward from u 0.8. | Face free at the lockout frames 0.5 or more (M04 0.54; F00 0.92, M44 0.51, M00 0.91, F44 0.60). Low half 0.75 or more (M04), 0.5 (others). Frames under 0.4: 10 of 24 or fewer. Step 5 and 6 tests still pass. Front view: fist x constant, forearm lean-in 13 deg or less. |
| 8 | **press_db on the path solver**, handle rule `bar_axis` ("handles on one line"), its own waypoints kept (x moves out then in). | Same tests as 5, 6, 7 with the dumbbell samples (handle + plates) for the gap. Handles within 2 deg of one line. Inner plates never overlap. |
| 9 | **Grip rules by handle type** (section 2) in solver and check: `bar_axis` hard for bars; `forearm` rule for free dumbbells. Row family: wrist limits (flexion 55, ulnar 30), hand hangs under the wrist. Upright on the path solver, three variants V-wide 1.30, V-wrist 1.15 + ulnar 45, V-low 1.05. Elbow height = result. | Upright, each variant: hand within 2 deg of the bar in every frame (was 46 to 48). Limit excess 0. Forearm twist stays in -80..0. Turn 20 deg or less, fist step 7 px or less, jump 0.6. Top elbow relative to the fist (M04): V-wide +0.5 px or more; V-wrist -2.5 or more; V-low -11 or more. Hammer, curl_db, raise: twist within 10 deg of the grip value. **Owner picks the variant** from numbers + a still, after step 12. |
| 10 | **Clearance check for every lift** (check only, no solver term): gear samples against the body boxes, declared contacts allowed. Where a non-press lift fails, move its family path (as the curl's "clear" already does). | Every lift, every body: gap 0 or more everywhere, 1 px or more where no contact is declared. `yield` and `contacts` in `families.json` say who gave way. |
| 11 | **Balance correction** (section 5): ankle lean after the arm solve, comfort zone toe + 35 % .. heel - 25 %, soft edge 2 px, limit 6 deg. | Every lift, every body: centre of mass inside the hard zone, and inside comfort zone + 0.5 px. Toe and ankle move under 1e-6 px. Lean 6 deg or less, lean step 1 deg per frame or less. Standing frame: lean under 0.2 deg. Fist error in the body's frame unchanged. Front raise (M04) leans back 2 to 4 deg; press, curl, shrug under 1 deg. |
| 12 | **Shoulder blades and traps** (`lifter_base4`): (a) after the solve, set `upward_rotation` from the rhythm and take it off the abduction (`fk.apply_coupling` does exactly this); (b) `fk.fk` returns `trap_L/R = (M_chest, trap_bone(…))` and `blade_L/R = (M_chest, blade_bone(…), c)` from the scapula values (`traps/trap_fk.py`); (c) `checks.partmap('base4')`. | Fist, elbow and wrist move under 1e-6 px when the coupling is switched on. Rest pose: trap and blade matrices = identity. Shrug top: trap shoulder end up 6 px, neck end 0. Press top: blades back 3 px. `traps/crack_test.py` numbers as in TRAPS.md (seam 0.000). Centre of mass unchanged (the parts are cut from the chest). All earlier step tests still pass. |
| 13 | **Full numbers run**, then mesh checks, THEN render. All lifts x 5 bodies, numbers only; then the mesh checks on M04 (one Blender process); only when every line passes: render M04 and rebuild the check page. | Total solve time under 3 min for 10 lifts x 5 bodies (target 3 s each). Every check line of steps 1 to 12 passes, or is listed with its number for the owner. |

Not yet shown by a prototype (targets, to be confirmed by the step itself): the turn / fist / jump numbers of step 9 (the row prototype only ran with goals that are not reachable), the comfort zone of step 11 (the tested zone was the middle of the foot), the times of steps 4 and 13 (prototype: 6.3 s per lift and body).

Left open on purpose (owner's call, not the builder's):
- 24 or 36 frames per rep (section 4).
- The upright variant (section 2).
- Head back while the bar passes: 0 (proposed) or a small cosmetic tilt.
- Comfort zone size for balance (section 5).

## Thin bodies (round 3)

Scratch scripts and dumps: `plan/diag_thin/` (`d1` frame + sample dump, `d2` / `d3` cost maps, `e1`..`e8` experiments, `thinlib.py` helpers). No engine file was changed. Numbers are turn / fist px / jump / side lean.

### Findings

1. **M00's 39.3 deg** is between frames 3 and 4 of the rise (u 0.274 -> 0.336). Forearm block 39.3, upper arm 36.0, hand 7.0, fist only 3.26 px. It is a real pose change, not an Euler artefact: the swivel goes -30 -> +5 deg in 5 path samples (5.6 + 5.7 + 5.6 + 11.2 + 11.3 = 39.4), the elbows swing in front, then go back out to -55. The stored shoulder numbers do jump there (62.6 / 85.7 / -70.0 -> 93.0 / -33.9 / 25.2) but that is the same pose in the other answer; the turn metric uses world rotations and `pick_branch` is not fooled.
   The retiming turns the swing into a fail. `solve_rep` solves three times on three different grids. The frames are timed on path 2 (swing spread over u 0.255-0.350) and read from path 3 (swing squeezed into u 0.274-0.336, exactly one frame gap).
2. **F00** has the same swing (swivel -30 -> +5 -> -60). Jump 0.78 is on the way down, frames 19 -> 20 -> 21 (u 0.364 -> 0.307 -> 0.211): summed block turn 13.5 then 62. Lean 25 is because the swivel sits at +5..-5 for u 0.32-0.46, while the bar is beside the face; the forearm leans 20-21 deg there against 14-15 at swivel -35.
3. **Why the runs swing.** In the (u, swivel) table the legal area is cut by a diagonal ridge from (u 0.33, swivel 0) to (u 0.58, swivel -45). On M00 it is 17-21 deg high in the middle and 9-12.5 at the left end. Every path must cross it. With the 12 deg allowance two crossings cost almost the same: "right" (swing the elbows in front, then back) and "left" (elbows stay out, swivel -25 -> -55 steadily, which is what M04 does). One table node decides: M00 at (u 0.575, swivel -45) is 0.5 deg over and costs 658; the window ends at 0.58, so the next row jumps to 1195.
   So it is a tie between two different routes, not noise. Small changes flip all five bodies (`e1`): swivel at u 0.45 is M04 -35 or -5, M44 -45 or -5, F44 0 or -30, M00 -5 or -35. The 5 deg swivel notches and the three re-grids add the rest.
4. **Root cause: the limit test reads the second shoulder answer wrong.** The ridge is the gap between the two shoulder answers. In the second answer (flexion > 90) negative `abd` tilts the raised arm OUT and positive tilts it ACROSS the body: fk on M04, flex 120, elbow x is -7.1 at abd -45 and +6.4 at abd +45 (left side is x < 0). `limit_cost` applies [-45, 180] to it, so a raised arm may tilt out only 45 deg and may go 180 across. The poses on the ridge are just "arm up and out"; they need `abd` 9 to 21 deg beyond -45 in that answer (M00) and are otherwise inside every limit.
   With the range read as [-90, 45] for flexion > 90 the ridge is gone on all 5 bodies, the excess is 0.0 with NO allowance, and the swivel is steady (M00 -25 -30 -35 -40 -50 -55; F00 the same). The stored step 2 tracks of the other 9 lifts: 0 of 50 change their shoulder excess (`e6`).
5. **Thin bodies can do this press inside the limits.** No grip change, path change or per-body limit is needed. If the owner refuses the new reading, the fallback is step 2 below with the current allowance: M00 22.6 / 8.38 / 0.65 / 20, F00 22.4 / 8.40 / 0.54 / 24.9. Then the natural way out is a side lean limit of 26 for F00, not a wider grip.

### Measured (prototype in `plan/diag_thin`, engine untouched)

| Body | Now | Step 1: right reading, no allowance | + Step 2: one solve, continuous frames | + Step 3: straight ramps (jump) |
|---|---|---|---|---|
| M04 | 21.0 / 8.82 / 0.51 / 13 | 20.6 / 8.70 / 0.47 / 13.2 | 17.2 / 7.76 / 0.55 / 13.2 | 0.42 |
| F00 | 27.7 / 8.70 / 0.78 / 25 | 18.8 / 8.82 / 0.57 / 20.5 | 17.3 / 7.95 / 0.57 / 20.0 | 0.43 |
| M44 | 24.6 / 9.60 / 0.59 / 21 | 20.2 / 8.95 / 0.62 / 20.5 | 17.9 / 7.95 / 0.49 / 20.5 | 0.42 |
| M00 | 39.3 / 8.84 / 0.55 / 21 | 19.0 / 8.25 / 0.65 / 15.4 | 17.6 / 7.94 / 0.58 / 15.1 | 0.44 |
| F44 | 26.4 / 8.67 / 0.42 / 12 | 18.7 / 8.01 / 0.62 / 11.6 | 18.2 / 8.12 / 0.53 / 12.7 | 0.39 |

- Step 1 alone fixes turn, lean and excess. The jump stays at 0.57-0.65 because it sits in the first and last ramp frames: a sine ramp of 2.6 frames gives 0.49 by design, the limit is 0.6.
- Step 2 alone (old reading, allowance 12) already brings M00's turn from 39.3 to 22.6, which confirms finding 1.
- Steadiness after steps 1 + 2 (`e7`, 14 variants: nphi 144, side_deg 3 / 4, margin 2 / 4, w_turn 1 / 2.5, smoothing 2 / 5, OUT 75): turn 17.1-20.1, fist 6.8-8.5, no route flips. Tight spots: M04 lean 13.2 against 14, jump with sine ramps.
- Not fixed: the DP step cost is per sample, so `samples` 81 gives turn 20.0 and M04 lean 14.x. Keep 41.

### Builder steps (one change each)

1. **Right reading of the second shoulder answer.** One helper, e.g. `shoulder_excess(branch, rot_lim)`: abduction range (-90, 45) when the branch has flexion > 90, the joints.json range otherwise. Use it in `rep.limit_cost`, in `rep.pick_branch` (two identical copies exist in rep.py: keep one) and in `checks.limit_excess`. Remove `twist_allow` from families.json. Reference: `plan/diag_thin/e3.py`.
   PASS: 5 bodies turn <= 27, fist <= 9.5 (M04) / 10, lean <= 14 (M04) / 24, limit excess <= 2.0 with no allowance, twist used 0.0; after u 0.3 the swivel never moves back toward the front by more than 5 deg; jump <= 0.7 (reported only); step 6 gaps, elbow at top and reach still pass; the other 9 lifts byte-equal to step 2. Expected: the Step 1 column.
2. **One solve, continuous frames** (`rep.solve_rep`, retime branch only). Solve once on the even grid (41). Smooth the swivel and the hang along the path (3 passes of 1-2-1, ends fixed). Build a fine path of 4 points per grid step with `ik.arm_ik` at the interpolated swivel. Measure motion on it (same 18 deg / 8 px units), put the frames at the eased steps, and compute each frame with `arm_ik` at its own u and swivel. No second or third DP pass. `fine` = the fine path. Reference: `solve2` in `plan/diag_thin/e5.py`.
   PASS: step 1 limits plus jump <= 0.6, fist error < 1e-6, excess <= 2.0, elbow at top 8..11, head gap >= 0.9 on frames and fine path (the bar path does not change, only the swivel), solve < 10 s (prototype 2.1 s). Expected: the Step 2 column; elbow at top 8.3 / 9.1 / 8.1 / 9.1 / 8.9.
3. **Straight ramps** in `rep.trap` (constant acceleration: `v * x * x / (2 * e)` on the ramp, same ease 0.25). Optional, for margin on the jump.
   PASS: jump <= 0.5 on all 5, every other number equal to step 2. Expected: the last column.

---

## Load balance (round 4c): general standing rules

Planning only. No engine file was changed, nothing was rendered: nobody has LOOKED at this yet.

History. Round 4 offered the owner six ways for the body to give way: rejected ("the engine needs to understand how the body should move"). Round 4b gave one technique per family as typed joint shares: rejected ("a lifting moves engine, not files for everything"). This section replaces both. There are NO family numbers left for the body: one block of general rules for every standing lift, and the press layback comes out of them.

Prototypes in `plan/load_balance/` (run with `run.sh <script>.py`, which waits until no other Blender runs): `lb_gen.py` = the general rules on the cached arm tracks, 10 lift keys x 5 bodies, compared with round 4b (`lb_tech.py`, `lb_tech.json`), plus two new lifts. Logs `lb_gen.log`, numbers `lb_gen.json`.

All y values are px **from mid-foot**, + = toward the heel. At rest the ankle, hip and shoulder joints sit at +5.5. Comfort zone -4.4 .. +7.3 on every body (29 px foot).

### 1. The rules (one block `_standing`, 8 numbers, for every standing lift)

| Rule | What the engine does | Numbers |
|---|---|---|
| **R1 Knees soft, never locked** | A constant soft knee. Shin forward by half of it, thigh back by half: the hip stays over the ankle and drops 0.15 px. Shoe flat, ankle joint planted. | `knee` 10 deg, allowed 5 .. 15 |
| **R2 The support point stays over the foot** | Support point `P = s x load + (1 - s) x centre of mass (body + load)`. `s` says how much the load is CARRIED ON the skeleton: 0 while it hangs below the shoulder joint, 1 once it is `band` above it (read from the hand path, frame by frame). Reference = `s x mid-foot line + (1 - s) x the centre of mass of the rest frame` (pulled into the comfort zone). The body takes back the share `g` of P's travel from the reference. | `band` 0.2 arm lengths |
| **R2b Strictness comes from the load** | `g = k / (k + k0)`, `k` = the lift's load share. A heavier load is held closer. | `k0` 0.25 |
| **R3 Hips are the main hinge, ankles help** | Whatever shift the spine does not take: hips `hip`, ankles the rest (soft cap). The hip hinge closes the shift exactly. | `hip` 0.7; ankle cap 3 deg |
| **R4 The spine is braced; it leans only for clearance** | Clearance exists when the load is carried on the skeleton (`s`) but is held IN FRONT of the shoulder joint because the head or the chest is beside it (load not above the head top). Clearance offset `e` = that distance. The spine takes `min(back shift, e)`: upper back first up to its cap, then lower back up to its cap. Never forward. No clearance, no spine. | thoracic cap 6 deg, lumbar cap 2 deg; `margin` 6 px (fade above the head top) |
| **R5 The lower body moves less than the upper body** | It is the ORDER of R4 and R3 (top joint first = least mass moved), and a check: hip travel <= half the shoulder travel. | check 0.5 |

Smoothing as before: the five posture numbers of the 24 frames get 2 passes of 1-2-1 round the loop. The arm solve is not touched (arm goals stay in the chest frame); head gap is unchanged by construction.

Where the numbers come from (coaching rules, not measurements):
- Knee 10: "unlocked, not bent" is 5 to 15 deg; above 15 a press becomes a push press.
- `k0` 0.25: gives 0.67 for a bar press at half body weight (a real bar path wanders a few cm), 0.55 to 0.58 for curls, 0.39 for a light raise, 0.80 for a shrug at body weight.
- `band` 0.2 arm: at the press bottom the bar is 0.23 arm above the shoulder joint (carried on the shoulders); a curl's top fist stays below it (hanging from the arms).
- Spine caps 6 and 2: "chest up, ribs down": the upper back extends a little, the lower back is braced.
- Hips 0.7: a standing lifter sways from the hips first.

**How the press layback comes out, with nothing typed for the press:** the hand path starts with the bar above the shoulder joint, so `s` = 1: the bar itself must come over mid-foot (R2). It is 16.9 px in front of the shoulder joint with the chest and then the face beside it, so `e` = 16.9: the back shift is clearance, the spine takes it up to its caps (R4), the hips and ankles take the rest (R3). When the bar is above the head, `e` falls to 0, the spine straightens, and the forward shift under the bar is hips and ankles only. A curl has `s` = 0 all the way: no line, no clearance, a block counter-lean from hips and ankles.

**M04, press_bar, frame by frame** (`lb_gen.log`):

| Phase | u | s | e | Leg lean | Hip hinge | Lumbar / thoracic back | Bar | Hip px | Shoulder px | Head top px |
|---|---|---|---|---|---|---|---|---|---|---|
| bottom | 0.00 | 1 | 16.9 | -1.6 | -3.0 | 2.0 / 6.0 | -4.0 | +6.5 | +10.9 | +18.9 |
| bar at the face | 0.45 | 1 | 16.9 | -0.6 | -0.7 | 1.6 / 5.2 | -4.1 | +5.9 | +8.8 | +13.9 |
| over the brow | 0.58 | 1 | 13.0 | -0.4 | -0.4 | 1.1 / 3.8 | -4.2 | +5.8 | +7.9 | +11.5 |
| body comes under | 0.71 / 0.85 | 1 | 1.0 / 0 | 0.0 / +0.9 | +0.1 / +1.2 | 0.5 / 1.9 ; 0.1 / 0.5 | -1.8 / +1.9 | +5.5 / +4.9 | +6.8 / +6.2 | +8.1 / +3.6 |
| lockout | 1.00 | 1 | 0 | +2.4 | +3.8 | 0 / 0 | +4.0 | +3.9 | +3.7 | -5.0 |

Lockout stacked: bar +4.0, shoulder +3.7, hip +3.9 (0.3 px spread), spine 0. Head travels 24 px, shoulder 7.2, hip 2.6.

### 2. What a lift still has to say

**A lift file:** gear (`implement`: type, grip, width), its load (`load_share`), and its hand path where it differs from the family (`path` / `arc` / `route`, `variants`). Nothing about the body.

**What stays per family, and why:**

| Key | Stays because |
|---|---|
| hand path recipe (`path`, `start`, `arc`, `upper`, `elbow`, `route`: start, lockout recipe, hand spacing) | it IS the lift |
| `tempo` | it is the lift's rhythm |
| `handle` (by implement) | how this gear is held; Grip side (round 5) owns it |
| `elbow_wish`, `wishes` (natural, follow, forearm_vertical) | where the elbow goes is arm style of the lift. Could become general later (elbow under the load when it is carried, elbow at the side when it hangs): the same `s`. Not this round |
| shoulder-block script (`lift`, `scapula_free`, `head`) | part of the reach of the lift. Could follow from `s` and the reach later. Not this round |
| `wrist_open` (row) | a grip allowance; round 5 |

**What becomes general or goes:**

| Key | Fate |
|---|---|
| `press_lean`, `hip_px` | gone: outcome of R2 to R4 |
| `balance` block per family (round 4b) | never added: `_standing` |
| `yield` (gear / body / both) | gone: only printed by `run_lifts.py`, no solver reads it. R2 to R4 say who gives way |
| `contacts` (press: chest, u 0 .. 0.3) | derived: gear within the gap of a part at the rest frame is a resting contact (check side); only printed today |
| `path_solver` (two identical copies, bar and dumbbell) | one general `_path_solver` block |
| `_load_share` per implement | gone: every lift has its `load_share` (L2) |
| `_balance` (zone) | stays general: check, and reference clamp of R2 |
| route `gap`, `corner` | general clearance constants (`_clearance`), the same for any gear passing the head |

### 3. Reproduction of round 4b (10 lift keys x 5 bodies)

M04 values under the general rules; "diff" = the largest difference to round 4b over the 24 frames, worst of the 5 bodies. Target was 0.5 px / 1 deg.

| Lift | g (4b) | s | Leg lean | Hip hinge | Lumbar / thoracic | Load | Centre of mass | diff: leg / hinge / spine / load / COM |
|---|---|---|---|---|---|---|---|---|
| press_bar | 0.67 (0.75) | 1 | -1.6 .. +2.4 | -3.0 .. +3.8 | 2.0 / 6.0 | -4.2 .. +4.4 | +1.4 .. +3.0 | 1.1 / 2.0 / 2.1 / 1.3 / 0.9 |
| press_db | 0.62 (0.75) | 1 | -1.7 .. +2.3 | -3.2 .. +3.4 | 2.0 / 6.0 | -5.6 .. +4.9 | +1.5 .. +3.2 | 1.2 / 2.4 / 2.0 / 2.3 / 1.3 |
| curl_bar | 0.58 (0.5) | 0 | -1.1 .. -0.1 | -4.1 .. -0.4 | 0 | -18.7 .. -7.9 | -1.1 .. +0.8 | 0.2 / 1.5 / 0 / 0.6 / 0.4 |
| curl_db, hammer | 0.55 (0.5) | 0 | -1.6 .. -0.1 | -6.3 .. -0.4 | 0 | -16.9 .. +2.3 | +0.8 .. +3.9 | 0.3 / 1.4 / 0 / 0.5 / 0.3 |
| raise | 0.39 (0.5) | 0 | -0.5 .. 0.0 | -1.5 .. -0.1 | 0 | -10.0 .. -0.1 | +2.1 .. +3.5 | 0.4 / 0.2 / 0 / 0.4 / 0.3 |
| front_raise | 0.39 (0.5) | 0 | -1.3 .. -0.1 | -4.2 .. -0.2 | 0 | -32.7 .. -5.5 | -1.4 .. +2.6 | 0.7 / 1.0 / 0 / 1.3 / 0.7 |
| upright safe / ref | 0.58 (0.5) | 0 | -0.6 .. 0.0 | -1.7 .. +0.1 | 0 | -13.0 .. -8.3 | -0.3 .. +0.6 | 0.1 / 0.5 / 0 / 0.2 / 0.2 |
| shrug | 0.80 (0.5) | 0 | 0.0 | 0.0 | 0 | -8.3 | -2.4 | 0 on M04, F00, M00; M44 / F44 hinge 1.1 / 1.4 |

Inside the target: raise, upright, shrug (thin and M04), every leg lean but the press, every centre of mass but the press. Outside, and why the general version is kept:

1. **Strictness from the load (R2b) instead of 0.75 / 0.5 typed.** Press bar 0.67: the bar wanders 4.4 px instead of 3.7 (dumbbells 0.62: 5.6). Curls 0.55 to 0.58: hinge 1.0 to 1.5 deg more. Raises 0.39: a little less lean. Shrug 0.80: on the wide bodies the constant lean of the heavy bar grows from 1.3 / 1.7 to 2.4 / 3.1 deg. One formula replaces two typed numbers, and a new lift gets its strictness from its load.
2. **The spine leans by clearance (R4) instead of 35 % + 10 % of the shift.** At the bottom the same picture (thoracic 6.0 vs 6.1, lumbar 2.0 vs 1.4). The difference is in between: the upper back STAYS leaned while the bar is beside the face (5.2 deg at u 0.45, round 4b 3.4) and lets go when the bar is above the head. So the hips hinge less (bottom -3.0 vs -4.3, at the face -0.7 vs -2.6). That is the owner's rule 4 word for word, and it is the up-to-2 deg differences of the press rows.
3. **One hip / ankle split (0.7)** instead of 40 / 15, 70 / 30 and 60 / 40.
4. **Knees 10 for every lift** instead of 12 -> 8 in the press (2 deg).

Limits on all 50 tracks under the general rules: press turn <= 19.7, fist <= 8.48, jump <= 0.56 (F00 press_db; limit 0.6), head gap equal to before to the digit (bar 1.12 / 1.03 / 2.65 / 1.29 / 2.31); toe and ankle slide <= 6e-14 px; hip and ankle joints inside `joints.json`; hip travel 0.15 to 0.42 of the shoulder travel (limit 0.5); steps per frame at most leg 1.22, hinge 2.13 (F44 hammer), thoracic 2.06, head 6.5 px. Old faults untouched (upright arm turn 75 to 101, curl_db 44, dumbbells in the thigh box at rest).

### 4. Two NEW lifts, three lines each, no tuning

Defined only in `lb_gen.py` (not added to `lifts/`). Arm tracks from today's engine as it is.

| Lift | Definition | What the rules gave (M04) | 5 bodies |
|---|---|---|---|
| `press_front_db`: dumbbell press starting in front of the face (Arnold start, no hand turn) | family press_load, dumbbells, load 0.3, `route` {start_fwd 0.2, start_up 0.25, x 0.4 -> 0.6 -> 0.54} | s = 1, g 0.55, e 22.6: thoracic 6.0, lumbar 2.0, hinge -3.3 .. +3.0, leg -1.8 .. +2.2. Load -8.1 .. +5.6 (upright -17.1 .. +11.5), centre of mass +1.8 .. +3.3, hip / shoulder travel 0.39. A press layback, a little deeper at the hips because the dumbbells start further forward | hinge -4.7 .. +3.0, slide 3e-14, joints ok, head gap 4.6 .. 9.0 |
| `high_pull`: short bar pulled to the chin | family row, load 0.3, `path` ending at the `chin` landmark | s = 0 up to u 0.8 (bar hangs: block counter-lean, hinge -1.1), then the bar passes the shoulder line: s = 1, e 16.8: the upper back leans back 5.9, lumbar 2.0, the bar comes in from -11.2 to -4.9. Hip / shoulder travel 0.15. A real high pull finishes with exactly this small lean back | hinge -2.3 .. +0.7, thoracic 5.6 .. 5.9 |

What the test also found:
- **The switch to "carried" is fast in the high pull:** s goes 0 -> 0.96 in one frame, thoracic step 2.2 deg (limit 2.0). The band is crossed in one frame. Not tuned here (that is the point of the test). Candidate fix for the builder step G8: the band centred on the shoulder line.
- Arm faults that have nothing to do with the posture rules (the upright body shows the same): `high_pull` F00 crashes the old frame solver (`operands could not be broadcast (20,) (22,)`), its arm turn is 75 to 95 deg like the upright row; `press_front_db` M04 jump 0.62 and 3.5 deg over a limit, M44 turn 28.8 and the goal moved 1.5 px. A new HAND PATH still needs arm work; the BODY needed none.

### 5. T1 to T3: what stays

| Built | Stays? |
|---|---|
| T1 `solve.leg_pose`, `track_pose` reads `frame['legs']` | all of it |
| T2 `posture_checks` leg lines (knee 5 .. 15, shoe flat, slide, hip drop, steps) | all of it. The press-only line "hip travel <= 0.5 x shoulder travel" becomes general (when the shoulder travels more than 2 px) |
| T3 `balance_posture` weighted yield | the machine stays: levers measured on `fk`, soft caps, the hip hinge closing exactly, 2 smoothing passes, writing `legs` / `lean` / `spine`. What changes: it no longer gets a family block with typed back / forward shares and a kind. Its inputs `s`, `g`, `e` are computed per frame, and the shares follow R3 / R4 |
| T3's test numbers (the round 4b press table) | replaced by `lb_gen.json` |
| L1, L2 | as they are. `load_line_check` reads its strictness `g` from the load |

### 6. Risks

1. The soft knee is small on this figure (10 deg = the knee 1.7 px in front of the hip line). One general number.
2. The knee has never been rendered bent; rigid part meshes may gap or overlap. G9 must look.
3. The bar wanders more than in round 4b (press bar 4.4 px, dumbbells 5.6, M44 7.0), because the strictness now follows the load. If the owner wants it tighter, `k0` goes down, for EVERY lift.
4. The carried / hanging switch (`s`) is a geometric threshold. Lifts that cross the shoulder line fast get a fast spine lean (high pull 2.2 deg per frame).
5. The head still travels 24 px in the press (chibi head, short arm).
6. F00 press_db jump 0.56 (limit 0.6).
7. The general numbers are coaching rules, not measurements; each has its why in `_standing`.
8. Grip side (round 5) comes next. Nothing here touches `fk.py` hand code or the arm solve; the rules read the fists only as "where the load is". After round 5, refresh the reference numbers of G5 and G8.

### 7. Builder steps after T3 (one change each; numbers-only tests on the 5 bodies; before any Blender run check `Get-Process blender` and wait if one runs)

| Step | Change | PASS test |
|---|---|---|
| G4 | `families.json` `_standing` {knee, k0, band, hip, thoracic_cap, lumbar_cap, ankle_cap, margin, smooth_passes, each with its why}. `solve.standing_inputs(sk, frame, share)` -> `s`, `g`, `e`, support point, reference (pure function, port of `lb_gen.gen_track`'s first half). Nothing calls it. | `tests/g4_inputs.py`: press_bar M04 s = 1 on every frame, e 16.9 at u 0 and 0 from u 0.85, g 0.67; curls, raises, row, shrug s = 0 on all 5 bodies; g = 0.62 / 0.58 / 0.55 / 0.39 / 0.80. All tracks byte-equal |
| G5 | `balance_posture(sk, tr, S)` takes `_standing` and the inputs of G4 in place of the family block: spine by clearance (R4), then hips / ankles (R3). The kind and the back / forward share tables are removed. | `tests/g5_rules.py`: 50 rows equal `lb_gen.json` within 0.3 (deg, px); arm `q` / fist / neck byte-equal to the plain track; head gap equal to L0; `posture_checks` ok on all 50 |
| G6 | `solve_lift` calls `balance_posture` for every lift (all are standing). `press_lean`, `hip_px`, `apply_press_lean` and the `apply_balance` call removed; `press_balance.html`, its scripts, `tracks_look/bal_*`, `frames_look/bal_*`, `tests/lb3.py`, `tests/press_lean.py` moved to `plan/retired/`. `step11.py` reads the new posture. | `step6.py` and `step6.py --db` PASS; `step11.py` 50 of 50 (comfort zone + 0.5 px, slide < 1e-6); `tests/load_balance.py`: `load_line_check` with g from the load ok on the 10 presses |
| G7 | `families.json` clean-up: `yield`, `contacts`, `_load_share` removed; one `_path_solver`; `gap` / `corner` into `_clearance`. `run_lifts.py` derives the resting contacts from the rest frame. | Every track byte-equal before and after (50 of 50). `run_lifts.py` prints chest as the press's resting contact |
| G8 | `tests/new_lift.py`: the two 3-line lifts of section 4, defined in the test only. If the high pull's thoracic step is still above 2.0, centre the band on the shoulder line (one number's meaning, in `standing_inputs`) and re-run G5. | Both lifts: `posture_checks` ok, slide < 1e-6, numbers of section 4 within 0.5; the high pull F00 arm crash is caught and listed as a known arm fault; after a band change G5 still within 0.5 of `lb_gen.json` |
| G9 | Re-solve the 10 lift keys on M04 (`run_lifts.py`), render side view only, M04, 24 frames each, one Blender at a time. | 240 pngs. Open 3 frames (press bottom, press lockout, curl middle): no gap or overlap at the knee, shoes flat on the floor |
| G10 | ONE page `technique.html`: every lift, side view, M04, no variants, no numbers; a thin mid-foot line (LINE show / hide); play, slow, frame slider; PASS / FAIL + note per lift (marks `technique:<lift>`). | The page loads, 10 lifts play, the line sits on the mid-foot pixel column (within 0.5 art px, from the track), no console errors |
| STOP | The owner judges each lift: "looks like a real lifter". | |

---

## Arm rules (round 6): general hand paths and timing

Planning only. No engine file was changed, nothing was rendered: nobody has LOOKED at any of this yet. The numbers say the rules work; they do not say the lifts are pretty.

**Amended 2026-12-11 after the owner's answers.** Order approved: round 4c, then round 5 (hand model), then round 6. The owner picks no form: every form question is now a RULE read from the joints and the limb lengths (H8, H9, section 5), and the rep is a curve in time, not 24 frames (section 3). Changed parts: H1, H4, H8, H9, sections 3, 4, 5, the marked rows of 7 and 8, all of 9 and 10. The joint scans are new and coarse (grip in 5 to 10 % steps); the full runs at the derived grips cover curl_bar, the upright row and press_bar only.

Prototype in `plan/arm_general/` (numpy only, Blender's bundled `python.exe`, no Blender process; it reads a snapshot of the engine in `arm_general/eng/`, copied 2026-12-11 during G5):
`ag.py` = the rules below, 13 lifts x 5 bodies (`ag.json`, table `tab.txt`, log `ag.log`); `today.py` = today's hand-made arm tracks for the comparison (`today.json`); `wt.py` = default weights + the round 4c posture on the new tracks (`wt.json`, `wt.log`); `eff.py` = what the weight does to the timing.
Amendment scratch: `anat.py`, `anat2.py` = what the joints allow (bar curl range, row elbow height, press forearm) per grip width (`anat.log`, `anat2.log`); `derived.log` = full runs at the derived grips; `cont.py` = the rep as a curve (`cont.log`, M04 and F00); `ag.py --free` = the fewest whole frames per lift (`ag_free.log`). `DIAGNOSIS.before_amend.md` = this file before the amendment.

### 1. What a lift says

| Key | Meaning | Values so far |
|---|---|---|
| `gear` | what is held | bar, bar_short, dumbbell |
| `mover` | the joint that does the work | `elbow` (flexion), `shoulder_abduction`, `shoulder_flexion`, `press` (shoulder + elbow extension), `scapula` (elevation) |
| `from`, `to` | start and end, as NAMED key positions | see H1; for a pull the end is `elbows_level` (H8) |
| `still` | what does not move | `upper_arm` (curls), `elbow` (straight-arm raises), `arm` (shrug); left out = the whole arm is free (press, row, pull) |
| optional | overrides of the defaults, never needed for correct form | `grip`, `width`, `weight` |

Nothing else: no path, arc, route, tempo, elbow wish, wishes, shoulder-block or head script, handle rule, wrist allowance, solver block.

### 2. Hand path rules (one block `_arm`)

| Rule | What the engine does |
|---|---|
| **H1 Key positions** come from the skeleton, one table for every lift. Each is a fist point (some with the shoulder-block state). | `hang` arm straight but soft (elbow 10), gear 0.1 arm lengths in front of the thighs (bar, dumbbells held in front) or beside the thigh with the plates 1 px clear (dumbbells at the side). `rack` gear touching the chest, its underside 2 px over the collar. `face` at chin height, gear radius + gap in front of face and chest. `overhead` 3 px behind the pulled-back shoulder joint, as high as the arm reaches with 8 deg left in the elbow. `lower_chest`, `sternum`, `chin` = that height, 0.13 / 0.13 / 0.1 arm in front of the body. `shoulder` (curl end) = the full bend 135. `side`, `front` = straight arm level with the shoulder, in the scapular plane (25 deg forward) / straight in front. `y` = 140 deg up. `shrugged` = `hang` with the shoulder block fully up. A key point inside the body is pushed out like any path point (thin bodies: the jaw is in front of the chest). |
| **H2 The path is the shortest way from start to end that the still parts allow and that clears the body.** | `still` leaves one joint: the fist swings about it (curl: an arc about the elbow; raise: an arc about the shoulder; shrug: straight up with the shoulder block). Nothing still: a straight line in the side view, bent round the body's front outline (gear radius + gap 2 px; corners rounded 7 px). The outline points are the head and chest / belly / pelvis boxes. |
| **H3 A path ends where the body ends it.** | The end key is a wish. The path stops at the last point that clears the body (curl: the gear 0.5 px off the chest) and is inside the joint limits. |
| **H4 Where the elbow goes: one cost for every lift**, solved by the whole-rep search of `rep.py` (unchanged). | `s` = the "carried" number of round 4c. Carried (s = 1): the elbow under the load (forearm vertical from the side, from the front 10 deg lean-in today; 0 once the press grip is the derived one, section 5; the runs here still used 10, elbow below the hand) = today's `press_cost`. Hanging (s = 0), something still: the still part keeps its start direction. Hanging, arm free, shoulder mover: the upper arm stays in the mover's plane and the elbow rides as high on its circle as the limits allow (the mover leads). Always: forearm twist near its middle, small wrist bend, the turn costs of round 3. |
| **H5 Limits by the same `s`.** | Wrist bend 12 deg when carried, 55 when the load hangs from the hand; sideways 30. Hand hanging from the bar (0, 0.15, 0.5, 1) is a table state. Forearm twist range by the palm side (over -80..5, under -5..85). |
| **H6 Shoulder block and head from the path.** | Carried: the block rises 6 px while the hand goes from chin height to just over the head. Hanging: it follows the upper arm (the rhythm of `fk.scapulohumeral`, second pass). Over the head (above head top + gap): blades back 3 px, head 8 deg forward over the second half of that leg. Replaces `lift`, `scapula_free`, `head`, `rise`, `prot_top`, `head_fwd`. |
| **H7 Free dumbbells** (handle rule `forearm`, something still) need no search: the one joint is swept, the wrist is straight, the forearm twist goes from the hanging value to the grip value over the WHOLE rise (later only if a plate would touch the body). | curl_db, hammer, raise, y_raise. The builder should later fold this into the search with a fixed-hand arm solve (`ik.arm_ik_hand`); the sweep is the closed form of the same answer. |
| **H8 A pull ends when the elbows are level with the shoulder joints, never above** (upright row, high pull). The elbows lead: they are never under the fists. | The end key `elbows_level` = the highest bar position on the body front at which the elbow, inside every joint limit and near the scapular plane, sits at shoulder-joint height. If no grip lets the elbow get there, the highest elbow the joints allow is the end. `lower_chest`, `sternum`, `chin` are no longer pull ends. Scanned (`anat2.py`), not yet a path end in `ag.py`. |
| **H9 A range is the joints' range.** No lift stops short of what the joints allow, and no frame is over a limit (true wrist range: 20 deg to the thumb side, 30 to the little-finger side; 1 deg kept inside every limit). | Bar curl: with the derived grip (section 5) the whole bend to the chest is legal on all five bodies. |

What comes out, with nothing typed for the lift:
- **Press route:** start at the rack, straight up in front of the face, round corner over the brow, back to the lockout. M04: within 0.4 px of today's `press_route` everywhere. The lean of the first leg is 0.6 px (true shortest path, today's is exactly vertical).
- **Curl arc:** the swing about the still elbow. **Raise arc:** the swing about the shoulder in the scapular plane.
- **Upright row:** a straight line up the body front to `elbows_level`; the elbows go out in the scapular plane and end level with the shoulders, 5 to 15 px over the fists.

### 3. Timing rules (no tempo, no frame count)

**The rep is stored as a curve in time; anyone samples it at any rate.** Chosen over "frame count as an engine output", because:
- the fewest whole frames that keep the step limits differ by lift AND by body (`ag.py --free`: shrug 13, row 20 to 23, press 23 or 25, raise 25 to 27, high pull 23 to 28, y-raise 40 to 45), so every lift and body would get its own count;
- whole frames cannot hold 1 : 1.6 (10-0-15, 8-1-12, 9-0-14 are 1 : 1.5 to 1 : 1.56);
- the live renderer draws every 12 ms (about 83 pictures a second): it would blend between stored frames anyway. Better to store the thing it blends.

What is stored per lift and body: **knots** (solved poses at path positions, as joint ROTATIONS), the **time law** (path position over rep time 0..1) and the **rep length** (a factor on the standard rep). `rep.pose_at(track, t)` blends the two neighbouring knots.

| Rule | What the engine does | Numbers |
|---|---|---|
| **T0 Knots** | Enough knots that a blended pose keeps the fist on the path. Blend rotations, not angle numbers: on every press there is one place where the same pose is written with other angle numbers, and blending the numbers there threw the fist 8 to 24 px (measured). | 41 knots: fist error <= 0.11 px; 81 knots: <= 0.04 px (12 lifts, M04 and F00, angle blend with that one place left out) |
| **T1 Down is slower than up** | rise : fall = 1 : `ecc`, exact (real numbers). | `ecc` 1.6 on every lift and body |
| **T2 Speed limits lengthen the REP, never bend the ratio** | The step limits become speed limits, same numbers, read per 1/24 of a standard rep: turn 25 / 27 deg, fist 0.25 arm (10 at most), jump 0.6 on a 240-sample run. Over a limit: the whole rep gets longer by that factor. A long way takes longer. | rep length M04 / F00: y_raise 1.77 / 1.88, raise 1.10 / 1.19, high_pull 1.07 / 1.19, front_raise 1.00 / 1.08, press_bar 1.04 / 1.00, every other lift 1.00 to 1.01 |
| **T3 Slow where it is hardest** | lever = horizontal distance from the prime-mover joint to the load / the longest it can be (press: the larger of shoulder and elbow; shrug: 1). Time on a path step = its motion (round 3 units: 18 deg, 8 px) x (1 + `t_load` x effort x lever). | `t_load` 0.5 |
| **T4 A hold only at real peak contraction** | Only if something is held still (an isolation lift) AND the lever at the top is 0.5 or more: 1/24 of the rep, 2/24 from 0.9. Press, row, pull: none. No hold at any bottom. | lever at the top: curl 0.6 to 0.95, raise 1.0, shrug 1, y-raise 0.63, press 0.15 to 0.3, row 0.33 to 0.56 |
| **T5 Smooth starts and stops** | the straight-ramp trapezoid of round 3 (`rep.trap`, ease 0.25), on the weighted motion. | |
| **T6 Weight** | effort = weight / the body's default weight for this lift (1 with the defaults). A heavier set makes the rep longer by T2 (the weighted motion grows), no longer capped by 24 frames. | see section 6 |

The y-raise fist-step fault is gone as a fault: its hand travels about 100 px, so its rep is 1.8 standard reps long (peak fist speed 16.8 px per 1/24 rep at standard length, limit 9.5). The flip-book page samples the curve at 24 x rep length pictures.

### 4. Lift files

```json
{"id": "press_bar",   "gear": "bar",       "mover": "press", "from": "rack", "to": "overhead"}
{"id": "press_db",    "gear": "dumbbell",  "mover": "press", "from": "rack", "to": "overhead"}
{"id": "upright",     "gear": "bar_short", "mover": "shoulder_abduction", "from": "hang", "to": "elbows_level"}
{"id": "curl_bar",    "gear": "bar",       "mover": "elbow", "from": "hang", "to": "shoulder", "still": "upper_arm"}
{"id": "curl_db",     "gear": "dumbbell",  "mover": "elbow", "from": "hang", "to": "shoulder", "still": "upper_arm"}
{"id": "hammer",      "gear": "dumbbell",  "mover": "elbow", "from": "hang", "to": "shoulder", "still": "upper_arm",
                      "grip": "neutral"}
{"id": "raise",       "gear": "dumbbell",  "mover": "shoulder_abduction", "from": "hang", "to": "side",  "still": "elbow"}
{"id": "front_raise", "gear": "dumbbell",  "mover": "shoulder_flexion",   "from": "hang", "to": "front", "still": "elbow"}
{"id": "shrug",       "gear": "bar",       "mover": "scapula", "from": "hang", "to": "shrugged", "still": "arm"}
{"id": "press_front_db", "gear": "dumbbell",  "mover": "press", "from": "face", "to": "overhead"}
{"id": "high_pull",      "gear": "bar_short", "mover": "shoulder_abduction", "from": "hang", "to": "elbows_level"}
{"id": "y_raise",        "gear": "dumbbell",  "mover": "shoulder_abduction", "from": "hang", "to": "y", "still": "elbow"}
```
Plus `title`. Overrides exist (`"grip": "over"` for a reverse curl, `"width"`, `"weight"`) but no lift needs one for correct form. The row has no variants any more: "safe" and "ref" were two typed heights; H8 gives one. The high pull has the same arm line as the row; what makes it a high pull (leg drive, speed, load) is body and weight, not the arm path (risk 3).

### 5. Defaults: grip and width

- **Palm side** from the mover: elbow flexion = under, everything else = over (the knuckles lead). `hammer` is the lift that overrides it (neutral). Said in the world at the working end ("palm down at the top"); the handle rule turns it into joint values, so it must be written on round 5's palm-side rule: a bar or dumbbells held in front lie on the line through the fists, a free dumbbell at the side follows the forearm (lateral raise: palm down at the top = forearm twist 0).
- **A dumbbell at the side always hangs neutral** (it cannot hang palm-up without the inner plate in the thigh), so the supinating curl needs no `grip` line: it turns from the hanging value to its grip value by H7.
- **Bar width is derived per body, no typed width and no factor** (`anat.py`, `anat2.py`; shoulder widths, order M04 / F00 / M44 / M00 / F44):
  - **Curl (elbow flexion, palm up): the widest grip at which the whole bend is inside the joints with the upper arm still.** 0.95 / 0.80 / 0.95 / 0.80 / 0.90. Wider, the forearm twist (limit 85) stops the curl: at 1.0 it ends at elbow 96 to 107, at 1.2 at 76 to 85. At the derived grip the wrist needs 3 deg sideways at most.
  - **Row and high pull: the narrowest grip at which the elbows reach shoulder height (H8).** 1.4 / 1.9 / 1.3 / 1.9 / 1.4. Narrower, the elbow stays under: M04 at 1.0 -17 px, 1.2 -10, 1.3 -4. On the thin bodies no grip up to 1.9 gets there: the best is 3 to 4 px under the shoulder at 1.9, where the scan stopped (risk 2).
  - **Press: the grip at which the forearm is vertical from the front at the rack.** 1.175 / 1.425 / 1.175 / 1.25 / 1.175 (today 1.25 on every body). Thin bodies come out wider because the fists must clear the head.
  - Shrug: where the fists hang (no joint decides more).
- **A grip the joints refuse** still widens to the nearest one inside the limits and says so (press_front_db start, M04 and M44 +28 % / +24 %). The pulls no longer need it.
- **Dumbbell spacing** from the key positions: rack 0.58, overhead 0.54, face 0.40 shoulder widths; the inner plate never over the head's width (today's `inner_reach`).

### 6. Defaults: weight

Input: `weight` = load / body weight, both hands together (the app can pass logged set weight / body weight). It drives the balance (R2, R2b) and the timing (T6). It does not touch path or grip.

Default = base (mover) x gear x body:
- base: scapula 1.0, press 0.5, elbow 0.35, pull 0.35, straight-arm raise 0.19; dumbbells x 0.85.
- body = (0.6 + 0.1 x muscle level) x (1 male, 0.75 female) x (1 - 0.05 x fat level): M04 1.00, M44 0.80, M00 0.60, F44 0.60, F00 0.45. Coaching guesses, not measurements.

| Lift | today `load_share` | default M04 / F00 / M44 / M00 / F44 | hip hinge range with the default (deg), same order | hip hinge with today's one share |
|---|---|---|---|---|
| press_bar | 0.50 | 0.50 / 0.22 / 0.40 / 0.30 / 0.30 | -3.0..+3.6, -0.3..+2.2, -4.3..+3.2, -0.6..+2.6, -2.2..+2.8 | -3.0..+3.6, -1.1..+3.3, -5.0..+3.5, -1.1..+3.3, -3.4..+3.5 |
| press_db | 0.40 | 0.42 / 0.19 / 0.34 / 0.26 / 0.26 | -3.3..+3.4, -0.3..+2.1, -4.3..+3.0, -0.4..+2.4, -2.2..+2.5 | -3.2..+3.3, -1.0..+3.1, -4.9..+3.2, -1.0..+3.0, -3.4..+3.2 |
| upright | 0.35 | 0.35 / 0.16 / 0.28 / 0.21 / 0.21 | -1.5, -0.4, -1.0, -0.5, -0.2 (largest) | -1.5, -1.0, -1.2, -1.0, -0.4 |
| curl_bar | 0.35 | 0.35 / 0.16 / 0.28 / 0.21 / 0.21 | -4.9, -2.5, -3.3, -3.1, -2.8 | -4.9, -6.4, -4.3, -5.6, -5.0 |
| curl_db, hammer | 0.30 | 0.30 / 0.13 / 0.24 / 0.18 / 0.18 | -5.8, -2.4, -5.2, -3.0, -4.0 | -5.9, -6.7, -6.9, -5.8, -7.7 |
| raise | 0.16 | 0.16 / 0.07 / 0.13 / 0.10 / 0.10 | -2.1, -1.0, -1.7, -1.2, -1.3 | -2.1, -2.5, -2.2, -2.2, -2.5 |
| front_raise | 0.16 | 0.16 / 0.07 / 0.13 / 0.10 / 0.10 | -3.5, -1.8, -2.2, -2.2, -1.8 | -3.4, -4.7, -2.8, -4.1, -3.3 |
| shrug | 1.00 | 1.00 / 0.45 / 0.80 / 0.60 / 0.60 | 0 on all five | 0, 0, -2.3, 0, -3.0 |
| press_front_db / high_pull / y_raise | 0.3 / 0.3 / - | as press_db / upright / raise | | |

So a thin untrained body leans back about half as much in a curl as today, and the constant shrug lean of the wide bodies (the step 11 special case) is gone.

**Timing:** with the defaults effort = 1 on every body: same frame counts. An override changes little at 24 frames: effort 0.5 -> 1.5 moves a frame by 0.01 to 0.03 of the path (press_bar M04 frame 6: u 0.60 / 0.59 / 0.58) and the peak fist step from 8.46 to 8.88 px. That was the 24-frame cap. AMENDED: with the rep as a curve (section 3, T2 and T6) a heavier set simply makes the rep longer; how much per +0.5 effort was not measured.

### 7. Prototype numbers (5 bodies, order M04 / F00 / M44 / M00 / F44)

Arm in the chest frame, 24 samples per rep (the old whole-frame run, kept as the comparison with today). Rows marked AMENDED are full runs at the derived grips (`derived.log`); the other rows are as before the amendment. Rep lengths: section 3, T2.

| Lift | New: turn | fist | jump | frames up / hold / down | Today: turn | fist | Path difference from today | Other |
|---|---|---|---|---|---|---|---|---|
| press_bar AMENDED (grip 1.175 / 1.425 / 1.175 / 1.25 / 1.175) | 18.9 / 21.3 / 19.4 / 20.2 / 18.3 | 8.76 / 9.35 / 9.04 / 9.38 / 8.80 | 0.46 to 0.53 | 10-0-14 or 9-0-15 | 18.8 / 18.3 / 19.5 / 17.8 / 20.2 | 8.34 / 8.35 / 8.65 / 8.18 / 8.95 | 2.6 on M04 (the grip) | head gap 1.31 / 1.61 / 1.37 / 1.56 / 1.54; limit excess 0; forearm within 2 deg of vertical from the front at the rack (scan) |
| press_db | 18.0 / 18.9 / 18.3 / 18.5 / 19.4 | 8.32 / 8.95 / 8.67 / 9.12 / 9.46 | 0.43 to 0.49 | 10-0-14 or 9-0-15 | 18.6 / 16.8 / 20.5 / 16.7 / 20.0 | 8.22 / 8.14 / 9.10 / 8.04 / 8.98 | 3.8 / 0.8 / 4.6 / 1.0 / 4.0 (the middle: straight up instead of today's typed out-then-in) | head gap 10.0 / 2.9 / 9.6 / 2.9 / 5.3; chest -0.20 on M44 at rest, as today |
| upright AMENDED (one form; grip 1.4 / 1.9 / 1.3 / 1.9 / 1.4; run to the lower chest as a stand-in for `elbows_level`) | 12.4 / 15.5 / 11.6 / 11.7 / 12.9 | 5.47 / 7.12 / 5.14 / 5.23 / 5.79 | 0.38 to 0.54 | 9-0-15 | 79.7 / 87.9 / 75.3 / 96.0 / 83.4 | 4.2 to 6.5 | 15.3 on M04 (the grip) | hand off bar 0.0 (today 57 to 78 deg); excess 0; elbow OVER the fist at the top +9.4 / +5.4 / +7.5 / +14.7 / +4.9 px (before the amendment 11 to 18 under). Scan of the true end: elbow at the shoulder +0.4 / -4.1 / +1.0 / -3.3 / +0.5 px, bar 13 / 23 / 3 / 21 / 9 px under the shoulder joint |
| curl_bar AMENDED (grip 0.95 / 0.80 / 0.95 / 0.80 / 0.90) | 18.8 / 18.8 / 17.1 / 19.1 / 18.8 | 7.72 / 7.74 / 7.05 / 7.86 / 7.68 | 0.46 to 0.50 | 9-1-14 (F44 9-0-15) | 17.6 / 19.3 / 15.0 / 19.3 / 15.1 | 6.2 to 8.1 | 4.1 / 4.6 on M04 / F00 | hand off bar 0.0 (today 11 to 13); the FULL bend: elbow 136 / 134 / 126 / 135 / 135 (M44 ends at the chest), limit excess 0.0, no frame over a limit |
| curl_db | 23.2 / 23.4 / 22.3 / 23.5 / 22.1 | 7.4 to 9.1 | 0.45 to 0.51 | 9-1-14 (M44 9-2-13, F44 10-1-13) | 43.2 / 43.1 / 43.2 / 43.1 / 43.2 | 8.3 | 3.7 / 4.1 / 7.2 / 4.1 / 3.3 | plates to thigh +4.6 / +1.2 / +1.0 / +0.1 / +0.8 (today +4.3 / -1.9 / -2.8 / -0.9 / -4.3: inside); M44 ends at elbow 113 (inner plate at the chest) |
| hammer | 19.5 on all | 7.97 | 0.48 | 9-1-14 | 18.9 | 8.0 | 3.3 to 4.1 | no upper-arm drift forward (today 2 -> 10 deg) |
| raise | 11.5 / 11.8 / 11.5 / 11.8 / 12.8 | 8.41 / 9.61 / 8.41 / 9.61 / 9.78 | 0.44 to 0.47 | 10-2-12 (F44 9-2-13) | 13.0 to 13.3 | 8.91 / 10.14 / 8.91 / 10.14 / 9.41 | 3.9 to 4.0 | shoulders rise 2.7 px at the top (today 0.9) |
| front_raise | 11.7 / 11.8 / 10.1 / 11.8 / 10.4 | 8.95 / 9.85 / 7.82 / 9.85 / 8.37 | 0.48 to 0.54 | 8-2-14 (thin 9-2-13) | 11.5 | 8.6 to 9.6 | 7.4 / 7.1 / 11.7 / 7.1 / 11.4, at the bottom | plates to thigh +2.0 / +1.1 / +2.0 / +1.1 / +2.0 (today -1.6 / +1.1 / -5.4 / +1.1 / -5.4); hand off bar 0.0 (today 6) |
| shrug | 0 | 1.00 | (no turn) | 8-2-14 | 0 | 1.4 to 1.5 | 0.2 to 0.4 | hand off bar 0.0 (today 5) |
| press_front_db (new) | 21.4 / 18.7 / 20.1 / 18.6 / 20.0 | 8.5 to 9.3 | 0.44 to 0.49 | 9-0-15 | round 4c: jump 0.62, 3.5 deg over a limit (M04), turn 28.8 and goal moved 1.5 px (M44) | | | excess 0, goal moved 0; head gap 3.0 to 9.1; M04 / M44 start 28 % / 24 % wider |
| high_pull (new) AMENDED | as the upright row (same end, same grip, H8) | | | | round 4c: turn 75 to 95, F00 crash | | | run to the CHIN at the derived grip as a cross-check: 2.8 to 5.8 deg over a limit on four bodies, elbow 22 px under the bar: the chin is not a legal end, the rule is right to stop at `elbows_level` |
| y_raise (new) AMENDED | 17.4 to 17.7 at 24 samples | 12.7 / 14.2 / 12.7 / 14.2 / 13.1 at 24 samples | 0.41 | rep length 1.77 (M04), 1.88 (F00) | | | | no fault any more: at its own rep length the peak speeds are at the limits by construction (T2) |

Today's checks on the 10 lift keys x 5 bodies:
- Turn <= 25 (M04) / 27, fist <= 9.5 (M04) / 10, jump <= 0.6: all 50 pass. Largest: turn 23.5 (curl_db M00), fist 9.85 (front_raise F00, M00), jump 0.54.
- AMENDED rows: the same limits pass on all 15 runs at the derived grips (largest turn 21.3, fist 9.38, jump 0.54; limit excess 0.0). The posture and leg checks were NOT re-run at the derived grips.
- With 1 : 1.6 exact at the standard rep length (M04 and F00, old grips): peak speed over the limit by 4 % (press_bar M04), 1 % (press_db M04, curl_db F00), 8 to 19 % (raise, front_raise F00, high_pull), 77 to 88 % (y_raise); T2 turns each into the rep length.
- With the round 4c posture on (world frame): turn <= 24.5, fist <= 9.9, jump <= 0.54. `posture_checks` and `leg_checks` pass on 43 of 50. The 7: front_raise on all five (thoracic lean 5 to 6 deg at the top: the fist ends 1.6 px over the REST shoulder line, round 4c's `s` reads that as "carried"; risk 4), and "hip travel <= half the shoulder travel" on press_bar and press_db F00 with the light default load (0.22 / 0.19).
- Fist on the path: error < 1e-13 px. Limit excess 0.0 on all 50 (today 0.0 too, but with the hand 5 to 78 deg off the bar on four bar lifts). Head gap >= 0.9 on frames and on the fine path.
- **Thin bodies do not regress:** press_bar F00 20.3 / 9.32 / 0.52, M00 20.2 / 9.38 / 0.52 (round 3 result 18.3 / 8.35 / 0.43 and 17.8 / 8.18 / 0.46; limits 27 / 10 / 0.6). The rise is 9 frames instead of 10.5: that is the whole difference. The swivel path is steady, no excess, no twist allowance.
- Solve time 4 to 7 s per lift and body for the searched lifts (two passes for hanging loads, 4 hand states), 0.3 s for the sweeps.

### 8. Known faults this fixes

| Fault | Today | With the rules | Why |
|---|---|---|---|
| Upright row arm turn | 75 to 101 deg | 11.6 to 15.5 (AMENDED) | one path, one cost along the whole rep; the grip is the one the shoulder needs |
| Upright row hand skew on the bar | 57 to 78 deg | 0.0 | handle on the bar is exact in `ik.arm_ik` |
| curl_db turn | 43 to 44 | 22 to 23.5 | the palm turns over the whole rise, frames placed by motion |
| Dumbbells in the thigh box at rest | curl_db -0.9 to -4.3 px on four bodies, front_raise -1.6 to -5.4 on three | +0.1 to +4.6, +1.1 to +2.0 | `hang` is a key position that clears the body |
| press_front_db | jump 0.62, limit 3.5 deg, goal moved 1.5 px | 0.44 to 0.49, 0, 0 | the start widens to the limits; the path is routed |
| high_pull | turn 75 to 95, crash on F00 | 22 to 22.5, no crash | as the row; the old frame solver is not used |
| Bar curl / shrug / front raise hand off the bar | 11 to 13 / 5 / 6 deg | 0.0 | as above |
| Upright row elbow height (AMENDED) | a wish that flips the arm | level with the shoulder on the three wide bodies, 3 to 4 px under on the thin ones | H8 + the derived grip |
| Bar curl range (AMENDED) | 135 only with the hand 11 to 13 deg skew on the bar | 126 to 136 with the hand on the bar, excess 0 | the derived grip; the joints never stop a straight-bar curl short |
| y-raise fist step (AMENDED) | - | none | the rep is a curve with its own length |

**Round 5 (hand model) and the order.** Round 5 changes how the forearm block and the hand are DRAWN (the forearm block twists with the hand; the hand mesh turned 90 deg about the forearm) and owns the palm-side handle rule. Its measured effect on the press is small (`plan/grip/effect.json`: M04 turn 17.5 -> 19.2, jump 0.39 -> 0.43, fist and head gap the same). But the turn of the forearm block is what the frames are timed on, and "over / under / neutral" must mean the drawn palm. So: **round 4c G4 to G10 first (running), then round 5, then round 6.** Approved by the owner 2026-12-11. Round 6 then takes `handle`, the palm side and the twist ranges from round 5's rule and refreshes its reference numbers once. Doing round 6 first would mean checking every grip twice.

### 9. Risks (amended)

Closed by the owner's answers: the short bar curl (old 1: the joints do not stop it, the grip was too wide), the low row elbows (old 2: H8), rise and fall off 1 : 1.6 (old 3: the curve).

1. **The row is now a WIDE-grip row.** 1.3 to 1.4 shoulder widths on the wide bodies (97 px on M04, today 72), 1.9 on the thin ones. It is what "elbows to shoulder height inside the shoulder limits" gives on this skeleton: the shoulder turn-in limit (90) is what a narrow grip breaks. It will look unlike today's row.
2. **Thin bodies cannot get the elbows level** at any grip up to 1.9 shoulder widths (3 to 4 px short). The scan stopped at 1.9 and the elbow was still rising 4 px per 0.1; which joint stops it was not printed. A1 must scan on to the arm's reach and print the joint. If nothing gets there, the rule's own fallback (highest legal elbow) decides, and the page shows a thin body rowing a little lower.
3. **The high pull has the same arm line as the row** under H8. The chin end is over the limits (measured). If it must look different, the difference has to come from the body (leg drive) and the rep length, which round 4c owns.
4. **The "ref" row variant is gone.** Two typed heights became one derived height. The app's lift list may still name both.
5. **Rep lengths differ:** the y-raise takes 1.8 standard reps, the raise 1.1 to 1.2. Honest (the hand goes further), but sets no longer tick at one beat. Rep lengths were measured on M04 and F00 only, at the old grips.
6. **The scans are coarse:** grip in 5 % (curl), 10 % (row), 2.5 % (press) steps, 72 elbow positions, 1 deg margin. Derived grips can move by one step. The press rule was scanned at the rack only; the elbow cost still aims at 10 deg lean-in (H4) and must be set to 0 with it.
7. **`elbows_level` was scanned, not run as a path end.** The full row runs used the lower chest as a stand-in (elbow 5 to 15 px over the fist); the scan puts the bar 3 to 23 px under the shoulder joint.
8. **Not re-run at the derived grips:** posture and leg checks, default weights, the knot and rep-length numbers.
9. **Blending knots needs rotations** (T0). An angle blend is a 8 to 24 px jump on every press. The app's renderer must use the same blend as the engine.
10. **Round 4c's "carried" switch sits on the shoulder line**, where straight-arm raises end: the front raise gets a 5 to 6 deg upper-back lean, the y-raise too. Better: measure `s` from the RISEN shoulder joint and count clearance (R4) only when head or chest really is between load and shoulder line. Its own small prototype after G10. (Unchanged.)
11. **Looks that change without anyone asking:** press grip 6 % narrower on the wide bodies and 14 % wider on F00; bar curl grip narrower than the shoulders (0.80 to 0.95); no lockout hold on the press; dumbbell press straight up in the middle; raise shoulders rise 2.7 px instead of 0.9; curl_db on M44 stops at 113 (plate at the chest).
12. **Still guesses:** the default weights (section 6), the cost weights (today's press weights; still 4 deg, plane 8 deg, lead 6 px written once), head gap 2.0, hold threshold 0.5, "near the scapular plane" = within 20 deg in the row scan.
13. **Not prototyped:** the fixed-hand arm solve (H7 uses sweeps), a real Arnold press, cross-body lifts, the face-free check on the new tracks, anything rendered.
14. Solve time doubles for hanging loads (4 to 7 s); the grip scans add about 30 s per bar lift and body as written (cache per body).

### 10. Builder steps (amended; after round 4c G10 and round 5; one change each; numbers only; tests in `tests/a<N>_*.py` on the 5 bodies; reference = `plan/arm_general/` logs, re-made once after round 5)

| Step | Change | PASS test |
|---|---|---|
| A1 | `families.json` `_arm` (the numbers of H1 to H9, each with its why) and `_keys` (the key-position table, with `elbows_level`). `solve.key_point(sk, L, name, gear, grip, x)` and `solve.derived_width(sk, L, lift)` (the three scans of section 5, finer: 2.5 % steps, the row on to the arm's reach, the stopping joint printed). Pure, nothing calls them. | press rack and overhead equal today's route ends within 0.3 px (M04) / 0.8; derived grips equal section 5 within one scan step; the row scan prints the joint that stops the thin bodies; no key point inside a body box except the declared rack contact |
| A2 | `solve.plan_path(sk, L, lift)` -> `goal_fn(u)` (H2, H3, H6, H8: outline path, swings, shoulder block, head, pull end). Not wired. | press_bar path within 0.5 px (M04) / 1.8 of `press_route` at 41 samples (today's grip passed in); gear to head >= 0.9 on 161 samples, all lifts; curl and raise paths are exact circles (radius spread < 1e-6) |
| A3 | `rep.arm_cost(g, r)` = H4 in place of `press_cost`; goals carry `s`, the still direction, the plane, the wrist limits (H5, true sideways range -20..30). press_bar only, today's grip and tempo. | `tests/step6.py` passes; press_bar turn / fist / jump within 0.5 / 0.3 / 0.05 of the G-round numbers; every other track byte-equal |
| A4 | The track becomes a curve: knots as rotations + time law + rep length (T0 to T5); `rep.pose_at(track, t)`; `run_lifts.py` and the page sample it at 24 x rep length. press_bar only. | blended fist within 0.15 px of the path at 400 times; no step over 25 / 27 deg, 0.25 arm, jump 0.6 on a 240-sample run; rise : fall = 1 : 1.6 within 0.01; rep length within 0.03 of section 3 |
| A5 | Press grip = derived (forearm vertical at the rack), front lean-in aim 0; press_db on A2 to A4; both press lift files cut to section 4. | `step6.py --db` passes; forearm within 2 deg of vertical from the front at the rack; section 7 rows within 0.5; head gap >= 0.9 |
| A6 | Upright row on the search: one form, end `elbows_level`, derived grip. | elbow within 1 px of shoulder-joint height at the top on M04, M44, F44 and never above; thin bodies: the printed best; elbow over the fist on every body; turn <= 21, limit excess 0, hand within 2 deg of the bar, jump <= 0.6 |
| A7 | curl_bar (derived grip), front_raise, shrug on the search (still parts, H3 end, second pass for the shoulder rhythm). | curl_bar: elbow at the top >= 125 on all five (or the chest ends it), limit excess 0 on every knot, wrist sideways <= 5; hand within 2 deg of the bar; turn <= 20; gear to thigh >= 1 px, to chest >= 0.5 |
| A8 | The sweep for free dumbbells (H7): curl_db, hammer, raise. | curl_db turn <= 25 (was 43); forearm twist within 10 deg of the grip value at the top, wrist straight; plates to thigh >= 0 on all 5 bodies; raise inside the speed limits at its own rep length |
| A9 | Defaults: palm side, weight (`_defaults`, section 6); `solve.lift_weight(sk, lift)` feeds `balance_posture` and T6. All lift files become section 4 (one `upright`). The family blocks, `tempo`, `path_solver` per implement, `wrist_open`, `elbow_wish`, `wishes`, the row variants and the old `FrameSolver` go to `plan/retired/`. | default weights equal the section 6 table to 0.01; `posture_checks` and `leg_checks` listed per lift at the derived grips (the front raise line of risk 10 is expected to fail until `s` is fixed) |
| A10 | `tests/a10_new_lifts.py`: press_front_db, high_pull, y_raise, defined in the test only. | no crash; limit excess 0, goal moved 0; inside the speed limits at their own rep lengths (y_raise 1.7 to 1.9); high_pull ends at `elbows_level` |
| A11 | Full numbers run, all lift keys x 5 bodies, arm and posture, at the derived grips. | every AMENDED line of section 7 within 0.5, the other lines re-made and listed; rep lengths listed for all five bodies; total solve under 8 min |
| A12 | Re-solve M04 (`run_lifts.py`), render side view only, one Blender at a time; rebuild the existing `technique.html`: every lift, side view, M04, one result per lift, no variants, no numbers; each lift plays at its own rep length. | 24 x rep length pngs per lift; the page loads, 9 lifts play, no console errors; open 4 frames (row top, bar curl top, press lockout, raise top) |
| STOP | The owner judges each lift, and risks 1 to 5. | |

---

## Round 7: lift engine generalisations

Planning only, on top of rounds 5 and 6. No engine file was changed, nothing was rendered: nobody has LOOKED at any of this. Five subjects, each as rules with nothing typed per lift. Tiredness is left out (owner: later).

Prototype in `plan/arm_general/round7/` (numpy only, bundled `python.exe`, no Blender; it reads the round 6 engine snapshot and the round 6 tracks `ag.json`, so at the OLD grips):
`r7.py s1..s5` (logs `s1.log` .. `s5.log`), `r7b.py` (bent over, `s4b.log`). Body data from `pilot/<Body>/shape_report.json` (M04, F00_FLAT, M44_FLAT, M00_FLAT, F44_FLAT). Body order everywhere: M04 / F00 / M44 / M00 / F44.

### 1. Shoulder blades and traps: the engine decides

Finding first: **in a lift the shoulder block never turns today.** The rhythm exists (`fk.scapulohumeral`, `fk.apply_coupling`), but `solve.arm_pose` passes only the block's rise and its forward / back slide. The upward turn, which is what moves the traps and the blades (`trap_fk`), is 0 on every lift frame.

| Rule | What the engine does | Numbers |
|---|---|---|
| **S1 The blade turns with the arm** | Upward turn = (E - 30) / 3 once the arm is more than 30 deg from hanging (1 part blade to 2 parts arm). E = the upper arm against the chest, measured on the solved frame. Every lift, every frame. The arm keeps pointing where the solver put it (`apply_coupling` already re-expresses the shoulder angles). | turn at the top: press 45 to 49 deg, y-raise 37, raise and front raise 18, row and curl 0 to 2 |
| **S2 The block rises on the collar bone** | Rise = collar bone length x sin(10 deg x the same 0..1 ramp from 30 to 150 deg). Collar bone = the shoulder joint's distance from the body axis. One rule for carried and hanging loads: it replaces `top_px` 6 and round 6's H6 schedule (chin to head top). | top 6.0 / 3.1 / 6.9 / 3.3 / 5.8 px (today 6.0 on every body). Against H6 on the press: at most 1.9 px different mid-rep on M04, same top |
| **S3 A shrug is the same joint, driven by the lift's mover** | `mover: scapula` drives the rise to the end of the joint's range. The range becomes an angle of the collar bone (-3.3 .. 10 deg) instead of px. Rise = rhythm part + mover part, capped at the range. | shrug height 6.0 / 3.1 / 6.9 / 3.3 / 5.8 px (today 6.0 everywhere: on F00 that is a third of the collar bone) |
| **S4 Blades back under a load overhead, forward on a reach** | Carried and above the head top: back by collar bone x sin 5 deg (M04 3.0 = today's `prot_top`). Hanging or pushing forward past 60 deg of flexion: forward, `fk.scapula_protraction` as it is. | |
| **S5 Blade centre per body** | `trap_fk.BLADE_CENTRE` becomes a function of the body's blade part: 0.6 of the blade width out from the spine, 0.23 of its height under its top (`parts.blade_L.box`). | M04 gives 11.4, -43.5 (the constant: 11.5, -43.5). The constant is OUTSIDE the blade of F00 (11 px wide) and slips the blade 1.0 / 0.9 px at arm 150 on F00 / M00, 0.6 on M44 |
| **S6 Trap bunch per body** | `BUNCH` = 1.5 x trap height / 8 (`parts.trap_L.box`). The trap bone follows rise, slide and 0.4 of the turn, as now. | 1.50 / 0.75 / 1.69 / 0.75 / 1.31 px |

Per-lift inputs left: none (the shrug is known by its mover).

### 2. Head and neck: eyes forward

| Rule | What the engine does |
|---|---|
| **N1 Eyes level** | Neck = minus the chest's tilt in the world, inside the neck range, on every frame. |
| **N2 The head is part of the outline** | Round 6's path (H2) bends round the head as it is HELD (level), not as it sits on a leaning chest. The head moves out of the way only when no path clears it. On the 13 lifts that never happens. |
| **N3 No head script** | `head`, `head_fwd`, `head_from` and round 6's "8 deg forward at lockout" go. |

Numbers (round 4c posture on, default weights): left still on the chest, the head tips with the trunk by 11.0 / 7.8 / 12.3 / 8.0 / 10.1 deg on the bar press, 9.8 on the front raise, 4.9 on the bar curl, 1.5 on the row. Eyes level needs neck -3.6 .. +12.5 deg (range 45). **But the round 6 press path was planned for the still head: with the head level the bar ends 1.35 / 0.06 / 1.32 / 0.45 / 0.81 px INSIDE it.** So the order must be: posture estimate, level head, then the path. Dumbbell presses keep 2.2 to 9.9 px.

Per-lift inputs left: none.

### 3. Gear from weight

| Rule | What the engine does |
|---|---|
| **W1 Body mass** | 80 kg x the body's volume index (`shape_report.volume.index_vs_M04`). Load in kg = `weight` x body mass. |
| **W2 The gear is built from the load** | Bar: the heaviest of 20 / 10 / 5 kg that is not over the load, then plates per side, largest first: 20, 10, 5, 2.5 kg = radius 10.5, 8, 6, 4.5 px, 4, 3, 2, 2 px thick, on a 12 px sleeve. Dumbbell: head radius 3.8 x (kg / 16.8)^(1/3). Today every bar carries one 10.5 + one 8 plate, every dumbbell head is 3.8. |
| **W3 What is shown is what is lifted** | Balance (R2) and timing (T6) use the SHOWN load. |
| **W4 Gear first, then keys and path** | Key positions and clearances read the built gear's radii (dumbbell head at `hang` and `rack`, plate in the face check). |

| Body (kg) | press_bar | curl_bar, row | shrug | press_db | curl_db | raise |
|---|---|---|---|---|---|---|
| M04 (80) | 40: bar 20 + 10 | 28 -> 30: bar 20 + 5 | 80: bar 20 + 20, 10 | 2 x 17, r 3.8 | 2 x 12, r 3.4 | 2 x 6, r 2.7 |
| F00 (35) | 8 -> 10: bar 5 + 2.5 | 6 -> 5: bar 5, bare | 16 -> 15: bar 10 + 2.5 | 2 x 3, r 2.1 | 2 x 2, r 1.9 | 2 x 1, r 1.5 |
| M44 (138) | 55: bar 20 + 10, 5, 2.5 | 39 -> 40: bar 20 + 10 | 110: bar 20 + 20, 20, 5 | 2 x 23, r 4.2 | 2 x 16, r 3.7 | 2 x 9, r 3.1 |
| M00 (38) | 11 -> 10: bar 10, bare | 8 -> 10: bar 5 + 2.5 | 23 -> 25: bar 20 + 2.5 | 2 x 5, r 2.5 | 2 x 3, r 2.1 | 2 x 2, r 1.9 |
| F44 (117) | 35: bar 20 + 5, 2.5 | 24 -> 25: bar 20 + 2.5 | 70: bar 20 + 20, 5 | 2 x 15, r 3.7 | 2 x 10, r 3.2 | 2 x 6, r 2.7 |

Effect measured: the near plate hides nothing of the face at the press lockout at any size (0.60 free with or without), and 8 % at the bottom at radius 10.5. A dumbbell at twice the default weight (radius 4.8) comes 1.0 px nearer the head on an un-replanned path (F00 3.08 -> 2.10): W4 handles it.

Per-lift inputs left: none (`weight` stays the optional override of round 6).

### 4. Seated, lying and bent over: the support base

The lift says one more word: `posture` = `standing` (default) / `seated` / `lying` / `bent_over`. An incline also needs its angle: the one typed number left.

| Rule | What the engine does | Numbers |
|---|---|---|
| **B1 The bench is gear, built for the body** | Top = knee height - the thigh's underside, so the thighs are level and the shoes flat. Length = hips to head top. A back pad at the posture's angle (seated upright, lying flat). | top 27.5 / 30.1 / 22.3 / 30.1 / 22.3 px over the floor. The equipment note's one bench (18 high) is 4 to 12 px too low |
| **B2 The body hangs from what carries it** | The root of the chain is the supported part: feet (standing, bent over), hips (seated), hips and chest (lying). Parts between the root and another contact are posed to keep the contact: a seated lifter's shins are upright and the shoes flat. | |
| **B3 The balance rule becomes "the support point stays inside the support"** | Round 4c's R2 with a general range: standing = the comfort zone; seated = back of the hips to the toes; lying = the bench under the torso. If the point is inside without moving, nothing yields: a seated or lying lifter does not sway, with no switch. R4 (lean back for clearance) uses only spine parts ABOVE the last supported one: seated without a back pad the upper back, with a pad or lying nothing. | range front to back: standing 11.6 px, seated 48 to 58, lying 42 to 46 |
| **B4 Up is a direction, not the chest's axis** | Every arm rule that says up, under, hang or carried (key positions, elbow under the load, `s`, the lever of T3) uses the world's up, expressed in the chest frame. Lying: `rack` is the gear on the chest, `overhead` is straight above the shoulder = the bench lockout. No new keys. | not prototyped |
| **B5 Bent over: as far as balance and the hips allow** | The trunk hinges at the hips toward level until the support point reaches the edge of the support, the hip reaches its range (120) or the load meets the knees. Shins upright; the hips go back through the knees (30 deg at most, a coaching number). | with the default row load: 26 / 36 / 29 / 31 / 35 deg; no load: 39 / 48 / 54 / 42 / 71; knees 40: 31 to 42 |

**B5 is the weak one.** These bodies cannot hold a real bent-over row (45 deg or more) inside the standing comfort zone: the trunk and head are heavy, the legs short, the zone 11.6 px. Options the builder should measure before anyone chooses: the whole foot as the support for a braced bent-over stance, or a deeper knee.

### 5. Between reps and around the set

| Rule | What the engine does |
|---|---|
| **P1 A set is a chain of key positions** | floor -> `hang` -> the lift's start key -> the reps -> `hang` -> floor. Every link is an ordinary round 6 path between two keys with round 6 timing. Nothing is animated by hand. The floor link uses B5 (hinge and knees until the hands reach the gear; its height = its plate radius). Lying: the gear comes from uprights on the bench at 0.9 of the lockout height. |
| **P2 The settle between reps is the load coming to rest** | At the start key the rep waits 0.1 x (1 + effort) rep lengths. While it waits the hanging load pulls the blades down to the low end of S3's range x the strictness g, and they come back as the rep starts. A carried load does the same on the soft knee (R1). |
| **P3 Putting down = picking up, run backwards at the fall's pace** (1 : 1.6). | |

Numbers (`s5.log`): hang -> rack with a bar, hang -> rack and hang -> face with dumbbells, 15 runs: all inside the step limits (turn 20.8 to 24.9, fist 9.7 at most), limit excess 0, 45 to 53 px of path, 9 or 10 of 24 samples. Faults the builder must close: the bar passes 1.25 px (M04) and 0.48 px (M44) INSIDE the chest on the way up, and ends 0.69 px inside the head on M00.

Per-lift inputs left: none.

### 6. Risks

1. **The bent-over trunk angle** (B5) comes out at 26 to 36 deg. It will not read as a bent-over row.
2. **Eyes level and the bar path fight** until the path is planned round the level head (N2). That makes path and posture depend on each other; one pass each way is planned, not proven.
3. **Thin bodies change most:** shrug and overhead rise halve (3.1 px), the overhead key drops with it, the bar is a 5 kg stick with small or no plates. Body mass 35 and 38 kg is what the volume index gives; it reads light.
4. **The blade turn is new in every lift** (S1): up to 49 deg on a press. `trap_fk` was only looked at in the trap poses, never in a lift.
5. **The lockout "head through" is gone** (N3) and the press head now nods back up to 12 deg against the trunk's lean.
6. **Rounding to plates moves the load** up to 17 % on light bodies (6 -> 5 kg), and with it balance and timing.
7. **Typed numbers left, each needs its why:** collar bone 10 deg up, 3.3 down, 5 back; blade centre 0.6 / 0.23; M04 = 80 kg; the plate and bar ladder; knee 30 bent over; settle 0.1; uprights 0.9; the incline angle.
8. **Not prototyped:** B4 (up as a direction), any lying or seated solve, the floor link, P2, anything on round 5's hand or round 6's derived grips, anything rendered.
9. `shape_report.json` exists for 16 bodies only; `volume` is missing in the MEDIUM and ROUND reports. The body engine must write it for all.

### 7. Builder steps (after round 6 A12; one change each; numbers only until R7-12; tests in `tests/r7_<N>_*.py` on the 5 bodies)

| Step | Change | PASS test |
|---|---|---|
| R7-1 | `trap_fk.blade_centre(report)` and `bunch(report)` (S5, S6); the constant stays as M04's check value. | M04 within 0.2 px of 11.5, -43.5; centre inside the blade box on all 16 reports; trap poses of M04 pixel-equal |
| R7-2 | `fk.scapulohumeral(E, sk)` (S1, S2): rise from the collar bone; `joints.json` scapula range in collar-bone degrees (S3). | tops 6.0 / 3.1 / 6.9 / 3.3 / 5.8 within 0.1; M04 values equal today's at E = 0, 30, 90, 150 |
| R7-3 | `solve.arm_pose` passes the turn; the solver uses S1 to S4 in place of H6 (second pass, as H6's hanging case). | fist on the path < 1e-6; step limits pass on all lifts; press M04 differs from A11 by <= 1.9 px of block rise and nothing else; shrug height per body as S3 |
| R7-4 | Neck by N1; the path outline takes the level head (N2); head scripts removed (N3). | head tilt in the world <= 0.5 deg on every frame of every lift; gear to head >= 0.9; neck step <= 2 deg per 1/24 rep |
| R7-5 | `solve.gear_for(sk, lift, weight)` (W1, W2); `gear.make_barbell(plates)`, `make_dumbbell(radius)`; `checks.gear_samples` reads the built sizes. | the table of section 3; shown load within one plate step of the asked load; M04 press gear = bar 20 + 10 |
| R7-6 | W3, W4: balance, timing, keys and clearances read the built gear. | gear to thigh, chest, head >= today's limits at 0.5 x, 1 x and 2 x the default weight; M04 default tracks within 0.3 px of A11 |
| R7-7 | `solve.support(sk, posture)` -> root and range; `balance_posture` uses the range (B2, B3). | the standing tracks hash-equal to A11; a seated press (test-only lift): hinge, leg lean and ankle exactly 0 on every frame |
| R7-8 | The bench as gear (B1) and the seated and lying body poses. | seat tops as section 4 within 0.5 px; seated: thigh level within 2 deg, shoes flat; lying: hips, chest and head on the bench top within 0.5 px |
| R7-9 | Up as a direction in the arm rules (B4). | every standing track hash-equal; a bench press (test-only): forearm within 2 deg of the world's vertical at the bottom, fist within 1 px of straight above the shoulder at lockout, step limits pass |
| R7-10 | Bent over (B5), with the two options of risk 1 measured side by side. | support point inside the support; hip <= 120; load >= 1 px clear of the knees; the hinge printed per body; a bent-over row (test-only) inside the step limits |
| R7-11 | `rep.set_track(lift, reps)` (P1 to P3). | every link inside the speed limits; gear never inside the body (the chest and head faults of section 5 are gone); the pose is continuous at every join; the set starts and ends in the rest pose |
| R7-12 | Render, one Blender at a time, side view, M04 and F00: shrug, bar press, seated press, bench press, bent-over row, and one set of two reps with its start and end. A new page; `technique.html` is not touched. | the page loads, plays, no console errors |
| STOP | The owner judges: blades and traps, the head, the plates, the three new postures (risk 1 first), the set start and end. | |

---

## Lockout stack (fix round): the overhead lockout is stacked whatever the weight

Planning only. No engine file was changed, nothing was rendered. Prototype in `plan/arm_general/stack/` (`st.py`, numpy only, the LIVE engine read-only: `solve.solve_lift` arm tracks, then the posture rules copied into the script). Logs: `today.log`, `rule.log` (two rules that do not work), `rule2.log` (the rule), `shares.log` (other weights). Body order M04 / F00 / M44 / M00 / F44.

### 1. What happens at lockout today

The arm solve puts the bar 4 px behind the pulled-back shoulder joint: on a body standing straight up that is **12.5 px behind mid-foot and 7 px behind the hip joints** (the hips of these skeletons stand 5.5 px behind mid-foot, over the ankle). The stack is then made by ONE move: the trunk hinges forward at the hips until the bar is over the hips. That hinge is the engine's "head through": 4.0 to 4.5 deg on every body.

But today the hinge is not asked to stack anything. It is asked to bring the bar toward mid-foot by the strictness g = weight / (weight + 0.25), and the hips do 85 % of that. So the lockout hinge grows with the weight, and only one weight gives the stack:

| Press, weight (g) | lockout hinge today | hips from the bar | stack (gate 2.0) |
|---|---|---|---|
| M04 bar, 0.10 (0.29) | +1.8 | 4.1 px in front | 4.1 FAIL |
| F00 dumbbells, default 0.19 (0.43) | +2.6 | 2.5 in front | 2.5 FAIL |
| F00 bar, default 0.22 (0.47) | +2.8 | 2.1 in front | 2.1 FAIL |
| M00, F44 bar, default 0.30 (0.55) | +3.2, +3.5 | 1.4, 1.3 in front | 1.4, 1.3 |
| M04 bar, default 0.50 (0.67) | +4.4 | 0.2 in front | 0.8 |
| M04 bar, 1.00 (0.80) | +5.3 | 1.2 behind | 1.2 |
| M04 bar, 2.00 (0.89) | +5.9 | 2.2 behind | 2.2 FAIL |

**Why F00 fails and the others do not: it is not her body, it is her weight.** F00 has the lightest default load of the five (thin, untrained, female: body factor 0.45), so the smallest g, so the smallest hinge: her trunk stays 1.3 deg short of the stack and her hips are left in front of the bar (the "forward pelvis" fault of a real press). M04 fails the same way with a light bar (4.1) and the other way round with a very heavy one (2.2). M04's default weight is simply the one whose g happens to give the stack hinge.

**Raising the strictness at lockout does not work** (the builder's first idea, measured as "g to 1" in `rule.log`): g -> 1 brings the bar over mid-foot, the hips do 85 % of that, the hinge goes to 6.0 to 6.7 deg and the hips end 3.1 to 3.7 px BEHIND the bar on all ten presses (stack FAIL x10, hinge step FAIL on five). The stack is not a matter of how strict the balance is; it is a different condition.

### 2. The rule (real overhead-press technique, as three lines of the standing rules)

| Rule | Real technique | What the engine does |
|---|---|---|
| **K1 Lock factor** | The lockout begins when the bar has cleared the head. | lock = s x smooth((load height - head top) / `margin`). It already exists: it is the factor that fades the layback R4 ("ribs down": the spine is straight at lockout, checked by `lockout_spine`). No new number. |
| **K2 The hips go under the bar: the stack hinge** | Head and chest through, glutes tight, no forward pelvis: bar, shoulder and hip on one vertical line. | At the lockout frame find the hinge that puts the load straight over the hip joints (Newton on fk, spine straight). The difference to the balance hinge of that frame is ONE correction, added to every frame x lock. It does not depend on the weight. |
| **K3 The legs place the stack on the foot** | The whole stacked line stands over the foot; a heavy bar closer to mid-foot. | The legs keep what the balance rules gave them. Only if the stacked load is then further behind mid-foot than g allows (heavy sets, where K2 takes hinge away), the legs lean the whole line forward to that limit, same fade. A light bar is allowed to end CLOSER to mid-foot than its g asks; it is never pushed back. |

Order inside `balance_posture`: today's rules for every frame, then K2 and K3 at the lockout frame, then the correction x lock, then the smoothing as now. Per-lift input: none. A lift whose load never rises over the head has lock = 0 and is untouched.

### 3. Prototype numbers (`rule2.log`, default weights)

| | stack today | stack with the rule | lockout hinge today -> rule | hinge correction | bar from mid-foot today -> rule |
|---|---|---|---|---|---|
| press_bar | 0.8 / **2.1** / 1.0 / 1.4 / 1.3 | 0.9 / 0.8 / 0.9 / 0.8 / 0.8 | 4.4 -> 4.2, 2.8 -> 3.9, 3.8 -> 4.0, 3.2 -> 3.9, 3.5 -> 4.1 | -0.1 / +1.1 / +0.2 / +0.6 / +0.7 | 4.6 -> 4.6, 6.8 -> 4.9, 5.4 -> 5.1, 6.0 -> 4.9, 5.9 -> 4.8 |
| press_db | 0.9 / **2.5** / 1.3 / 1.8 / 1.9 | 0.8 / 0.8 / 0.9 / 0.8 / 0.8 | 4.1 -> 4.2, 2.6 -> 4.0, 3.7 -> 4.2, 3.0 -> 3.9, 3.1 -> 4.0 | +0.1 / +1.4 / +0.5 / +0.9 / +1.0 | 4.9 -> 4.8, 7.2 -> 4.9, 5.7 -> 5.0, 6.4 -> 4.9, 6.6 -> 5.0 |

- Every body now locks out the same way: hinge 3.9 to 4.2, bar 4.6 to 5.1 px behind mid-foot. Shoulder 0.8 to 0.9 px and hips 0.2 to 0.6 px in front of the bar.
- Nothing else moves: load line ok on all ten, leg lean unchanged (correction 0.00 on nine, +0.3 on M04 bar), gear to head, turn, fist step and jump equal within 0.05, the same posture and leg lines pass and fail as today (no new failure). The correction is alive on 11 to 13 of the 24 samples.
- Other weights (`shares.log`, M04 and F00): weight 0.10 stack 4.0 -> 0.8, and the `lower_body_moves_less` failure of that light press goes too. Weight 1.00 stack 1.2 to 1.4 -> 0.9; weight 2.00 stack 2.2 to 2.4 -> 0.9 to 1.0.

### 4. Risks

1. **Heavy overrides need the legs (K3) and the leg step then breaks its limit.** At weight 1.00 and 2.00 the legs lean 2.6 and 3.9 deg more at lockout (ankle 9.5 and 10.9 of 20) and `leg_step` fails (limit 1.5 deg per sample). No default weight comes near (largest default g 0.67, leg correction +0.3). For K3 the fade should start earlier, with `s` (load carried) instead of lock: step S3, not prototyped.
2. **The bar still ends about 5 px behind mid-foot**, over the ankle. That is how these skeletons stand (hips 5.5 px behind mid-foot at rest) plus the strictness g. A bar truly over mid-foot needs 6 deg of leg lean at every lockout (measured: "stack mid" in `rule.log`, ankle 11 deg, leg step and `lower_body_moves_less` fail). Not proposed.
3. **The stack hinge is the overhead key in disguise**: 4 px behind the shoulder gives 4 to 4.5 deg of forward trunk. If round 7 or the face-free rule moves that key, the lockout lean moves with it (1 px = about 1.1 deg).
4. The stack is taken over the HIP JOINTS (the hinge turns about them, so the answer is exact in one Newton run). The gate measures the pelvis joint; they are the same in y on the five bodies (0.0 px apart), not checked on the other 45.
5. My posture column was run with the default limits of `checks.posture_checks` (M04 and M44 show `ankle_limit` / `ankle_step` today AND with the rule); the builder's tests use their own limits. Compare lists, not the word FAIL.
6. Prototype: 2 presses x 5 bodies, level head on, 24 samples. Not run: the other 45 bodies, round 7 gear, anything rendered.

### 5. Builder steps (one change each; numbers only; 5 bodies, then all 50)

| Step | Change | PASS test |
|---|---|---|
| S1 | `solve.standing_inputs` also returns `lock` (K1). Nothing reads it. | every track hash-equal; lock = 0 on every frame of the 7 non-press lifts; lock = 1.00 at the lockout frame of both presses on 5 bodies |
| S2 | `solve.balance_posture`: K2 and K3 (the lockout correction x lock, before the smoothing). `families.json` `_standing`: one line of why, no new number. | `tests/load_balance.py` with `KNOWN_STACK` EMPTY: stack <= 1.2 on the ten presses (prototype 0.8 to 0.9), load line ok; lockout hinge 3.8 to 4.4 on every body; leg lean, gear to head, turn, fist, jump within 0.1 of before; a1 to a10, step6 (bar and --db), step11, t2_checks PASS; g5_rules rebased for the two presses only (every other lift byte-equal) |
| S3 | A weight test `tests/s3_stack_weights.py`: both presses, M04 and F00, weight 0.1 / default / 1.0 / 2.0. If the leg step fails at 1.0 or 2.0, fade the LEG part of the correction with `s` instead of lock. | stack <= 1.2 and load line ok at all four weights; leg step <= 1.5 and hinge step <= 2.5; `lower_body_moves_less` ok at weight 0.1 |
| S4 | All 50 bodies, both presses, default weight (numbers only, no render). | stack <= 1.2 on 100 of 100, or the bodies listed with their numbers; hip joint and pelvis joint within 0.2 px in y at lockout on all 50 |
| S5 | Re-solve and re-render the two presses for `technique.html` (side view, M04 and the F00 switch; one Blender at a time). | the page loads; open the lockout frame of press_bar F00: trunk, bar and hips read as one line |
| STOP | The owner looks at the F00 lockout, and at risk 2 (the bar over the ankle, not mid-foot). | |
