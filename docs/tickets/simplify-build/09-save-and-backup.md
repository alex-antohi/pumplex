# 09: Save and backup

**What to build:** The backup holds everything the player made, now also the chosen variants, and LOAD BACKUP checks the whole file before it writes anything: a good file loads in full, a bad or old file shows NOT A PUMPLEX BACKUP and nothing changes. The save keeps its separate keys; all old-save code goes (legacy sessions and XP events, oldSetXp, old and *_v0_backup keys, recapSeen, the original-app import). A saved workout keeps only id, day, times, source and its sets (plus the open-workout fields of ticket 03). The dead i18n keys and the 19 dead joke keys go.

**Blocked by:** 05

**Status:** ready-for-agent

Spec: `../simplify/SPEC.md` (build order table, D435). Prototype: `docs/moodboard/simplify/new-screen-map.html`.

Decisions: D412 (dead keys), D416–D419, D421, D424.

- [x] Save, load and compare: every player-made item comes back, the chosen variants too.
- [x] A broken file and a version-8 file change nothing.
- [x] No code reads an old key; `tools/import_original.mjs` is not touched (owner decides).
- [x] Test fixtures still seed the same key names.
- [x] New or changed texts in en and ro; facts only, no joke, tagline or flavour lines (owner, 29 Nov 2026). Final words of D413–D415 for the screens this ticket touches.
- [x] Reuse the existing controls (`showChalkSheet`, `showExerciseEdit`, `PxIcon('trash')`, `PxIcon('edit')`, `GearRack`); no look-alikes (`CLAUDE.md`).
- [x] Tests through the widgets by key, with the store in memory. Old tests that assert replaced behaviour are updated, not deleted. Only touched test files run while working.
- [x] `flutter analyze lib test` is clean.
- [x] Fits 360 x 780 dp at text scale 1.6 in Romanian where layout changes (`workout_layout_test`).
- [ ] Emulator check (see README): debug build on `emulator-5554` at 360 x 780 dp; screenshots read (nothing clipped or overlapping).

## Built (13 Dec 2026)

- `lib/backup.dart` (new): `readBackup` checks a whole version-9 file and writes every value again from the parsed
  models. A wrong part gives nothing: NOT A PUMPLEX BACKUP, with no question and no change.
- LOAD BACKUP replaces all the data. A part that the file does not have goes from the phone too. The checked file
  is first saved in `restore_pending_v1`; a load that stops half way is finished at the next start.
- The backup holds profile, body, workouts (open one too), plan, forged, made variants, GEAR, favorites and the
  chosen variants. No XP, no picked moves, no `plan_asked_v1`.
- A workout holds id, day, start, end, source and sets (the open one: last set time, cards, set order). Its time
  on PAST WORKOUTS is now from the first set to FINISH. That page no longer names a class and an area.
- All old-save code is gone (`lib/store.dart` is about 900 lines smaller). Old keys stay on the phone, unread.
- Dead text keys are gone (92 in en and ro), with the 19 joke keys and their getters.
- Tests: `test/backup_safety_test.dart`, the 4 ticket 09 flow tests (on), and old tests updated. Fixtures now seed
  `sessions_v4` (`test/fixtures/v4.dart`). No emulator or phone: the OPPO tester checks after the merge.

### Fable advisor, main points

1. A load that stops half way leaves a mixed save. Fixed with the pending key; no wait between the writes.
2. The models accept wrong values. `readBackup` has its own checks and catches errors too.
3. Refuse double or empty workout ids and bad times. Done. An end before its start is allowed (the phone's clock
   can go back); the shown time is then 0.
4. The workout id seeds CRITICAL!, so it is kept as it is. Done.
5. Do not use the exercise list while checking (it holds the phone's forged exercises). Done.
6. `tools/import_original.mjs` files (version 7) no longer load. For the owner.
7. `plan_asked_v1`: out of the backup. The store still writes it (not removed here).

### Left

- `test/body_slider_steps_test.dart` has 3 failures: it looks for WEIGHT in first setup, which ticket 06 moved.
- `ChalkPick` in `chalk.dart` still has no caller (CHALK was being fixed in parallel).
- Field defaults for old values stay: head looks (`Character.fromJson`) and a forged `name` (`ForgedMove.fromJson`).

