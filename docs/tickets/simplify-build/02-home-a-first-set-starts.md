# 02: Home A, the first set starts the workout

**What to build:** The home is one state. The open card is a draft workout in memory: it shows its set ladder and the bar NEXT | LOG SET before any set, and the first LOG SET saves it and starts the workout. The home opens on the open workout, else today's plan day, else LAST TIME (no plan), else an empty card. Other days are thin rows under the card (empty plan days show as EMPTY; LAST TIME stays as a row with a plan); a tap swaps the draft. The rows fold away after the first set. UNDO of the only set returns to the draft. START WORKOUT goes; NEXT MOVE reads NEXT.

**Blocked by:** 01

**Status:** ready-for-agent

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D374, D375, D379, D380, D413 (NEXT), D422, D426, D434.

- [ ] A returning player with a plan logs a set in 1 tap from app open; with only history, also 1 tap.
- [ ] Before the first set nothing is saved (close and reopen: no workout).
- [ ] The opening order holds for all 4 start cases.
- [ ] Empty plan days show as EMPTY rows; LAST TIME row stays with a plan.
- [ ] Day rows fold after the first set and come back after the workout ends.
- [ ] UNDO of the only set leaves no workout and gives the XP back.
- [ ] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [ ] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [ ] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [ ] `flutter analyze lib test` is clean.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [ ] Emulator check (see README): debug build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).
