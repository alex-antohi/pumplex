# 04: The card is the plan day

**What to build:** A change on a plan day's card changes the plan day at once, also during a workout. EDIT is the only menu for one exercise: variant, SWAP, MOVE EARLIER / LATER, REMOVE (with the set count). CHALK only adds; the card has no trash; the plan has no arrows. A plan-day workout lists the plan day's exercises plus every exercise with sets today; an exercise removed or swapped out keeps its card, marked NOT IN THE PLAN, with its sets until FINISH. DISCARD keeps plan edits. The KEEP CHANGES / SAVE AS A PLAN DAY? sheet goes.

**Blocked by:** 03

**Status:** ready-for-agent

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D384 (EDIT part), D386, D387, D423, D433.

- [ ] SWAP or REMOVE during a workout changes the plan day; the logged sets stay on a NOT IN THE PLAN card.
- [ ] An edit writes only the plan day (one write).
- [ ] No KEEP CHANGES sheet after FINISH.
- [ ] REMOVE lives only in EDIT.
- [ ] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [ ] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [ ] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [ ] `flutter analyze lib test` is clean.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [ ] Emulator check (see README): debug build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).
