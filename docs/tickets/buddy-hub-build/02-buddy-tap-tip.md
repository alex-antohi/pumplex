# 02: Buddy tap gives a TIP

**What to build:** In the active workout, a tap on the Buddy puts the next TIP cue for the card's movement pattern in the bubble; each new tap gives the next cue. A tap during his lift animation ends it at once and shows the TIP. The lifter tap no longer opens the profile; the level bar still does. TIP leaves the bar. World taps never log a set.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

Spec: `../buddy-hub/SPEC.md`. Decisions: D279. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [x] Tap the Buddy: the bubble shows the first TIP cue; tap again: the next cue.
- [x] Tap during his turn: the animation stops at once and the TIP shows (D232).
- [x] Tapping the lifter does not open the profile; tapping the level bar does.
- [x] The bar has no TIP button; no world tap logs a set (D229).
- [x] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [x] `flutter analyze lib test` is clean; only the touched test files run while working.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [x] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping).

## Choices (13 Dec 2026)

- The tap zone is the whole sprite rect (`workout-character`), as before. `WorkoutView._tapBuddy` handles it. Ticket 08 adds the HOME fact line at its first guard.
- HOME and the ADD EXERCISE card have no move, so the tap does nothing there.
- The tap has the selection haptic that the TIP button had.
- `LifterFx.rest` ends a lift at once (squat, press or curl). He stands and idles.
- TIP steps per card, as before (D234). It logs nothing (D229).
- Screen readers: the tap zone is a button with the label `dialogue.tip` (TIP). No new text.
- `onBody` is gone from `WorkoutView`. The level bar (`top-level`) opens the profile.
- Old tests that opened the profile with a lifter tap now tap the level bar.

## Phone check (13 Dec 2026)

- OPPO `LRV4L7TSW8T4BECU` (360 x 791 dp), arm64 release build, `com.alex.pumplex` only, owner's OK. `check.ps1` does not work there.
- Tap: TIP cue 1. Tap again: cue 2. A DUMBBELL BICEP CURL card.
- Tap 0.3 s after DONE: the lift stops and the TIP shows. With no tap the lift still plays at 0.5 s.
- The level bar opens the profile. Nothing is clipped or overlapping.
- Shots: `docs/moodboard/buddy-hub/app_tip_taps.png`, `app_tip_stops_lift.png`.
- The test sets were taken back with UNDO.
