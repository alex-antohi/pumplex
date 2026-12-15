# 02: Tutorial step 1, the first set, with the spotlight

**What to build:** a new player sees step 1 after the LET'S GO burst: a dim layer (about 70%) with two lit holes, the open row and the Coach bubble, a 0.2 s fade, taps go through (D618); a new shared lime ring on the open row (D619); the D512 nudge inside it; the line "Swipe the set right to log it." in `CoachBubble`; SKIP as a sibling button on the bubble's edge, 48 dp, its own screen-reader label (D640). The step ends when the set logs. It follows the open row to another day page; on a greyed day with no open row it says "Tap a set to open it."; two short swipes give "Swipe further, past the middle."; a tap on the open row outside its buttons and numbers gives "Swipe, don't tap." (D545). The step hides under CHALK, the profile, the Menu, the Level menu or the DAY sheet and shows again on Home (D547).

Home draws its teach layer in the app shell, over the lifter and under the bursts; rings and holes are clipped to the list and show only at rest (D644). The swipe row gets two callbacks: a short release (not a D514 resist) and a tap on the row body. Targets get keys. An old player gets step 1 on the next open row with the ring and the line, no spotlight, SKIP shown. Reduced motion: dim at once, static ring, no nudge. Screen reader: no spotlight, the line names the action Log set (D550).

**Blocked by:** 01 (The Teacher and its saved state).

**Status:** ready-for-agent

- [ ] A flow test makes a new character, sees the dim, the ring, the line and SKIP after LET'S GO, logs the first set by the swipe helper, and the dim goes before FIRST SET!.
- [ ] Taps through the dim reach + / −, the keypad, the day swipe and CHALK.
- [ ] SKIP ends the whole Tutorial; a restart shows no step. A restart in mid step shows the same step.
- [ ] Short swipes, a row-body tap and a greyed day give their lines.
- [ ] An old character gets the ring and the line with no dim.
- [ ] Reduced motion and screen reader checks (semantics on, `disableAnimations`).
- [ ] `tutorial.logSet`, `tutorial.swipeFurther`, `tutorial.swipeNotTap`, `tutorial.openSet`, `tutorial.skip` and the screen-reader line in en and ro (ro uses serie / seria, D616).
- [ ] **Device check** (phone or emulator) with `tools/phone/check.ps1` plus adb taps. Read the screenshots: the bubble, SKIP and the ring are inside the screen, nothing is clipped or overlaps. EN and RO. Both flows: a new character (setup to Home) and an existing character. Only `com.alex.pumplex`. Only one session uses a device at a time: the session that merges this ticket runs the check.

Brief notes: spec `docs/tickets/tutorial/SPEC.md`. Reuse `CoachBubble`, the swipe row of swipe-log, `showBrutalSheet` and the Menu row widget; no look-alikes. No joke, tagline or flavour lines in any new text; en and ro; the owner reviews the drafts (D283). Run only the touched test files and `flutter analyze lib test`.
