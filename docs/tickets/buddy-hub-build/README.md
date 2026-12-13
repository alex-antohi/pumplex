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

## Owner answers (13 Dec 2026)

1. After 09, one integration session makes branch `buddy-hub` that merges all 9 ticket branches, fixes the conflicts (merge notes in the shared notes folder), runs the touched tests and does a phone check. The owner merges only `buddy-hub`.
2. Ticket 03's bodyweight rule is D373.
3. HOME day rows are 44 dp high, not 36 dp (D100 wins over the mockup). The integration session fixes ticket 07's rows.
4. The close target on an open done row is 44 dp wide, not 22 dp. The integration session fixes ticket 03's target.
5. After CANCEL, HOME opens on today (ticket 07): OK.
6. Ticket 04: hold also removes done cardio rows; a ghost tap closes an open done row first; after a remove the Buddy says "Set n taken back.": OK.
7. Ticket 04's Romanian texts "SCOȚI SERIA {n}?" and "PLEACĂ ȘI XP-UL EI." are OK (owner may change them in the text review).
8. The OPPO phone rule is committed in `CLAUDE.md` on this branch.
9. The integration session checks whether the full `shots_test` (stops in setup, `NEXT: CLASS` not found) already fails on `lifting-buddy`, and fixes it only if these tickets caused it.

Phone: both phones are allowed (CLAUDE.md). On the OPPO use the signed release: copy `android/key.properties` from the main checkout (gitignored; never commit or print it).

