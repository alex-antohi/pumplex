# 01: Rules and bursts

**What to build:** Every set pays 10 XP in every mode; the mode rate, the hidden score cap and the loaded rule go, so a forged exercise pays like any exercise. Past the 10th set of an exercise the burst shows only "+1 SET". FIRST SET! (+50) and CRITICAL! (8%, x3) stay. The level-up is a burst (LEVEL n, NEW TITLE, NEW MARK COLOUR, or one of the 5 levelup lines) that takes no tap and never covers LOG SET; SEE IT goes. Mark colours open only on title levels (SKY at 6). The WORKOUT STARTED! burst goes. The XP total is always a fresh count of the sets that are left.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D381, D406–D411, D428.

- [ ] 10 XP a set in all 6 modes; the forge card's "XP PER SET" line is true.
- [ ] A set past the cap shows "+1 SET" with no "0 XP".
- [ ] LEVEL burst replaces the level card; LOG SET stays tappable during it.
- [ ] SKY opens at level 6; ORANGE 10, VIOLET 15, PINK 20 unchanged.
- [ ] Test first (D408, D428): remove a set in the middle of an exercise; the XP total equals a fresh count of the sets left.
- [ ] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [ ] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [ ] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [ ] `flutter analyze lib test` is clean.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [ ] Emulator check (see README): debug build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).
