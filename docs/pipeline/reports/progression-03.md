# Report: progression 03, Highest level in the backup

- **Train:** progression
- **Branch and commit:** `claude/prog-03` at `95a8927c` (pushed)
- **Checks:** `test/flows/backup_test.dart` (32), `test/highest_level_test.dart`, `test/backup_safety_test.dart` pass; `flutter analyze lib test`: clean

## What changed

- No app code. Ticket 02 already built the behaviour: the field rides in the profile, `backup.dart` round-trips the profile through `Profile.fromJson/toJson`, `importBackup` re-runs `_load` and `_syncHighest`, `deleteEverything` clears the profile. Version 9 and the save keys are unchanged.
- `test/flows/backup_test.dart`: 10 new flow tests (the backup flow, by the profile's own SAVE BACKUP / LOAD BACKUP buttons): the field rides in the file and LOAD shows no `level-burst`; field above the counted level wins; no field gives the counted level and the old phone's 40 is gone; six bad values (`'ten'`, 0, -2, 4.5, 99999999, null) load and count from the sets; an old file with an area above its level keeps it (`keptAreaId`); DELETE CHARACTER wipes the Highest level and the kept area.
- Ticket 03 status set to done.

## Decision rows (the orchestrator adds them)

None.

## Phone steps (the orchestrator runs them)

1. Profile menu: SAVE BACKUP, then LOAD BACKUP of the same file on the test app: no burst, level and title unchanged.

## Feel risks (what the owner should try)

- None.

## Open questions

- "The next character starts in Riptide Shore" after DELETE: the store is clean (Highest 1, no kept area), but the setup still picks the class home area until ticket 04 (the test checks the store, not the setup area).
