# 09: Full run on the device and release check

**What to build:** the whole build checked as a player meets it. A new character from setup to the first SAVE through the 3 steps, then Tips across a second workout; an old character (OPPO test data, release build) after the update: step 1, step 2, the lifted-card, plan-days, backup and DONE Tips; a Reminder after SKIP; TIPS OFF and REPLAY from the Menu; LOAD BACKUP of an old file with no teaching flags (old-player rule, D646). Screen reader (TalkBack) and reduced motion on one phone. Mark for the release: swipe-log and the tutorial go in the same Play release (D646).

**Blocked by:** 01–08.

**Status:** ready-for-agent

- [ ] The whole `flutter test` suite passes once (owner OK) and `flutter analyze lib test` is clean.
- [ ] Screens on both phones (360 × 780 and 360 × 791 dp), EN and RO, text scale 1.6: bubble, SKIP and rings inside the screen, nothing clipped.
- [ ] TalkBack reads the step lines with the action names and finds SKIP; reduced motion shows no movement.
- [ ] The owner reviews every new en and ro line.
- [ ] A note in `docs/tickets/tutorial-build/` lists anything to fix, as new tickets.
- [ ] **Device check** (phone or emulator) with `tools/phone/check.ps1` plus adb taps. Read the screenshots: the bubble, SKIP and the ring are inside the screen, nothing is clipped or overlaps. EN and RO. Both flows: a new character (setup to Home) and an existing character. Only `com.alex.pumplex`. Only one session uses a device at a time: the session that merges this ticket runs the check.

Brief notes: spec `docs/tickets/tutorial/SPEC.md`. Reuse `CoachBubble`, the swipe row of swipe-log, `showBrutalSheet` and the Menu row widget; no look-alikes. No joke, tagline or flavour lines in any new text; en and ro; the owner reviews the drafts (D283). Run only the touched test files and `flutter analyze lib test`.
