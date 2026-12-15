# 06: The day squares window

**What to build:** With more than 7 squares, the day title row shows 7 at a time and keeps the open day's square in view; the day name is never crushed (D532, D537).

**Blocked by:** 05

**Status:** done

**Spec:** [SPEC.md](SPEC.md). Mockup: `docs/moodboard/day-strip/index.html`, demo A.

- [x] At most 7 squares show at a time; the + square counts as one.
- [x] The window start is kept as state and set on each page position change by the formula from 01; the window moves only when the open square would leave it, and just enough. It slides with the page, so the fill (D502) and the window move together.
- [x] A half square shows at each cut edge when not all squares fit (D537).
- [x] Today's lime outline, the tap on a square (opens that page), the screen-reader labels and the workout rule (a tap does nothing) stay.
- [x] Flow tests with 12 days: 7 squares; the open square in view for the first, a middle and the last day; the name keeps its width; the half squares.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [ ] The card drag does not change (D518, D519, D522): its tests pass unchanged. Old day tests move to the new behaviour, never weakened.
- [ ] Run only the touched test files (repo CLAUDE.md); `flutter analyze lib test` is clean; `graphify.exe update .` after code changes.
- [ ] New texts in en and ro. No joke, tagline or flavour lines, and no hint text in the rail.
- [ ] Reuse the app's parts: the lift engine (`LiftList`), the trash target and its REMOVE THIS DAY? question, the store's move-day and remove-day changes, `PxIcon`. No look-alikes, no new package (D26).
- [ ] `docs/product-rules.md` stays true; a new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number; this work owns D620–D639).
- [ ] Work on branch `lift-feel` (or a branch from it); commit and push it. Never `main`, never the main checkout's branch `mockup/set-logging`. Tick the boxes and write a short "Built" section.

## Built

- `lib/views/day_title.dart`: the squares moved into `_SquareStrip` (stateful). Up to 7 squares: as before. More: a window of 7 whole squares with half a square at each cut edge (224 dp, key `square-window`; a blank half at the first and last place). The start is kept as state and set by `railWindow` from the page position on every change; it is clamped to the last whole window. The fill sits in the same sliding row (`square-row`), so both move together. Only squares in or next to the window are built.
- Tests: `test/flows/title_row_test.dart` (12 days: 7 whole, open square in view for first, middle and last day, name width, half squares, window moves only when needed, swipe, today outline and workout rule; EN 1.0 and RO 1.6 at 780 and 791).
- No new decision. The window is 7 whole squares plus the two halves (8 slots, the width 8 squares had before).
- The card drag and `lift.dart` were not touched.

### Fix after review

- The name is never crushed (D532): with more than 7 squares and the TODAY button showing, the window has 5 whole squares (168 dp, narrower than 7 squares); without the button it has 7. With 7 squares or fewer nothing changes. `railWindow(start, fill, {whole})` takes the window size (default 7); this is the one change in `lift.dart`.
- Tests: 12 days at 360 x 780 and 791, EN and RO 1.6, on pages that are not today's (first, middle, last, NEW WORKOUT): nothing overflows, and the name room is never under what 7 squares and TODAY leave. `day_pages_test` "8 plan days" moved to the new behaviour.
