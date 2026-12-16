# Report: day-reorder-02 (drag a day in the ORDER list)

- **Branch:** `claude/day-reorder-02` (pushed, cut from `day-reorder` 4fe002df)
- **Checks:** `test/day_sheet_test.dart` 26 pass (8 new, 3 moved). One at a time, all pass: `a11y_text_test`, `semantics_labels_test`, `lift_test`, `quest_cards_test`, `flows/home_test`, `flows/lift_day_test`, `flows/plan_test`, `flows/title_row_test`. `flutter analyze lib test` clean. Whole suite not run. No adb.

## Built

- The DAY sheet is now one `CustomScrollView` (key `day-sheet`, shrink-wrapped): the name part, ORDER, then DONE. A held row at the sheet's top or bottom edge scrolls it (the list's own auto-scroll).
- ORDER is a `SliverCrossAxisGroup`: a fixed place column (`order-place-<n>`, number `order-number-<n>`, the TODAY `Tag`) and a `SliverReorderableList` of the rows. The numbers and TODAY do not move while a row is held (D662).
- A long press (500 ms, `ReorderableDelayedDragStartListener`) on a row's name lifts it; the trash takes only taps. With 1 day no lift. Drop: `LogStore.moveDayTo`; the open day stays open.
- Held look via `proxyDecorator` (`order-held`): pink 3 dp border, 1.03 size, the hard shadow `0xAA000000` at (10, 14), no tilt (same values as the held card in `lift.dart`).
- Rows have a fixed 52 dp pitch; a long name shrinks to fit (`FittedBox`), never cut.
- Tests: drag down and up, numbers and TODAY still while held, the open day kept, no lift from the trash, no lift with 1 day, 360 x 780 and 360 x 791 with real insets (36 dp top, 24 dp bottom): 3 days fit and a drag moves a day; 15 days, a row held at the bottom edge scrolls the list and lands at place 10 or later. Three 15-day tests now scroll with `scrollUntilVisible` (rows are built lazily).

## Gaps

- Reduced motion: the rows still slide. `SliverReorderableList` has fixed 250 ms animations with no switch. Fixing it needs an own drag list; I left it. Your call.
- The held row follows the finger. Near the bottom it can lie over the bottom inset (up to about 20 dp), but it is never cut by the screen edge.

## Decision row

| D | Decision | Date | Source |
|---|---|---|---|
| D661 | **Drag in the ORDER list.** A long press on a row's name lifts it with the held-card look (pink 3 dp border, 1.03 size, the hard shadow, no tilt). The other rows slide; the place numbers and TODAY stay. While a row is held, the sheet scrolls at its top and bottom edges. A drop sets the order; the open day stays open. The trash takes only taps. With 1 plan day there is no lift. | 16 Dec 2026 | Owner (mockup day-reorder, option B) |

product-rules.md (add to the ORDER line): "A long press on a row's name lifts it with the held-card look; the other rows slide, the place numbers and TODAY stay, the sheet scrolls at its edges while a row is held, and the drop sets the order; the open day stays open (D661)."

## Phone steps (both phones, `com.alex.pumplex`; new character and existing character -> BODY)

1. Tap the day name, hold a day's name in ORDER: it lifts with the pink border; move it down two rows and let go. The order and the day squares change; the open day stays open.
2. While a row is held, the numbers 1, 2, 3 and TODAY do not move.
3. With 15 days: hold the first row and move to the bottom of the screen: the sheet scrolls; drop at place 12.
4. Hold the trash: nothing lifts; a tap still asks REMOVE THIS DAY?.
5. Check the feel: the 500 ms hold, and the held row near the gesture bar.
