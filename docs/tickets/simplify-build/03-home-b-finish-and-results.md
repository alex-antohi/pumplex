# 03: Home B, FINISH, auto-save and result lines

**What to build:** FINISH on the exit sign shows only while a workout is open and asks SAVE, DISCARD or KEEP GOING; CANCEL goes. SAVE goes straight to the next plan day with the result lines (sets, exercises, XP, a new best) in the bubble; the results state and its BACK HOME / SEE SESSION buttons go. The lines stay until the next Buddy tap or set. A workout with no new set for 4 hours is saved at app open or on resume, ending at its last-set time, and the Buddy gives its result line once. HISTORY is one more fact in the Buddy tap cycle. On one tap the bursts play LET'S GO!!!, FIRST SET!, then LEVEL.

**Blocked by:** 02

**Status:** ready-for-agent

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D376–D378, D427, D430, D431.

- [ ] End a workout in 2 taps (FINISH, SAVE).
- [ ] DISCARD removes the sets and their XP.
- [ ] Auto-save: a workout with a last set 4 h ago is saved at open and on resume; its end time is the last-set time.
- [ ] The open workout saves its last-set time, its card list and its set order.
- [ ] No results state; result lines stay until the next Buddy tap or set.
- [ ] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [ ] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [ ] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [ ] `flutter analyze lib test` is clean.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [ ] Emulator check (see README): debug build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).
