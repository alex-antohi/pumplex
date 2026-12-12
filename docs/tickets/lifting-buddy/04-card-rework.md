# 04 Card rework

Status: done (12 Dec 2026, branch claude/sweet-gates-c8316a). Needs owner: no. Spec rules 4, 8. D235.

## What

- The card: move name; a dark LAST TIME / ALL-TIME BEST box (today's data from D111); set rows: set #, kg, ×, reps.
- Done rows are filled. Planned rows (up to the target) are ghost rows with grey planned values. No ticks.
- ONE MORE SET adds one planned row past the target (state per card for this session; not saved as a set, no XP).
- Style: today's palette and fonts, hard shadow, chunky border, as in the mockup.
- Keep the sideways swipe, dots and x / y counter.

## Done when

- Widget tests: 2 DONE → 2 filled rows and the rest ghost; ONE MORE SET → one extra ghost row; UNDO → the row is ghost again.
- Phone check: the card fits on 360 × 780 dp with the dialogue bar.

## Notes (done)

- `lib/views/set_rows.dart`: `setRowsOf`, `SetRowsBox` (keys `set-rows`, `set-row-$i`, `set-row-kg-$i`, `set-row-reps-$i`), `LastBestBox` (`last-best`, `last-time-label`, `last-time-sets`, `all-time-best`).
- `lib/store.dart`: `targetSets`, `plannedSets`, `addPlannedSet` (ONE MORE SET, in memory, per open session), `plannedSetLog` (ghost values), `bestSet`.
- `lib/views/workout.dart`: `_ExerciseText` is now title + x / y counter + EDIT pencil, the LAST/BEST box, then the rows. The history lines (D116, up to 5 past days) are gone: LAST TIME shows the newest day only.
- Tests: `test/card_rows_test.dart` (11). Updated: today_card, workout_layout, set_log, card_gestures, a11y_text, app (x / y counter).
- Test render (360 x 790 dp, fake data): `docs/moodboard/lifting-buddy/app_t04_card_test-render.png`.
- Phone check (OPPO LRV4L7TSW8T4BECU, 360 x 791 dp, release build with the upload key, `adb install -r`, data kept): DONE x2 filled rows 2 and 3, ONE MORE SET scrolled to a new ghost row 4, UNDO made row 3 a ghost again. Nothing clipped. Shots in `build/phone/t04_*.png` of the worktree (not in git). The LAST TIME fade (last change) was checked in tests only, not on the phone.

## Choices (owner asleep; change any of them)

- Room: the card has 75 dp (360 x 780) to 85 dp (360 x 791) over the weight strip. To fit, the strip's SET n label and pip trail are gone: the rows show the sets, and a tap on a done row picks the set the strip edits (a pink frame marks it). This gives the card about 96–106 dp.
- The rows are in 3 columns (sets 1–3 on one line), not one row per line: one line fits the least room, and 3 is the usual target. The box shows whole lines only and scrolls; it keeps the edited row in view, and shows a row ONE MORE SET adds.
- Target = the set count of the last day (D111), else 3 (the mockup's three rows). Planned rows = max(target, sets done); ONE MORE SET makes it max(planned, done) + 1. It is in memory per open session: not saved, no set, no XP.
- Ghost values: the coming set's values (the strip's), then set k of the last day, else the coming set's again. Weight "—" for no weight or 0 kg.
- The LAST TIME / ALL-TIME BEST box is one line (the mockup has two): label, date, sets (scroll, a fade when cut), then BEST. BEST is the best set of this variation in finished sessions (heaviest, then most reps); with none, the best of the variation LAST TIME shows, so the two match.
- The x / y counter (the ticket and the mockup) is back in the title row. This changes D79's "no total" for the card; the dots stay.
- The EDIT pencil keeps a 44 x 44 dp tap box (D191). The title row is 30 dp, so the box reaches down over the right end of the LAST/BEST box (no taps there).
- Large fonts: the card's numbers clamp at 1.3x; the title row shrinks to 20 dp so the box and one line of rows always show.
- The Romanian labels: DATA TRECUTĂ, RECORD. The owner may change them.
- For tickets 05/06: the mockup's slider and dials need 142 dp; the steppers now take 94 dp. With the world as it is, the card would lose about 48 dp more. One option is the D163 fallback (signs over the scene) or a cut top of the scene; that is an owner choice.
- Review (medium): fixed the rows box scroll (a scroll by hand now stays until the rows change) and the muted look of carried values (D84) in done rows. Left open: the card scans the past sessions a few times per build (fine now, cache it if it gets slow); BEST counts legacy (old-app) days, LAST TIME does not; the D79/D116 changes are notes on D235, not a new D number (the next free numbers may be in use by the other tickets).
