# 07: Profile

**What to build:** Only the level bar opens the profile. It opens full height with BACK at the top; the small workout tile and the shrink go. One tab row, BODY | CLASS | AREA | WORKOUTS, is the only way to switch (no flick); it opens on BODY. WORKOUTS shows PAST WORKOUTS (a row opens one workout, read only) and, under the list, SAVE BACKUP, LOAD BACKUP and DELETE CHARACTER. BACK and the phone back do the same: head editor to BODY, one workout to the list, any tab to the home. WEIGHT, EN / RO and SOUND sit on BODY.

**Blocked by:** 03

**Status:** ready-for-agent

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D394–D399, D401 (BODY controls), D414 (WORKOUTS).

- [ ] The workout tile (`mini`) is gone from the home and the profile.
- [ ] The LAST SESSION and LIFTER tiles are gone.
- [ ] Empty list shows only NOTHING HERE YET.
- [ ] Both data confirms stay.
- [ ] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [ ] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [ ] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [ ] `flutter analyze lib test` is clean.
- [ ] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [ ] Emulator check (see README): debug build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).
