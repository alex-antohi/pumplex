# 01: ORDER list in the DAY sheet (tap only)

**What to build:** The DAY sheet shows ORDER under the day name: one row for each plan day with its place number, its name and a trash. TODAY stays on today's place. The trash removes a day with the REMOVE THIS DAY? question. Screen-reader actions move days. No drag yet; the day lift on Home still works, so nothing breaks.

**Blocked by:** None (can start immediately)

**Status:** not started

**Spec:** [SPEC.md](SPEC.md)

- [x] `DaySheet` (`lib/views/day_sheet.dart`, opened by `showDaySheet`) shows a label ORDER and one row per plan day, before the first set only. LAST TIME and + NEW WORKOUT are not rows. A one-off card's sheet (SAVE AS PLAN DAY) has no ORDER.
- [x] Each row: place number, day name (`dayPageName`, so DAY n follows the place), `PxIcon('trash')`. The open day's name is underlined.
- [x] A lime TODAY tag on today's place (`store.nextPlanDay`'s place). The numbers never move; after a move the day at that place is today (D620).
- [x] The trash calls the existing remove path (`_removeDay` in `lib/views/workout.dart`, the REMOVE THIS DAY? question, D480). Move or pass it so the sheet reuses it; no copy.
- [x] Screen reader: each row reads "place, TODAY (if so), name" and has Move up, Move down (labels `day.moveEarlier` / `day.moveLater` or new Move up / Move down) and Remove (`today.removeYes`). They call `LogStore.moveDayTo` and the remove path.
- [x] With 15 days the list scrolls with one finger inside the sheet.
- [x] Write D660, D662, D663 and D664 (text in the mockup page) into `docs/decisions.md` and `docs/product-rules.md` in the same commit. D664's "long press does the same as a tap" is built in ticket 03.

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests are moved to the new behaviour, never weakened. Run touched test files one at a time; `flutter analyze lib test` is clean.
- New texts (ORDER, TODAY) in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse `showBrutalSheet` / `DaySheet`, `PxIcon('trash')`, `LogStore.moveDayTo`, the existing remove question. No new package (D26). No look-alike controls.
- Tick the boxes and write a short "Built" section.
