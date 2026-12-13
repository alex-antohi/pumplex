# Buddy hub build tickets

Spec: `../buddy-hub/SPEC.md` (D271–D283). Map: `../buddy-hub/MAP.md`. Mockup: `docs/moodboard/buddy-hub/index.html`. Base: branch `wayfinder/buddy-hub` (from `lifting-buddy`).

| # | Ticket | Blocked by | Status |
|---|---|---|---|
| 01 | Bar takes a button set per state (prefactor) | – | open |
| 02 | Buddy tap gives a TIP | – | open |
| 03 | Set ladder on the exercise card | – | open |
| 04 | Set row touches | 03 | open |
| 05 | HISTORY line and + ONE MORE SET row | 03 | open |
| 06 | One-row bar with LOG SET | 01, 02, 05 | open |
| 07 | HOME day ladder | 03 | open |
| 08 | Live hub bar and buddy facts | 01, 02, 07 | open |
| 09 | Results after FINISH | 08 | done |

Frontier now: 01, 02, 03. They all touch the workout screen: each gets its own branch, and an integration branch merges them (as with lifting-buddy). After 03: 04, 05 and 07 can run in parallel. Reuse the app's widgets (PLAN sheet, CHALK, EDIT sheet, `PxIcon('trash')`, `PxIcon('edit')`); no look-alikes. No joke lines in new text.
