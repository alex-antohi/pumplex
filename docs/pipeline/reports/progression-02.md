# Report: progression 02, Highest level in the store

- **Train:** progression
- **Branch and commit:** `claude/prog-02` at `809dda16` (pushed)
- **Checks:** pass: `test/highest_level_test.dart` (new, 19), `test/reward_ladder_test.dart`, `test/ink_test.dart`, `test/levels_recap_test.dart`, `test/flows/xp_test.dart`, `test/backup_safety_test.dart`, `test/flows/backup_test.dart`, `test/delete_character_test.dart`, `test/profile_test.dart`, `test/flows/profile_test.dart`, `test/setup_test.dart`, `test/app_test.dart` (one assert moved, see below). `flutter analyze lib test`: clean. Whole suite not run.

## What changed

- `lib/game/model.dart`: `Profile` gets `highestLevel` (int?) and `keptAreaId` (String?). Both kept by `copyWith`, written by `toJson` only when set, read by `fromJson`. A `highestLevel` that is not a whole number from 1 up is ignored; an unknown `keptAreaId` is ignored.
- `lib/game/reward_ladder.dart`: `areaOpenLevel(id)`.
- `lib/store.dart`: `levelNow`, `highestLevel` (max of saved and level now), `_syncHighest()`; `setProfile` keeps both fields (new character: 1); `setInk` opens by the Highest level; `_put` syncs when the set count changes; `_load` syncs at its end.
- `lib/main.dart`: the ink row, the before/after of a set and the burst lines use the Highest level and `rungsBetween`. LVL n and the XP bar are unchanged (level now). NEW TITLE shows only when the Highest passes a title rung.
- `test/app_test.dart` ("old saves are not read"): the old profile is no longer byte-identical after load, because it gets `highestLevel` (D558). The test now checks the old fields stay and `highestLevel` is 1. Every other assert in it is unchanged.

## Every changed load / save spot (for the stronger review)

1. `Profile.toJson` / `Profile.fromJson` (model.dart): two new keys.
2. `LogStore._load` end: `_syncHighest()` (runs on start, on LOAD BACKUP via `importBackup`, and on DELETE CHARACTER via `deleteEverything`; profile is null there, so no write).
3. `LogStore._syncHighest`: the only new write of `profile_v1`. It writes only when the field is missing or below the level now. Old character (no field): `highestLevel` = level now; `keptAreaId` = the area when the ladder level of the area is above that level (D572).
4. `LogStore.setProfile`: keeps `highestLevel` and `keptAreaId` of the saved profile (the editor draft has neither); new character writes 1.
5. `LogStore.setInk`: same write as before, now copies both fields through `copyWith`.
6. `LogStore._put`: calls `_syncHighest()` when the set count of the card changes (this covers addSet).
7. `backup.dart` is not changed: `_read` already round-trips the profile through `Profile.fromJson(..).toJson()`, so the field rides in the backup and a bad value is dropped (test: "a bad field is ignored and the file loads"). `_restoredKeys` and the version (9) are unchanged.
8. Not hooked on purpose: UNDO, REMOVE, DISCARD (`cancelWorkout`), MELT and `finishWorkout` do not lower the XP-based number and never write the field lower; the field only goes up.

## Decision rows (the orchestrator adds them)

None. D555, D556, D558, D571, D572, D574 cover it.

## Phone steps (the orchestrator runs them)

1. Install over an existing test character with sets (OPPO test data). Open the app: no burst, no change on screen.
2. Log sets until a title level or mark colour level: the LEVEL burst shows NEW TITLE or NEW MARK COLOUR as before.
3. Optional: remove sets so the level falls, pick a mark colour opened earlier: it still picks.

## Feel risks (what the owner should try)

- None (no new motion).

## Open questions

- A new paladin or other class still starts with its class home area (D400, e.g. Gainsgard) while the ladder says Riptide: setup writes `highestLevel` 1 and no kept area. The setup change to Riptide belongs to a later ticket; I did not touch setup.
- No widget flow test for the burst with Highest 13 and level 7 (it needs a level-8 climb in a widget test). The store test covers the number; `flows/xp_test.dart` covers the burst with Highest = level.
