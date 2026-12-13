# 06: Setup in 2 steps

**What to build:** Setup is CHARACTER (sex, head, HEIGHT, MUSCLE), then CLASS with the MODE slider and LET'S GO!!!. The area is the class home area. LET'S GO!!! builds the first plan from the class gear, whole body and the mode's size and split, and the home opens on plan day 1, so a new player logs the first set in 3 taps. The STARTING AREA step, READY? and the UPGRADE scene go. WEIGHT, language and sound move to the profile BODY tab.

**Blocked by:** 02

**Status:** ready-for-agent

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D400–D405, D409 (MODE label), D417 (UPGRADE scene).

- [ ] New player: NEXT: CLASS, LET'S GO!!!, LOG SET = first set.
- [ ] The CLASS step fits 360 x 780 dp with the mode card and LET'S GO in the bar.
- [ ] Language follows the phone; sound starts on.
- [ ] The welcome burst stays.
- [ ] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [ ] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [ ] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [ ] `flutter analyze lib test` is clean.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [ ] Emulator check (see README): debug build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).
