# 05: DAY sheet and + NEW WORKOUT

**What to build:** The pencil on the open card's day line opens one DAY sheet: on a plan day the name, MOVE EARLIER / LATER and REMOVE DAY (asks first); on a one-off card only SAVE AS PLAN DAY, also during a workout. A + NEW WORKOUT row at the end of the ladder opens PLAN DAY | JUST TODAY | BACK in the bar. With no plan, the empty card shows BUILD A PLAN and ADD EXERCISE; BUILD A PLAN opens the GEAR rack first when no gear is set and builds a fresh plan. The YOUR PLAN sheet, EDIT PLAN, MAKE A PLAN and REPLACE YOUR PLAN? go. With 7 plan days, PLAN DAY and SAVE AS PLAN DAY are off and the bubble says PLAN IS FULL.

**Blocked by:** 04

**Status:** done

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D388–D391, D429, D432.

- [x] PLAN DAY adds an empty day and opens CHALK; JUST TODAY opens an empty one-off card and CHALK.
- [x] One-off picks before the first set stay after an app close; a one-off card never changes the plan.
- [x] Removing every day shows BUILD A PLAN.
- [x] The YOUR PLAN sheet is gone; all its jobs are on the card, EDIT or DAY.
- [x] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [x] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [x] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [x] `flutter analyze lib test` is clean.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [x] ~~Emulator check~~ replaced by the OPPO tester (README, "Device checks").

## Built (13 Dec 2026)

- `lib/views/day_sheet.dart`: the DAY sheet (name with the app keyboard, MOVE EARLIER / LATER, REMOVE DAY; on a
  one-off card SAVE AS PLAN DAY) and BUILD A PLAN with the GEAR rack. `plan_sheet.dart` is gone.
- The pencil (`day-edit`) is after the day name before the first set, and at the left of the sign strip in a
  one-off workout.
- `store.dart`: `newOneOff`, `addPlanDay`, `moveDay`, `renameDay`, `removePlanDay`, `buildFreshPlan`, `planFull`.
  Move and rename keep the draft (the CRITICAL! roll stays).
- BUILD A PLAN is on the ADD EXERCISE card whenever there is no plan, also over a LAST TIME card (NEXT reaches it).
- Phone bug 1: the phone back on PLAN DAY | JUST TODAY | BACK is BACK.
- Phone bug 2: the last line of the rows is fixed: LAST TIME (else the one-off picks) and + NEW WORKOUT. The days
  over it scroll. Rows are 36 dp, the title row is 30 dp, and an empty card gives its room to the rows.
- Fixed on the way: the GEAR RACK title overflowed at text size 1.6 in Romanian.
- Tests: `test/day_sheet_test.dart` (takes the place of `plan_sheet_test.dart`), `test/new_workout_test.dart`, the
  ticket 05 flow tests (on). Two wrong guesses fixed there: the day name is not a `TextField`, and a paladin
  lights 5 tools, not 2.

### Choices to check

- At 360 x 780 dp an exercise card leaves room for 2 lines of rows. With 3 plan days, 1 other day shows and the
  next one needs a scroll.
- JUST TODAY starts empty: the earlier one-off picks go.
- `ChalkPick` (CHALK adding to a plan day from the old sheet) has no caller now. Ticket 08 works in that code, so
  it stays for a later clean-up.

### Checks

- Touched test files: all pass. `flutter analyze lib test`: clean. No emulator or phone.
