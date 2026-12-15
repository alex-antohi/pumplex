# 06: Reminders

**What to build:** after the Tutorial ends or SKIP, a line in the Coach bubble and a ring on the open row, with no spotlight and no SKIP (D613, D614): two short swipes in a row give "Swipe further, past the middle."; two taps on the open row outside its buttons and numbers give "Swipe the set right to log it."; the first open row after 4+ weeks with no workout gives "Swipe the set right to log it." once. No idle timer. At most 1 per app open; each trigger at most 3 times ever, and never after 20 sets logged after it showed. It waits for a step, a Tip or the new-area line. It ends at the swipe it teaches or the next tap. Reduced motion: a static ring.

**Blocked by:** 03 (Steps 2 and 3: the Tutorial end).

**Status:** ready-for-agent

- [ ] A flow test after SKIP makes two short swipes and sees the line and the ring; a full swipe ends it.
- [ ] The tap trigger and the 4-week trigger (a saved workout dated 29 days ago) show their line.
- [ ] A second trigger in the same app open shows nothing; the 4th time a trigger fires nothing shows; after 20 logged sets nothing shows.
- [ ] No Reminder during the Tutorial.
- [ ] **Device check** (phone or emulator) with `tools/phone/check.ps1` plus adb taps. Read the screenshots: the bubble, SKIP and the ring are inside the screen, nothing is clipped or overlaps. EN and RO. Both flows: a new character (setup to Home) and an existing character. Only `com.alex.pumplex`. Only one session uses a device at a time: the session that merges this ticket runs the check.

Brief notes: spec `docs/tickets/tutorial/SPEC.md`. Reuse `CoachBubble`, the swipe row of swipe-log, `showBrutalSheet` and the Menu row widget; no look-alikes. No joke, tagline or flavour lines in any new text; en and ro; the owner reviews the drafts (D283). Run only the touched test files and `flutter analyze lib test`.
