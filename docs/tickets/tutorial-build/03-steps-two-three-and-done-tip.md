# 03: Steps 2 and 3, the DONE Tip and the old-player step 2

**What to build:** after the FIRST SET! burst and the Buddy's lift, step 2: the logged row nudges left once (the swipe row's paint-only nudge with a side), a ring on it, the line "Tap a set to change it. Swipe it left to remove it." It ends at the next log, a tap on a logged row, a Buddy tap or SKIP; a tap on + / − or a number does not end it (D648). Step 3: when no unlogged set is left the list scrolls FINISH into view; or when the player scrolls FINISH into view (no auto-scroll then). A ring on FINISH and "Tap FINISH to save the workout." The Tutorial ends at SAVE, DISCARD or the 4-hour auto-save; KEEP GOING keeps step 3 (D545, D648). In steps 1 and 3 a Buddy tap does not change the line. A step line takes the place of `buddy.firstSet` and the fact lines in the first workout (D549).

The DONE Tip: the first time a logged set opens for edit, a ring on that row and "Swipe right when you are done." An old player gets step 2 after their first log (no spotlight, no step 3) and the DONE Tip (D646). The FIRST SET! burst reads PRIMA SERIE! in ro (D616).

**Blocked by:** 02 (Tutorial step 1).

**Status:** ready-for-agent

- [ ] A flow test runs a new character from LET'S GO through steps 1, 2 and 3 to SAVE; the Tutorial never comes back.
- [ ] Step 2 stays after a tap on +; it ends at a logged-row tap; a left swipe deletes as swipe-log says.
- [ ] Step 3 starts when FINISH is scrolled into view early, and when the last set logs; KEEP GOING keeps it; DISCARD ends the Tutorial.
- [ ] An old character gets step 1, then step 2, then no step 3; the DONE Tip shows at its first edit.
- [ ] REPLAY state from 01: in mid workout step 2 starts after that set's burst and the lift (tested at the Teacher level here; the Menu row is ticket 07).
- [ ] `tutorial.editRemove`, `tutorial.finish`, `tip.done` (and screen-reader lines naming Done and Delete set) in en and ro; `workout.firstSet` ro = PRIMA SERIE!.
- [ ] **Device check** (phone or emulator) with `tools/phone/check.ps1` plus adb taps. Read the screenshots: the bubble, SKIP and the ring are inside the screen, nothing is clipped or overlaps. EN and RO. Both flows: a new character (setup to Home) and an existing character. Only `com.alex.pumplex`. Only one session uses a device at a time: the session that merges this ticket runs the check.

Brief notes: spec `docs/tickets/tutorial/SPEC.md`. Reuse `CoachBubble`, the swipe row of swipe-log, `showBrutalSheet` and the Menu row widget; no look-alikes. No joke, tagline or flavour lines in any new text; en and ro; the owner reviews the drafts (D283). Run only the touched test files and `flutter analyze lib test`.
