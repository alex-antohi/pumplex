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
