# 03 Buddy turn: generic lift, then idle

Status: done (12 Dec 2026, branch claude/strange-bassi-6ae282). Needs owner: answered (reuse the squat frames of docs/moodboard/animation). Spec rule 6. D232, D233.

## What

- On DONE the buddy plays one lift (about 2–3 s), then goes back to the idle breath loop.
- The two curl cards play the curl once (D227). Every other card plays the generic lift.
- No clock, no countdown. Taps during the lift work at once; a new DONE restarts the lift.
- Reduced motion: no lift, a short flex instead (as today).

## Ask first

- Generic lift: new frames from the art tools, or reuse existing frames (squat frames in docs/moodboard/animation)?

## Done when

- Widget test: after DONE the lift notifier fires once; after the lift the sprite is idle.
- Phone check of one curl card and one other card.

## Notes (done)

- Trigger: `LifterFx.lift` (`area_life.dart`), a counter. `_hit` in `workout.dart` adds 1 (one line). UNDO does not fire it.
- `CharacterSprite` (`sprite.dart`) listens only when it has a `move` listenable, so only on the workout; never in the tile, the profile or setup.
- Curl cards: the curl plays once (22 ticks at 10 fps, 2.2 s), then the breath loop. The curl does not loop while the card shows any more (D225 (4), D227 change). The curl files are loaded when the card shows, so DONE starts the rep at once.
- Every other card: the generic squat, 2.3 s, then the breath loop. A new DONE restarts the lift. Another card stops a curl.
- Taps are never blocked: the lift is only a picture.
- During a lift the flex of a new set does not play (the lift replaces it).
- Tests: `test/buddy_turn_test.dart` (new), `test/lifter_curl_test.dart` (plays once, restarts), `test/dialogue_bar_test.dart` (DONE fires the lift once, UNDO does not).
- Choice: the squat frames in `docs/moodboard/animation` are the OLD bodies (before D226). Their pixels do not match the new boxy body, hair and outfits. So I reuse their poses and timing, not their pixels. I measured the head drop per pose in the frames: top 0, d1 2, d2 3, d3 5, bottom 6 art rows (same on all bodies). The app takes that many leg rows (art rows 44..53) out of every layer, the same way the height model works (D64). Every look and outfit works, and no new art is needed. Data: `squatSteps`, `squatLegRows`, `squatRows` in `lifter_anim.dart`.
- Choice: two reps with the top pause between them (2.3 s); one rep (0.9 s) is too short for "2–3 s".
- Choice: arms down, no bar (a bodyweight squat). The old frames hold a front-squat bar at the shoulders; the new body has no arm frames for that. A bar can come with the per-pattern animations (D233).
- Choice: animations off (reduced motion): no lift and no flex, the same as the flex today (it is off with animations off).
- Choice: if the curl files are missing or broken, DONE on a curl card plays the squat.
- Choice: the press (D225) is still off; if it comes back, it also plays once after DONE.
- Phone check (OPPO LRV4L7TSW8T4BECU, release build with the upload key, `adb install -r` via `pm install`, test data): done.
  - Seated Barbell Shoulder Press (no move): DONE -> the squat dips (legs shorter, nothing clipped), then full height again. Strip: `docs/moodboard/lifting-buddy/app_t03_squat_phone.png` (before, two shots in the lift, after).
  - Dumbbell Bicep Curl (ADD EXERCISE, FOCUS ARMS): DONE -> the curl with two dumbbells, then idle with no gear. Strip: `docs/moodboard/lifting-buddy/app_t03_curl_phone.png` (in the rep, in the rep, after).
  - The USB link to the phone dropped many times; the shots are from one shell command on the phone.
