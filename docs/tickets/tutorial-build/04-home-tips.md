# 04: The Tips on Home

**What to build:** the six Home Tips, each once, one at a time, at most 2 per app open (a cold start or a return on a new day, D649), each after the Tutorial or SKIP, the bursts and the Buddy's lift (D601), each "each time X while unseen" (D645):
- Lifted card: CHALK closes after an add; ring on the new card's title; "Hold an exercise name to move it or drop it on the trash."
- Plan days: Home opens with 2+ plan days, after the first workout, before the first set; the day page nudges left once (paint only), ring on the day name; "Swipe for your other days. Hold a day name to move the day." (the hold opens the day rail).
- Buddy: the first set of the 2nd workout; ring on the Buddy.
- CRITICAL: after the CRITICAL! burst; no ring.
- Level: after the LEVEL burst; ring on the level button (D617).
- Backup: after the 3rd SAVE; ring on the burger.

Progression's new-area line goes first: Home passes "line pending" as a fact and a Tip at the same time waits (D641). Old players get only the lifted-card, plan-days and backup Tips (and DONE, ticket 03) (D604, D646).

**Blocked by:** 03 (Steps 2 and 3).

**Status:** ready-for-agent

- [ ] A flow test meets each Tip at its trigger, and not again after a restart.
- [ ] Three triggers in one app open show only 2 Tips; the third shows at its next trigger in a later app open.
- [ ] A Tip never shows during a Tutorial step, a burst, the lift or the new-area line.
- [ ] A Tip ends at the action it teaches, or the next log or tap.
- [ ] An old character gets only the lifted-card, plan-days and backup Tips.
- [ ] `tip.liftCard`, `tip.planDays`, `tip.buddy`, `tip.critical`, `tip.level`, `tip.backup` in en and ro.
- [ ] **Device check** (phone or emulator) with `tools/phone/check.ps1` plus adb taps. Read the screenshots: the bubble, SKIP and the ring are inside the screen, nothing is clipped or overlaps. EN and RO. Both flows: a new character (setup to Home) and an existing character. Only `com.alex.pumplex`. Only one session uses a device at a time: the session that merges this ticket runs the check.

Brief notes: spec `docs/tickets/tutorial/SPEC.md`. Reuse `CoachBubble`, the swipe row of swipe-log, `showBrutalSheet` and the Menu row widget; no look-alikes. No joke, tagline or flavour lines in any new text; en and ro; the owner reviews the drafts (D283). Run only the touched test files and `flutter analyze lib test`.
