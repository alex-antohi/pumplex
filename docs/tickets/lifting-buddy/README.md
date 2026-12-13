# Lifting buddy tickets

Spec: `SPEC.md`. Decisions D228–D237. Mockup: `docs/moodboard/lifting-buddy/index.html`.

| # | Ticket | Needs owner | Depends on | Status |
|---|---|---|---|---|
| 01 | Dialogue bar; DONE logs, world tap off | no | – | done |
| 02 | Coach bubble and lines (en, ro) | no | 01 | done |
| 03 | Buddy turn: generic lift, then idle | answered: reuse squat frames | 01 | done |
| 04 | Card rework: LAST/BEST box, rows, ghost rows, ONE MORE SET | no | 01 | done |
| 05 | Vertical reps slider | no | 04 | done |
| 06 | Two weight dials | answered: keypad stays | 04 | done |
| 07 | TIP cues per pattern | answered: draft and build, owner reviews after | 02 | done |
| 08 | New order (world, card, bar at bottom); HISTORY button; larger dials | answered (D238-D240) | integration of 01-07 | done |
| 09 | Weight dials done right (recognizer, live hand, haptics, bounds, 76 dp) | answered (D241) | 06 merged on lifting-buddy | done |

Order (overnight, one after the other, each branch cut from the previous one): 01, 04, 02, 03, 05, 06, 07. They all touch `workout.dart`, so they do not run in parallel.

Update 12 Dec 2026 evening: 02, 03 and 04 ran in parallel from 01; 05 and 06 run in parallel from 04; 07 from 02. Integration branch `lifting-buddy` merges them all, and ticket 08 is built on that branch.
