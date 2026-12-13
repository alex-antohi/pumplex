# 05: DAY sheet and + NEW WORKOUT

**What to build:** The pencil on the open card's day line opens one DAY sheet: on a plan day the name, MOVE EARLIER / LATER and REMOVE DAY (asks first); on a one-off card only SAVE AS PLAN DAY, also during a workout. A + NEW WORKOUT row at the end of the ladder opens PLAN DAY | JUST TODAY | BACK in the bar. With no plan, the empty card shows BUILD A PLAN and ADD EXERCISE; BUILD A PLAN opens the GEAR rack first when no gear is set and builds a fresh plan. The YOUR PLAN sheet, EDIT PLAN, MAKE A PLAN and REPLACE YOUR PLAN? go. With 7 plan days, PLAN DAY and SAVE AS PLAN DAY are off and the bubble says PLAN IS FULL.

**Blocked by:** 04

**Status:** ready-for-agent

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D388–D391, D429, D432.

- [ ] PLAN DAY adds an empty day and opens CHALK; JUST TODAY opens an empty one-off card and CHALK.
- [ ] One-off picks before the first set stay after an app close; a one-off card never changes the plan.
- [ ] Removing every day shows BUILD A PLAN.
- [ ] The YOUR PLAN sheet is gone; all its jobs are on the card, EDIT or DAY.
- [ ] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [ ] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [ ] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [ ] `flutter analyze lib test` is clean.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [ ] Emulator check (see README): debug build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).
