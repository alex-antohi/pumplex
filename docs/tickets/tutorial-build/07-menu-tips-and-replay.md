# 07: TIPS ON / OFF and REPLAY TUTORIAL in the Menu

**What to build:** the burger Menu gets group 2 (D590): TIPS ON / TIPS OFF, a switch in place like SOUND that keeps the Menu open, and REPLAY TUTORIAL, which closes the Menu (D611, D612). The Menu widget takes its groups as a list; add one group with the Menu row widget, change no other row. TIPS OFF stops Tips and Reminders, marks nothing seen, and does not stop the Tutorial or the D512 nudge; TIPS ON brings back the unseen ones (D615). The setting is a phone key, not in the backup (D647). REPLAY runs all 3 steps with the spotlight on the next open row; in a workout with sets logged, step 1 starts on the current open row; Tips are not reset.

**Blocked by:** 04 (The Tips on Home), 06 (Reminders).

**Status:** ready-for-agent

- [ ] A flow test opens the burger, sees TIPS ON and REPLAY TUTORIAL as group 2 between SOUND and SAVE BACKUP.
- [ ] TIPS OFF: the Menu stays open, the row reads TIPS OFF, the next Tip trigger shows nothing; TIPS ON: it shows at its next trigger.
- [ ] TIPS OFF survives LOAD BACKUP and DELETE CHARACTER.
- [ ] REPLAY closes the Menu; step 1 with the spotlight shows on the open row; seen Tips stay seen.
- [ ] The open Menu follows the language (D593) for the new rows.
- [ ] `menu.tipsOn` (TIPS ON / SFATURI PORNITE), `menu.tipsOff` (TIPS OFF / SFATURI OPRITE), `menu.replay` (REPLAY TUTORIAL / REIA TUTORIALUL); screen-reader labels with the state.
- [ ] **Device check** (phone or emulator) with `tools/phone/check.ps1` plus adb taps. Read the screenshots: the bubble, SKIP and the ring are inside the screen, nothing is clipped or overlaps. EN and RO. Both flows: a new character (setup to Home) and an existing character. Only `com.alex.pumplex`. Only one session uses a device at a time: the session that merges this ticket runs the check.

Brief notes: spec `docs/tickets/tutorial/SPEC.md`. Reuse `CoachBubble`, the swipe row of swipe-log, `showBrutalSheet` and the Menu row widget; no look-alikes. No joke, tagline or flavour lines in any new text; en and ro; the owner reviews the drafts (D283). Run only the touched test files and `flutter analyze lib test`.
