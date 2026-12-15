# 04: Menu backup and delete rows; DataButtons goes

**What to build:** the Menu gets the backup group (SAVE BACKUP, LOAD BACKUP) and DELETE CHARACTER alone in the last group, with its danger look. They call the handlers from ticket 01, with the same file picker and confirms. Result lines show under the row in the Menu (D591). After a done LOAD BACKUP the Menu closes and Home shows the data; after a done DELETE CHARACTER the Menu closes and setup opens. The Menu closes itself with its own context before the app moves (D592). The profile WORKOUTS tab loses `DataButtons`: it is deleted, not moved (D594), and WORKOUTS keeps only PAST WORKOUTS.

**Blocked by:** 01 (Handlers report done or cancelled), 03 (Burger on Home and the Menu settings and links).

**Status:** ready-for-agent

- [ ] Rows reuse `backup.save`, `backup.load`, `profile.deleteCharacter` and the Menu row widget of ticket 03. DELETE CHARACTER keeps its danger colour.
- [ ] SAVE BACKUP keeps the Menu open and shows its result line under the row.
- [ ] A cancelled picker or confirm keeps the Menu open (D584).
- [ ] A failed LOAD BACKUP (no file, not a backup) shows its line under the row; the Menu stays open.
- [ ] A done LOAD BACKUP closes the Menu, then Home shows the loaded data. A done DELETE CHARACTER closes the Menu, then setup opens. No sheet stays over setup.
- [ ] Both work during an open workout with the same confirms; the workout is lost with the rest (D543).
- [ ] `DataButtons` is deleted; WORKOUTS has only PAST WORKOUTS; the profile has no link to the Menu. Old tests that find the backup buttons in the profile move to the Menu flow.
- [ ] Flow tests for each case above.
- [ ] Only the touched test files and `flutter analyze lib test` pass.
- [ ] **Device check** (phone or emulator) with `tools/phone/check.ps1` plus adb taps on the real burger and the rows. Read the screenshots: the sheet and the confirms are inside the screen, nothing is clipped or overlaps, the result lines show under their rows. Check in EN and in RO. Both flows: a new character (setup, then LOAD BACKUP from the Menu, D540) and an existing character (SAVE BACKUP, LOAD BACKUP, DELETE CHARACTER, also in an open workout). Only `com.alex.pumplex`. Only one session uses a device at a time: the session that merges this ticket runs the check.

Brief notes: reuse the current confirms; do not change the backup file or the wipe rule. No new text keys. No joke, tagline or flavour lines.
