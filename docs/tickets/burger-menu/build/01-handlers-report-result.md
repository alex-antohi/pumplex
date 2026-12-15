# 01: Handlers report done or cancelled

**What to build:** a prefactor. The save, load and delete handlers in the app state (the ones `DataButtons` calls now) return done or cancelled (D592). Their result lines (saved, no file, not a backup) can go to a place the caller picks, not only the Home snack (D591). The profile buttons work as before. The player sees no change.

**Blocked by:** None (can start immediately). Cross-map order: start after day-rail and swipe-log merge into main.

**Status:** ready-for-agent

- [ ] Save, load and delete return done or cancelled. A cancelled confirm or a cancelled file picker returns cancelled.
- [ ] The result line of save and a failed load can be shown by the caller. The profile still shows it as the Home snack.
- [ ] No change to the confirms (load-backup question, DELETE EVERYTHING? KEEP / DELETE), the wipe rule or the backup file.
- [ ] Flow tests cover done and cancelled for each handler (prior art: the backup and delete-character tests).
- [ ] Only the touched test files and `flutter analyze lib test` pass.
- [ ] No phone check: nothing on screen changes (option A, owner 15 Dec 2026).

Brief notes: reuse the current handlers and confirms. No look-alikes. No new text.
