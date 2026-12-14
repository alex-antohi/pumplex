# H3: Day pages

**What to build:** before the first set a sideways swipe on the list changes the day: plan days in order from today's, then + NEW WORKOUT. Dots under the sign show the pages; the swipe locks from the first set until SAVE or DISCARD. With no plan but past workouts, the first page is LAST TIME. + NEW WORKOUT makes a new plan day and opens CHALK; JUST TODAY goes. The day rows and the LAST TIME row go.

**Blocked by:** H2.

**Status:** built

**Spec:** stories 20–26; D448, D450, D455, D457.

- [x] No `PageView`: `SwipeCarousel` (`carousel.dart`) on the list area; at settle `openCard(key)` and the list scrolls to the top.
- [x] Pages: plan days in order from today's day, then + NEW WORKOUT; dots under the sign (D448).
- [x] The swipe is locked from the first set until SAVE, DISCARD or auto-save, and unlocks after the delete of the only set (D448, D457).
- [x] With no plan and past workouts the first page is LAST TIME, shaped like a plan day; with a plan there is none (D450).
- [x] + NEW WORKOUT makes a new plan day and opens CHALK; no plan, no history: + ADD EXERCISE makes DAY 1 (D455).
- [x] JUST TODAY, the one-off picks (D429), the day rows and the LAST TIME row are gone, with their code and texts (D455, D448, D450).
- [x] The swipe works on titles, thin rows, the end block and the open row (H5 ended the drags of D456).

- [x] New texts in en and ro; no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse, never look-alikes: `showChalkSheet`, `showExerciseEdit`, the DAY sheet, `PxIcon('trash')`, `PxIcon('edit')`, `ArcadeKeypad`, the FINISH dialog.
- [x] Tests first (tdd skill), by widget key, with real phone insets (top about 36 dp plus a bottom inset), at 360 x 780 and 360 x 791 dp, English 1.0 and Romanian 1.6.
- [x] The flow tests in `test/flows/` that this ticket changes are updated to the new rules (D-numbers), never weakened; run the flow files one at a time.
- [x] `flutter analyze lib test` is clean; only touched test files run.
- [x] Merged into the branch `home-list` (fetch first), pushed; never `main`. The OPPO tester checks after the merge.

## Built

- `LogStore.dayPages`: the plan days from today's, then `new`; with no plan `last`, `new`; with no plan and no history only `free`. With a plan, `openCard(last)` gives today's day.
- The list has `SwipeCarousel` around it (`day-swipe`). The new day slides in and its list starts at the top. The swipe goes round, as every carousel.
- In a workout the count is 1, so the swipe does nothing and the dots go (D448, D457).
- Dots: `CarouselDots` with a new `height` (32 dp), keys `day-dot-<id>`, right, under the sign. A dot tap opens its page. The bubble starts 8 dp lower when they show. The tap box is small: the sign covers its top.
- + NEW WORKOUT page: the button `day-new`, BUILD A PLAN with no plan, and LOG SET off. With 7 days the button is off and the Buddy says PLAN IS FULL.
- + ADD EXERCISE with no plan and no history: when CHALK closes with a pick, the picks are DAY 1 (`saveTodayAsDay(null)`). With no pick there is no plan.
- Gone with their code and texts: JUST TODAY, the chooser bar (`BarSet.newWorkout`), `picked_moves_v1`, `newOneOff`, `day_ladder.dart`, the day rows, the LAST TIME row, `HubDay.oneOff` and `picked`.
- A free one-off draft is not kept over a restart any more. An open one-off workout from an older version still runs to its end.
- MELT in CHALK keeps the picks of the empty card.
- New or changed texts: `buddy.hub.newWorkout` (A new plan day.), `buddy.hub.noPlan`.
- Tests: `test/day_pages_test.dart` replaces `day_ladder_test.dart` and `new_workout_test.dart`. The day-row test of R5-2 is gone.
- No new D-number. Not checked on a phone: widget tests and test screenshots only.
