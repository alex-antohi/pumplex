# 08: Live hub bar and buddy facts

**What to build:** On HOME the bar is live: START WORKOUT (big); NEW WORKOUT, EDIT PLAN, HISTORY. NEW WORKOUT turns the bar into PLAN DAY (the PLAN sheet, new plan day), JUST TODAY (CHALK, one-off workout) and BACK. The bubble gives fact lines about the open day (`buddy.hub.*`): "Today: LEGS. 5 moves. Last LEGS: 8 days ago.", "Today is LEGS. PUSH instead: tap START WORKOUT.", "No plan yet. Make one, or pick moves for today." A tap on the Buddy on HOME gives the next fact about the open day. HISTORY puts a history line in the bubble.

**Blocked by:** 01 (Bar takes a button set per state (prefactor)), 02 (Buddy tap gives a TIP), 07 (HOME day ladder)

**Status:** built on `claude/buddy-hub-08-34229e`, phone checked (13 Dec 2026)

Spec: `../buddy-hub/SPEC.md`. Decisions: D271, D273, D279. Mockup: `docs/moodboard/buddy-hub/index.html`.

- [x] HOME bar shows START WORKOUT, NEW WORKOUT, EDIT PLAN, HISTORY; LAST TIME is not a button.
- [x] NEW WORKOUT → PLAN DAY opens the PLAN sheet, JUST TODAY opens CHALK, BACK restores the bar.
- [x] The bubble shows the right fact line for today, another day and no plan (line picker tests).
- [x] A Buddy tap on HOME gives the next fact line; facts only.
- [x] New texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Tests on the spec's seams (whole app by widget key; the buddy line picker where lines change). Old tests that assert replaced behaviour are updated, not deleted.
- [x] `flutter analyze lib test` is clean; only the touched test files run while working.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian (`workout_layout_test` where layout changes).
- [x] Phone check with `tools/phone/check.ps1` on `com.alex.pumplex` only; screenshots read (nothing clipped or overlapping). *Done with adb on a release build (OPPO), not `check.ps1`.*

## Choices (ticket 08)

- The branch holds tickets 01, 02, 03 and 07. TIP left `BarSet.workout`. Tickets 04, 05 and 06 are not merged here.
- `BarSet.home` and `BarSet.newWorkout`. `BarButton.quiet` is the look of BACK. Both sets have two rows, the same height as the workout bar here.
- The bar on HOME does not dim with the world: only the stage front behind it does.
- The quest card has no START WORKOUT and no EDIT PLAN link now. NO PLAN keeps MAKE A PLAN and JUST TODAY.
- With a plan, the FREE WORKOUT row shows only when moves are picked (JUST TODAY), so the lifter can start them. After CHALK closes with picks, that card is open. With no plan it works as before.
- START WORKOUT is off on NO PLAN with no picked moves. EDIT PLAN on NO PLAN, LAST TIME or FREE WORKOUT opens the PLAN sheet with no given day.
- PLAN DAY opens the PLAN sheet on the first empty day, or on a new one. A close with no change saves nothing. DONE saves the empty day, as ADD DAY does.
- The bubble: `hubFacts` and `hubHistory` in `lib/game/buddy.dart`. A Buddy tap steps through: the day, its last workout's set count, the top set last time of each move. HISTORY: the count and the last workout of the plan day; all workouts on LAST TIME and the free card. HOME's bubble may use 4 lines.
- A day never done with no move history has one fact only, so a tap changes nothing.
- A plan whose days are all empty reads "No plan yet".
