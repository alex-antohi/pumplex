---
name: cross-map-order
description: "Build order across pumplex efforts (day-rail, swipe-log, burger, progression, tutorial) so UI never goes stale; set 15 Dec 2026"
metadata:
  node_type: memory
  type: project
  originSessionId: 2b5956de-8eb1-408c-b089-64406e7df5e7
  modified: 2026-12-15T19:06:58.200Z
---

Owner rule (15 Dec 2026): start work whenever possible, but no UI may go out of date (example: tutorial built on the old LOG SET bar).

Code lane (one writer at a time on workout.dart, exercise_card.dart, set_rows.dart, lift.dart):
1. day-rail 01–04 and 05–06 on lift-feel (07 = OPPO check).
2. swipe-log 01–07 starts after day-rail 04 is in lift-feel, branched from lift-feel (day-strip session pings Log redone session).
3. burger build 03–04 after swipe-log (01–02 merged into main 93cc39b9, 15 Dec). Progression build 01–07 (tickets a824be88, docs/tickets/progression-build/, integration branch `progression`) only after day-rail, swipe-log, tutorial map and burger map are in main (D573); 07 also needs the tutorial map.
4. tutorial build last: it teaches the real swipes, rail, burger and level button.

Owner (15 Dec 2026): the orchestrator STARTS progression build 01–07 itself as soon as D573 is met (day-rail, swipe-log, tutorial map, burger map in main). Burger and progression map sessions were archived (owner OK, 15 Dec): the orchestrator starts their builds from the files. Burger: wayfinder/burger-menu docs/tickets/burger-menu/SPEC.md + build/01–04 (03 started 15 Dec, 04 after 03 in main). Progression: wayfinder/progression docs/tickets/progression/SPEC.md + docs/tickets/progression-build/01–07. Tutorial map done (D618 look = spotlight B). Spec + D640–D649 + build tickets 01–09 in docs/tickets/tutorial-build/ on wayfinder/tutorial 53b23a47 (15 Dec). D641 changes progression D573: tell the progression build sessions the new-area line ships plain (tutorial decides when it shows). Tutorial build 01 and 08 have no blockers inside the map, but the whole build waits for day-rail, swipe-log, burger, progression in main.
MAIN 68b3f029 (15 Dec, owner OK): day rail (lift-feel 7678659b incl. D622–D624, D650 smooth edge scroll) + burger 01–03 + burger docs. OPPO build 4020 = main. MAIN c51a704a = + burger 04: burger build DONE. Swipe-log 02 on swipe-log 16c43498 (03 and 04 can start from it; phone checks owed: edge/back gesture, bottom gesture, flick, TalkBack). Progression build now waits only for swipe-log in main. 7-day backup test deleted (owner, main d1e9e7e2). phone_r3_test fixed (stale vs D500, main 6c9ca57b).

Status 15 Dec: swipe-log 01 on `swipe-log` 2e6b60f2 (no D used; D625–D639 free). Ticket 02 starts after day-rail-fix merges into lift-feel: merge lift-feel into swipe-log first; 02 gives rail/held copies `nudge: false`; edge-gesture phone spike before 02 merges; screen-reader actions (D516) have no ticket yet.

Decision lane (no code, can run now): burger 04→05, progression 04→05→06, tutorial 03–05.
- burger 05 (burger place) closes before progression 05 (level button): both use the Home header.
- tutorial 06 (spec) waits for burger 05 and progression 05+06.
- tutorial 03 mockup draws the after-swipe-log row (no LOG SET bar, D506–D508), the day rail, and the burger on Home (D539).

Device tests (owner, 15 Dec 2026): every code ticket is tested on a phone or the emulator. The session that merges runs `tools/phone/check.ps1` after each merge, one device user at a time. Parallel ticket sessions never use the device. The Samsung RZCW713YH4L has the Play install of com.alex.pumplex (15 Dec): debug and sideload APKs fail with a signature error, and uninstall is forbidden, so device checks go to the OPPO, one session at a time.

**Why:** lift-feel already edits the swipe-log files; tutorial points at controls other maps still move.
**How to apply:** check this order before starting any ticket; see [[d-number-blocks]].
