# Fix report: data safety

Branch: `claude/fix-data-08ac85`. Date: 11 Dec 2026.

## The issue

LOAD BACKUP (`importBackup` in `lib/store.dart`) says "Parse everything
before touching current data". It checks the profile, sessions, open
session, XP events, body, my gear, made-up variants and plan. It did not
check the forged moves (`custom_exercises_v1`). It wrote them to the phone
as they were in the file.

A forged move with a wrong type (for example `"muscle": 5`, or `"words": "x"`)
passed the checks. The load then:

1. cleared the workout on the phone and wrote the file's keys (sessions,
   XP, body, favorites, my gear, the broken forged list);
2. called `_load()`, where `ForgedMove.fromJson` threw a `TypeError`.

Result: the phone's old data was already gone (its forged moves too), and
the in-memory state was half loaded. The broken value stayed in storage,
so `_load()` in the `LogStore` constructor threw again on every app start.
The app could not open until the user cleared its data.

## How I proved it

New test `test/backup_safety_test.dart`: forge a move, make a backup, put a
forged move with `"muscle": 5` in it, load it. The test expects the load to
fail, every stored key to stay the same, and a new `LogStore` to start.

Before the fix it failed: `custom_exercises_v1` held the broken move,
`custom_1` was gone, and new keys were written.

## The fix

In `importBackup`, before any write, parse each forged move the way
`_load` does (`j is Map && j['id'] is String`, then `ForgedMove.fromJson`).
A broken entry now throws before the phone changes. The LOAD BACKUP screen
(`lib/main.dart`) already catches any error and shows the "load failed"
message. 6 lines in `lib/store.dart`; no change to the file format.

## Test results

- `flutter test test/backup_safety_test.dart`: fails before, passes after.
- `flutter analyze`: No issues found.
- `flutter test` (all): 478 passed, 14 skipped, 0 failed.

## Other issues I saw but did not fix

- `_load()` itself has no guard for broken values in `profile_v1`,
  `body_history_v1`, `sessions_v4` and `xp_events_v1`. Any bad value there
  stops the app on start. The load step now checks them, so only a storage
  fault can cause this.
- `ForgedMove.fromJson` and other `fromJson` methods throw `TypeError`, not
  `FormatException`. The UI-list guards (`_uiList`, the open session, the
  picked moves) catch only `FormatException`, so a wrong type there is
  still a crash on start.
- `docs/data-schema.md` §4 and §5.5 are out of date: they still say the
  backup is version 7 with `sessions_v3`, and that forged moves are "not in
  the backup file yet". The code writes version 8 with `sessions_v4`.
- Times are saved as local time with no offset (`isoNow` in
  `lib/game/model.dart`). A workout over a DST change, or after a time zone
  change, can show a wrong duration. Small effect; I did not change it.
