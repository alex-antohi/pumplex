---
title: "14: Barbell curl solves on the 8 corners"
aliases: [style ticket 14]
type: analysis
created: 2026-12-14
updated: 2026-12-16
tags: [body-engine, style-rule, ticket]
status: ready-for-agent
sources: [grill_style_rule_2026-12-14.md]
---

# 14: Barbell curl solves on the 8 corners

**What to build:** Run the lift engine's barbell curl on the 8 rule-built corners, to show that the new bodies work with the lifts.

**Blocked by:** 13

**Status:** ready-for-agent. The curl runs on all 8 corners, but no corner passes all checks. The arm inside the body needs an owner decision.

- [ ] The barbell curl solves on all 8 corners with the engine's normal checks.
- [x] Any failed check is listed with its body, not hidden.

## Result (16 December 2026, after the two fixes)

The owner said yes to two fixes in the lift engine: the elbow formula (fix 1) and the upper arm clear of the trunk (fix 2). **Fix 1 is done. Fix 2 is not solved.** Cause 3 (hand step) and cause 4 (lean step) were not part of the work.

| Fault | M00 | M04 | M40 | M44 | F00 | F04 | F40 | F44 |
|---|---|---|---|---|---|---|---|---|
| Hands on their goal, bar hand distance (fix 1) | pass | pass | pass | pass | pass | pass | pass | pass |
| Bar through the body (fix 1) | pass | pass | pass | pass | pass | pass | pass | pass |
| Arm inside the body, <= 0.5 cubes (fix 2) | 1.93 | pass | 2.12 | 2.22 | pass | pass | 2.51 | 2.27 |
| Biggest hand step, <= 5 px (cause 3) | 7.9 | 7.7 | 7.2 | 6.1 | 8.1 | 7.8 | 7.1 | 6.6 |
| Body lean step, <= 1 deg (cause 4) | pass | 1.37 | pass | pass | pass | 1.10 | pass | pass |
| Speed jump ratio, < 0.7 | pass | pass | pass | pass | 0.71 | pass | pass | pass |

All other checks pass on all 8 (joint ranges, gear inside, bar tilt, elbow drift, grip roll, face, balance, lean, toe slide, mirror, picture edges, solver reach). No pass line is changed. No body has a fix of its own.

Runner, numbers and pictures: `docs/moodboard/lifter-3d/style_rule/lift/`. Page: `lift/index.html`. Numbers: `lift/results.json`. The mesh checks use the new bodies (one closed cube mesh for each engine part) on all 24 frames of one repetition.

## Fix 1: the elbow formula

`engine/ik.py` (`arm_ik`, `arm_ik_batch`) now uses the depth (y) of the shoulder, elbow and wrist. No other file of the engine is changed.

- Forward kinematics of the solved arm reaches the goal: error 0.000000 on 400 random goals for each of 8 new and 5 old skeletons.
- Old bodies M04 and F44 (curl, hammer, press, raise): largest joint angle difference 0.000 degrees, hand difference 0.0000.
- The engine tests for arm and curl give the same results before and after. Some of them failed or crashed before the fix too (`a1_keys`, `a2_path` on the M04 press, `a4_curve`, `g1_hand`).
- F00 speed jump ratio is now 0.71. It passed before this fix.

## Fix 2: arm inside the body (open)

`skeleton_file.py` now writes `rest_abduction_deg` into the 8 skeleton files. No other value in them changed. The engine does not read it yet, because no tried rule worked.

- **Cause.** The solved upper arm is angled in by 3 to 5 degrees when it hangs (up to 10 degrees at the top on F44). The engine derives a bar grip that is narrower than the shoulders (0.80 to 0.925 shoulder widths). A turn of 3 to 5 degrees outward takes the hanging upper arm out of the trunk. `rest_abduction_deg` (the angle of the whole straight arm down to the hip) is more than the upper arm needs.
- **Tried: at least `rest_abduction_deg`.** The curl bend falls to 50 to 66 degrees on the six bodies with a rest angle.
- **Tried: never angled in.** The path search swings the elbow forward and angles the arm in, up to 29 degrees. More cubes are inside.
- **Why it does not work.** With a narrow bar, the engine's limits cannot give all of these at the same time: straight wrists, forearm twist in range, upper arm still, upper arm not angled in, full elbow bend.

