# H3: Day pages

**What to build:** before the first set a sideways swipe on the list changes the day: plan days in order from today's, then + NEW WORKOUT. Dots under the sign show the pages; the swipe locks from the first set until SAVE or DISCARD. With no plan but past workouts, the first page is LAST TIME. + NEW WORKOUT makes a new plan day and opens CHALK; JUST TODAY goes. The day rows and the LAST TIME row go.

**Blocked by:** H2.

**Status:** ready-for-agent

**Spec:** stories 20–26; D448, D450, D455, D457.

- [ ] No `PageView`: `SwipeCarousel` (`carousel.dart`) on the list area; at settle `openCard(key)` and the list scrolls to the top.
- [ ] Pages: plan days in order from today's day, then + NEW WORKOUT; dots under the sign (D448).
- [ ] The swipe is locked from the first set until SAVE, DISCARD or auto-save, and unlocks after the delete of the only set (D448, D457).
- [ ] With no plan and past workouts the first page is LAST TIME, shaped like a plan day; with a plan there is none (D450).
- [ ] + NEW WORKOUT makes a new plan day and opens CHALK; no plan, no history: + ADD EXERCISE makes DAY 1 (D455).
- [ ] JUST TODAY, the one-off picks (D429), the day rows and the LAST TIME row are gone, with their code and texts (D455, D448, D450).
- [ ] The swipe works on titles, thin rows and the end block; the open row keeps its drags (D456).

- [ ] New texts in en and ro; no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse, never look-alikes: `showChalkSheet`, `showExerciseEdit`, the DAY sheet, `PxIcon('trash')`, `PxIcon('edit')`, `ArcadeKeypad`, the FINISH dialog.
- [ ] Tests first (tdd skill), by widget key, with real phone insets (top about 36 dp plus a bottom inset), at 360 x 780 and 360 x 791 dp, English 1.0 and Romanian 1.6.
- [ ] The flow tests in `test/flows/` that this ticket changes are updated to the new rules (D-numbers), never weakened; run the flow files one at a time.
- [ ] `flutter analyze lib test` is clean; only touched test files run.
- [ ] Merged into the branch `home-list` (fetch first), pushed; never `main`. The OPPO tester checks after the merge.
