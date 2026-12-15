# 04: Menu sheet: backup and delete rows

**What to build:** the Menu gets group 3 (SAVE BACKUP, LOAD BACKUP) and group 5 (DELETE CHARACTER alone, danger look). They call the handlers from ticket 01, with the same file picker and confirms. Result lines show under the row in the Menu (D591). After a done LOAD BACKUP the Menu closes and Home shows the data; after a done DELETE CHARACTER the Menu closes and setup opens. The Menu closes itself with its own context before the app moves (D592).

**Blocked by:** 01 (Handlers report done or cancelled), 03 (Menu sheet: settings and links).

**Status:** ready-for-agent

- [ ] Rows reuse `backup.save`, `backup.load`, `profile.deleteCharacter` and the Menu row widget of ticket 03. DELETE CHARACTER keeps its danger colour.
- [ ] SAVE BACKUP keeps the Menu open and shows its result line under the row.
- [ ] A cancelled picker or confirm keeps the Menu open (D584).
- [ ] A failed LOAD BACKUP (no file, not a backup) shows its line under the row; the Menu stays open.
- [ ] A done LOAD BACKUP closes the Menu, then Home shows the loaded data. A done DELETE CHARACTER closes the Menu, then setup opens. No sheet stays over setup.
- [ ] Both work during an open workout with the same confirms; the workout is lost with the rest (D543).
- [ ] Flow tests for each case above.
- [ ] Only the touched test files and `flutter analyze lib test` pass.
- [ ] No phone check: no entry point yet. Ticket 05 checks these rows on the phone (option A).

Brief notes: reuse the current confirms; do not change the backup file or the wipe rule. No new text keys. No joke, tagline or flavour lines.
