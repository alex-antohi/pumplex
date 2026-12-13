# 09: Save and backup

**What to build:** The backup holds everything the player made, now also the chosen variants, and LOAD BACKUP checks the whole file before it writes anything: a good file loads in full, a bad or old file shows NOT A PUMPLEX BACKUP and nothing changes. The save keeps its separate keys; all old-save code goes (legacy sessions and XP events, oldSetXp, old and *_v0_backup keys, recapSeen, the original-app import). A saved workout keeps only id, day, times, source and its sets (plus the open-workout fields of ticket 03). The dead i18n keys and the 19 dead joke keys go.

**Blocked by:** 05

**Status:** ready-for-agent

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D412 (dead keys), D416–D419, D421, D424.

- [ ] Save, load and compare: every player-made item comes back, the chosen variants too.
- [ ] A broken file and a version-8 file change nothing.
- [ ] No code reads an old key; `tools/import_original.mjs` is not touched (owner decides).
- [ ] Test fixtures still seed the same key names.
- [ ] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [ ] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [ ] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [ ] `flutter analyze lib test` is clean.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [ ] Emulator check (see README): debug build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).