**The owner decides which one gives way:**

1. A wider grip with a shorter bend (M00: bend 100 degrees at 0.9 shoulder widths, 82 at 1.2).
2. Wider wrist or twist limits.
3. Accept the overlap (about 2 cubes).
4. Change the body: about 2 cubes more space under the armpit (style rule).

## Other open causes

- **Hand step per frame.** Not caused by the new bodies: the old M04 curl track has 8.1 px. The rep is 24 frames long. The owner can change the limit or the rep length.
- **Lean step on M04 and F04.** The old M04 track has 1.36 degrees. These two bodies have a high load (muscle 4, fat 0).

## The moving pictures

- M04, F44, M44 and F00, 14 pictures for one repetition, front and side (90). Camera, sun, outline and colours of `style_rule/render/`. The bar uses the gear tones of `engine/lift_render.py`.
- Each picture puts the posed body on the cube grid again (the idea of `render/turn.py`, in 3D). The bar moves in whole cubes.
- Seen: hands on the bar, arms attached, bar in front of the thighs and the belly. The light patches change shape a little from picture to picture.
- **Shoulders (owner mark, fixed).** F44 lost the top of the shoulder at the top of the curl. The cause was `level()` in `lift/render_blender.py`, not the engine. The new rule (`lift/cubes.py`) removes only a bump of 1 or 2 columns, at most 2 rows. Check `lift/shoulders.py`: all 8 bodies, 24 frames, at most 1 row lost, no spike. The still pictures (`render/turn.py`) lose at most 1 row, so they do not have this fault.
- **Join of arm and trunk (fixed).** A V notch stood between the shirt and the arm (M44 7 rows, F44 6, M40 3, F40 2). `join()` in `lift/cubes.py`, in the picture only: the arm top loses at most 2 rows, then the empty cells are filled with arm cubes, so the top line does not go down and up again. `lift/shoulders.py` now also checks this (at most 1 row). It failed on the old pictures and passes on all 8 bodies, 24 frames. The flat line is about 2 rows higher, against the shirt, than in the still pictures.
- **Bodies in these pictures:** exported 16 December 2026 at 12:36, before the last wrist and F13 shoulder change of ticket 15.
- **Calm head, trunk and legs (in the code, not yet in these pictures).** The lines flickered because a lean of a few degrees was resampled. Parts that turn less than 8 degrees now move as whole cubes and keep the light normals of the still body (`lift/cubes.py` `shifts()`). `lift/steady.py`: the front picture of head and trunk equals the still picture in 100 % of the cells, 8 bodies, 24 frames (old picture step: 88 to 95 %). The shoulder check (`shoulders.py`) has not run on this step yet.
- **Solve on the final bodies (16 December 2026).** All 8 solved again. The check values are the same as before (only the F44 lean step changed, 0.60 to 0.61), because the joints did not move.
- **State of the pictures.** F44, M44 and F00 in `lift/frames/` are old: bodies and picture step from before the two points above. M04 is not rendered. Rendering waits for a go-ahead.
- **Arm outline test (NOW / BLACK / DARK SKIN): paused by the owner.** `lift/outline.py` and the id pass stay, off by default (`IDS=M04`). No page.
- **Phone renderer:** `lib/lab/lifter_live.dart` does not resample cubes, it turns the cube faces and samples them per pixel, with no whole-cube steps. So thin lines can flicker there too (not tested).
- **Elbow point (top of the curl).** A single cube at the bottom of the elbow. It is the shape of the posed elbow: it is the same without `even()`. Not changed.
- **Also seen.** A short black line behind the knee in some side views, and single black pixels near the fists at the top. Not examined.
- **Dark spots on the forearms (front view).** Cause: the colour codes of the body. The forearms and fists have darker skin codes (1,0) and (1,1). The curl turns the palm to the front, so these cubes face the camera. A test picture with normal skin codes has no spots. The codes are not changed.

Run again from `docs/moodboard/lifter-3d/`:

```
uv run --with numpy --with scipy python -B style_rule/lift/run.py
uv run --with numpy --with scipy python -B style_rule/lift/run.py render
uv run --with numpy python -B style_rule/lift/shoulders.py
uv run --with numpy python -B style_rule/lift/steady.py
```

## Related

- [[style-tickets]]: all style rule tickets
