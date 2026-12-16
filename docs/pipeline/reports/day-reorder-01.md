# Report: day-reorder-01 (ORDER list in the DAY sheet, tap only)

- **Branch:** `claude/day-reorder-01` (pushed, cut from `day-reorder` c1592b2d)
- **Checks:** `test/day_sheet_test.dart` 18 pass (8 new). One at a time, all pass: `a11y_text_test`, `semantics_labels_test`, `lift_test`, `quest_cards_test`, `flows/home_test`, `flows/lift_day_test`, `flows/plan_test`, `flows/title_row_test`. `flutter analyze lib test` clean. Whole suite not run. No adb.

## Built

- `DaySheet` (`lib/views/day_sheet.dart`): under the day name, before the first set, label ORDER (`day-order`) and one `_OrderRow` per plan day (`order-row-<id>`): place number, `dayPageName` (DAY n follows the place), `PxIcon('trash')` (`order-trash-<id>`). The open day's name is underlined. TODAY is the existing `Tag` (lime, flat) on today's place (`nextPlanDay`'s index).
- The trash reuses the day delete: `showDaySheet(..., onRemoveDay: _removeDay)` from `workout.dart` (REMOVE THIS DAY?, `day-remove-*` keys, D480). The sheet stays open and rebuilds.
- Screen reader: each row is one node "place, TODAY, name" with Move up / Move down (`today.moveUp`/`today.moveDown`, call `LogStore.moveDayTo`) and Remove (`today.removeYes`). None on the first/last row as fits.
- New text `day.order`: en ORDER, ro ORDINE. TODAY reuses `day.today` (AZI).
- The day lift on Home is unchanged (ticket 03 removes it). No drag in the list yet (ticket 02).
- Tests: ORDER rows and TODAY, DAY n names after a move, screen-reader moves with TODAY kept on its place (D620), trash KEEP/REMOVE, 1 day, no ORDER after the first set, 15 days scroll to the last row and DONE, RO 1.6 with 15 days and a long name. Not added: a 360 x 791 variant.

## Decision rows

| D | Decision | Date | Source |
|---|---|---|---|
| D660 | **Day order in the DAY sheet.** Under the day name, the DAY sheet shows ORDER: one row for each plan day (place number, name, trash). Only before the first set. LAST TIME and + NEW WORKOUT are not in it. The open day's name is underlined. Will replace the day lift of D480/D528 and the day grid of D655–D657 (ticket 03). | 16 Dec 2026 | Owner (mockup day-reorder, option B) |
| D662 | **TODAY in the ORDER list.** The place numbers do not move. A TODAY tag stays on today's place; the day that lands there is today (D620). | 16 Dec 2026 | Owner (option B) |
| D663 | **Remove from the ORDER list.** `PxIcon('trash')` on each row asks REMOVE THIS DAY? (D480). With 1 plan day there is no move, only the trash. | 16 Dec 2026 | Owner (option B) |
| D664 | **Screen readers in the ORDER list.** Each row reads its place, TODAY if it is today's place, and its name, with Move up, Move down and Remove. (The long press on the day name = a tap comes with ticket 03.) | 16 Dec 2026 | Owner (option B) |

D661 (the drag in the list) comes with ticket 02.

product-rules.md (add, next to the day-name rule): "A tap on the day name opens the DAY sheet. Before the first set it shows ORDER: one row for each plan day with its place number, name and trash; the place numbers stay and TODAY stays on today's place, so the day that lands there is today. The trash asks REMOVE THIS DAY?. Screen readers: each row has Move up, Move down and Remove. (D660, D662–D664, D620)"

## Phone steps (both phones, `com.alex.pumplex`; new character and existing character -> BODY)

1. Home, before the first set: tap the day name. ORDER shows every plan day with 1, 2, 3...; TODAY is on today's place; the open day is underlined.
2. Tap the trash on a row: REMOVE THIS DAY?; KEEP keeps it, REMOVE removes it and the sheet stays.
3. With 15 days (add days with + NEW WORKOUT): scroll the sheet to the last row and DONE; nothing is cut.
4. TalkBack: a row reads "3, TODAY, LEGS"; Move down moves it, TODAY stays on place 3.
5. Log one set, tap the day name: no ORDER.
