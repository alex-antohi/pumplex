# Lifting buddy tickets

Spec: `SPEC.md`. Decisions D228–D237. Mockup: `docs/moodboard/lifting-buddy/index.html`.

| # | Ticket | Needs owner | Depends on | Status |
|---|---|---|---|---|
| 01 | Dialogue bar; DONE logs, world tap off | no | – | done |
| 02 | Coach bubble and lines (en, ro) | no | 01 | done |
| 03 | Buddy turn: generic lift, then idle | answered: reuse squat frames | 01 | open |
| 04 | Card rework: LAST/BEST box, rows, ghost rows, ONE MORE SET | no | 01 | open |
| 05 | Vertical reps slider | no | 04 | open |
| 06 | Two weight dials | answered: keypad stays | 04 | open |
| 07 | TIP cues per pattern | answered: draft and build, owner reviews after | 02 | | done |

Order (overnight, one after the other, each branch cut from the previous one): 01, 04, 02, 03, 05, 06, 07. They all touch `workout.dart`, so they do not run in parallel.
