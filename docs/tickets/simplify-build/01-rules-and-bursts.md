# 01: Rules and bursts

**What to build:** Every set pays 10 XP in every mode; the mode rate, the hidden score cap and the loaded rule go, so a forged exercise pays like any exercise. Past the 10th set of an exercise the burst shows only "+1 SET". FIRST SET! (+50) and CRITICAL! (8%, x3) stay. The level-up is a burst (LEVEL n, NEW TITLE, NEW MARK COLOUR, or one of the 5 levelup lines) that takes no tap and never covers LOG SET; SEE IT goes. Mark colours open only on title levels (SKY at 6). The WORKOUT STARTED! burst goes. The XP total is always a fresh count of the sets that are left.

**Blocked by:** None (can start immediately)

**Status:** done

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D381, D406–D411, D428.

- [x] 10 XP a set in all 6 modes; the forge card's "XP PER SET" line is true.
- [x] A set past the cap shows "+1 SET" with no "0 XP".
- [x] LEVEL burst replaces the level card; LOG SET stays tappable during it.
- [x] SKY opens at level 6; ORANGE 10, VIOLET 15, PINK 20 unchanged.
- [x] Test first (D408, D428): remove a set in the middle of an exercise; the XP total equals a fresh count of the sets left.
- [x] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [x] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [x] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [x] `flutter analyze lib test` is clean.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [x] Emulator check (see README): debug build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).

## Built (13 Dec 2026)

- `xpForSet` takes only the set number and `critical`. The mode table (`difficultyRules`, `xpRate`) is gone.
  `oldSetXp` keeps its own mode rate for the one-time freeze of old sessions; T9 removes both.
- `SessionExercise.score` and `loaded` are still saved but XP does not read them. T9 drops them (D418).
- `lib/views/level_burst.dart` replaces `intro.dart` (and the greyscale freeze of the lifter). It starts when the set's
  own burst text ends (D431), holds 3 s, takes no touch, and sits under the Buddy's bubble. The level sound and the
  heavy haptic play when it shows. A profile or scene change drops it.
- A jump over more than one level names each title or mark colour it opened.
- WORKOUT STARTED! goes; START WORKOUT keeps the haptic and the lifter's flex.
- Words: "XP PER SET: LIKE ANY EXERCISE"; title 2 is "Gym Rookie" / "Novice de Sală".
- Tests: `test/rules_bursts_test.dart`, plus the old XP, ink and level tests updated.
- Emulator: screenshots in `docs/moodboard/simplify-build/01/` (release x64 build, Impeller off).
