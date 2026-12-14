# Shape pilot: progress (builder log)

Build: `powershell -File pilot/build_body.ps1 -Body <M04|M00|F00|M44|F44> [-Variant FLAT|MEDIUM|ROUND] [-Shoe <length scale>]` -> `pilot/<Body>_<Variant>/` (M04: `pilot/M04/`). k: FLAT 0.45, MEDIUM 0.70, ROUND 0.95. Default variant FLAT, default shoe length = M04's for every body (owner pick 2026-12-11, toe -20 px; only the width follows the art).
Identity: `powershell -File pilot/identity_m04.ps1 -Pixels` (M04 through the chain vs today's lifter_base4: meshes, joints json, 0 / 45 deg renders).
M04 keeps its designed tables in the scripts (`if BODY != 'M04'` takes the rule from `pilot/shape_rule.py`, a port of shape_plan/compute.mjs). The make scripts take `--shape=FLAT|MEDIUM|ROUND` (make_legs2 already used `--variant` for the leg look) and make_legs2 takes `--shoe=`.

## Owner pick
2026-12-10/11: FLAT is the FINAL owner pick (k 0.45). FLAT is the default of `--shape` and the build. The page shows only the FLAT bodies (no switch). MEDIUM and ROUND builds and frames in pilot/ are old (before the shoe-length pick, M00 up to F00 MEDIUM rebuilt) and not used.

## Steps (12 pilot builds = M00 F00 M44 F44 x FLAT MEDIUM ROUND, plus M04)

| Step | Result | Numbers |
|---|---|---|
| 1 port of compute.mjs | PASS | 8310 numbers compared, max diff 0.005 (limit 0.05). M04 torso F table diff 0 |
| 2 torso | PASS (12 builds) | 0 silhouette column differences, depth max diff 0.46 to 0.50 px (limit 0.5), 0 odd edges. Cell rows < 34 exempt (shoulder cap rows 32-33, `min(F,7)`) |
| 3 shorts + thighs | PASS (12 builds) | 0 thigh voxels outside the shorts above row 84. M04 itself has 6 at row 83 (as today, unchanged) |
| 4 torso split, crack at the limits | PASS on M44_ROUND, F00_MEDIUM (cut 15), F44_ROUND, M00_ROUND (cut 24) | chest 35 fwd / 15 back / 15 side / 25 twist with belt 25 / 10 / 12 / 10, 8 poses x 8 angles: 0 NEW enclosed pixels, rest-pose holes 0. (6 min a run, so not all 12 builds) |
| 5 arms | PASS (12 builds + M04) | origin error 0.0000 vs the skeleton, elbow -90 / -140 and wrist +-60: 1 component, 0 holes at the joint. F44 has 2 small pockets at elbow -140 where the folded forearm touches the upper arm (not a crack) |
| 6 legs | PASS (12 builds + M04) | origin error 0.0000, knee 120: 1 component, 0 holes, thigh surface overlap 0 |
| 7 head | PASS (12 builds) | 34 x 31 canvas, front columns equal the 2D art: 0 off in every row above the jaw. Neck width M00 14, F00 10, M44 19, F44 15, M04 16 (as today) |
| 8 assemble + traps | FAIL on the shrug-top crack test; joints PASS | joints vs skeleton: max diff 0.000 on all 12 builds. Seam trap vs chest 0.000000 px. Details below |
| 9 shape_report.json | PASS | 13 files. M44 widest trunk depth FLAT 36 < MEDIUM 43 < ROUND 50 (steps of 7). F44 32 / 37 / 43 |
| 10 shape.html | done | 208 frames (16 angles x 12 builds + M04), all load, no console errors, every frame ends on row 599 (one floor line) |
| identity | PASS | M04 meshes IDENTICAL (207832 vertices, 0 diff), joints json same, 0 differing px at 0 and 45 deg. Re-run after the last shared-code change |

### Step 8 crack test detail
`traps/crack_test.py` copied to `pilot/crack_body.py` (4 scapula poses x 8 angles, only NEW enclosed background px beyond the rest pose count). M04: 0.
After the second try, FLAT / ROUND:
- M00: 8 px (shrug top + 60 deg upward rotation, at the neck, 2 px per diagonal view).
- F00: 0 px.
- M44: FLAT 26 px, ROUND 18 px (shrug top front/back: 7 px at the chest top, X 0 Z -53; upward rotation 60: 1 to 3 px at the shoulder tips).
- F44: FLAT 12 px, ROUND 24 px (shrug top: 4 px at the chest top, 1 to 2 px near the neck).
First try: M00 28 px, M44 22 px, F44 20 px, in the same places. Second try moved the trap and blade rows to M04's cell rows (the doc counts one row up). It helped some and fixed none. Stopped per the two-fails rule; cause not found (trap cut rows or columns, or the neck socket under the shrug, need a look).

### Notes
- Shoes: the first builds forced length 1.23 on every body. Fixed: the default is the rule (M44 / F44 toe -25 px, M00 / F00 -18, M04 -20). The doc's 23 % vs the skeleton's 46 % is a later owner question, noted on the page.
- Head: dump_art.mjs pastes the pictures onto one 34 x 31 canvas for every body but M04; the female ones get the delete lists.
- The page's floor line is a dashed line at frame row 599 of 640.

## Owner pick: shoe length (2026-12-11)
Every body gets M04's shoe length (toe -20 px); only the shoe width follows the body's 2D art. `shape_rule.py` length_scale = 1.0. The shoe question is removed from the page. Rebuilt and re-rendered after this: the 4 FLAT bodies only. The page has no variant switch and no shoe question.

# Round 2 (owner notes, 11 Dec 2026): FLAT only, 4 pilot bodies
Owner answers: arms at rest spread a little (yes); fat legs slimmer below the knee (yes); sloped traps later, as a variant page (not now).
Reference: shape_plan/compute2.mjs, shape_numbers_r2.json. Old state kept: `frames_round1/` (BEFORE frames) and `<Body>_FLAT/*_r1.*` (legs2, base4, report).

| Step | Result | Numbers |
|---|---|---|
| 1 port to shape_rule.py | PASS | 2328 numbers vs shape_numbers_r2.json: max diff 0.005 (limit 0.05). shape('M04') vs round 1: 0.005 (limit 0.01) |
| 2 legs (centre shift, shoe from the ankle) | PASS | origin error 0.0000, knee 120: 1 component 0 holes, thigh overlap 0 on all 4. Inner edge vs round 1: 0.00 px rows 86-117 (shin rows below 117 excluded: the ankle cap follows the slimmer ankle, up to 2 px, as the doc says) |
| 3 shorts | PASS (second try) | first try: 2 px steps (front and back at row 78) on M44. Cause: M04's closing ramp of the shorts hem (FB 0.85 .. 0.25) in make_legs2; with the rule's rows it is dropped for the pilot bodies. Now: steepest step 1.0 px on all 4, 0 steps above 1.5, 0 thigh voxels outside the shorts |
| 4 torso, arms | PASS | step 2 (depth max diff 0.45 to 0.50, 0 odd edges, silhouette = the symmetrised art core), step 5 (origin 0.0000, joints 1 component, 0 holes; F44 3 pockets at elbow -140 where the folded arm touches), step 4 crack at the spine limits PASS on M44 (cut 25) and F00 (cut 15): 0 new enclosed px |
| 5 head | PASS | F00 and F44 head box 22 deep, front view = 2D art (0 columns off), ear / visor in the side picture. M00, M44 unchanged |
| 6 checks R8-R10 | see below | shape_report.py, written to shape_report.json |
| 7 M04 identity | PASS | meshes IDENTICAL (207832 vertices), joints json same, 0 differing px at 0 and 45 deg; the 16 M04 frames equal round 1 byte for byte |
| 8 rebuild + joints + crack | joints PASS, crack FAIL (open since round 1) | joints max diff 0.000 on all 4. Crack (new enclosed px over 4 poses x 8 angles): M00 8, F00 24 (was 0), M44 26, F44 20 (was 12): all at shrug top / 60 deg upward rotation, at the neck or chest top. M04 0. F00 and F44 got worse after the female head change (new neck / head base). Not part of this round, not fixed |
| 9 render + page | done | 80 frames (16 x 5), all load, no console errors, floor row 599 on all; BEFORE / AFTER switch (frames_round1); PASS / FAIL marks and notes kept (same localStorage key). M04 frames pixel-identical |

Extra fix in round 2 (R9 mirror): make_torso leaves out a drawn core pixel whose mirror pixel is not core (non-M04 only). The art's top row (cell row 32) is 2 px asymmetric on M44 and F44: 16 chest cells. The step 2 test compares against the symmetrised core.

## Rules 8-10 per body (FLAT, built voxels)
| | M00 | F00 | M44 | F44 | M04 |
|---|---|---|---|---|---|
| R8 volume index (expected) | 0.48 (0.55) ok | 0.44 (0.51) ok | 1.72 (1.65) ok | 1.46 (1.52) ok | 1.00 |
| R9 mirror, different cells | 0 | 0 | 0 | 0 | 8 (trap_L / trap_R, as built today) |
| R9 thigh / shin shared cells | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| R9 rest abduction (plan) | 5.5 deg (5) | 7.0 (6) | 10.5 (7) | 14.0 (13.5) | 0 |
| R9 hand / forearm in or touching the body at 0 deg (cells) | 312 | 360 | 593 | 1090 | 0 |
| R9 upper arm overlap at rest (limit 3) | 0 | 0 | 0 | 0 | 0 |
| R10 chest over waist (>=2) | 2 | 4 | - | - | 5 |
| R10 belly over chest (>=2) / over hips (>=3) | - | - | 7 / 9 | - / 6 | - |
| R10 bust over underbust (>=2) | - | 3 | - | 2 | - |
| R10 glute over lower back (>=3) / over thigh (>=2) | 4 / 4 | 6 / 4 | 5 / 3 | 8 / 4 | 5 / 3 |
| R10 lower-back hollow (>=1.5) | 2 | 2 | 3 | 3 | 4 |
| R1 steepest step built (px per row) | 1 | 1 | 1 | 1 | 2 (shorts, shin) |
| R2 ratios outside range +-0.05 | none | chest max 0.79 (limit 0.77) | calf min 0.79 (limit 0.80) | calf min 0.79 | none |

The abduction is a little bigger than the plan: the check also keeps a one-cell gap on every side and counts forearm and hand cells after rounding. It is written to `shape_report.json` (`rest_abduction_deg`) with the leg centre lines (`leg_centre_x_L`, `skeleton_knee_x`, `skeleton_ankle_x`), `mass_share` per part, part boxes, voxel counts, toe. `render_body.py` reads it (`--straight` turns it off).
Note: the depth_rows of the round 1 reports were keyed 16 rows off (an assembled-frame mistake); the round 2 reports are keyed by cell row and checked against the rule (step 2 / R10 numbers agree).

# Round 3: M40, F40, F04 (FLAT, round 2 rules, built with build_body.ps1)
Only change to shared files: BODIES in shape_rule.py (3 ids), test_step8_joints.mjs list. Shrug crack test skipped (Fable is diagnosing it).
Steps 2, 3, 5, 6, 7 and the joints test PASS on all three (origin 0.0000, joints 0.000, thigh overlap 0, head 22 deep on F40 / F04, 0 odd edges, depth max diff 0.48-0.49). M04 identity PASS.
Round 2 side test (steps 3): M40 one 2 px front step at row 83 (limit: one ledge up to 3), F40 and F04 steepest 1 px.
Rules 8-10: R8 volume index (expected): M40 1.14 (0.91) OUT, F40 1.00 (0.83) ok, F04 0.85 (0.92) ok. R9 mirror 0, legs apart 0, upper arm overlap 0; rest abduction M40 5.5, F40 13.0, F04 6.0 deg. R10 all reads pass (M40 belly over chest 6 / hips 9; F40 belly over hips 6, bust 3; F04 chest over waist 4, bust 2). Ratios just outside +-0.05: calf min 0.79 on M40 and F40.
FAIL: M40 R8: built volume is 25 % above expected (limit 20 %). Not changed (rules not edited); reported.
Page: M40, F40, F04 in a second row under the five (AFTER only, hidden in BEFORE), same turn / marks controls.

# Round 3b (11 Dec 2026): shrug crack test, M40 volume, fat vs muscle legs, stance, hips (SHAPE-RULE.md "Round 3")
Built for the 8 pilots (FLAT) with build_body.ps1 (new -Steps switch, and every Blender call waits while another Blender runs). BEFORE set = pilot/frames_round2/, backups *_r2.* in each body folder. Details and numbers: "Round 3 built" at the end of SHAPE-RULE.md.
PASS: cracks 0 (all 8), seam 0, legs centre on skeleton, calf bulge, thigh inside shorts, hip steps <= 2 px, stance, R8 inside 20 %, M04 identity.
OPEN: strict calf ratio (M40 / F40 .84, M00 / F00 1.00), F44 neck gap 4 px.

## Round 4c (11 Dec 2026)
G3 peak rounding and G4 hips clamp order built, see SHAPE-RULE.md "Round 4c built". BEFORE frames = frames_round4b/. 090 / 270 re-rendered for 7 bodies.
