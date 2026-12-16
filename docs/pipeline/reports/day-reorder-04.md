# Report: day-reorder-04 (the exercise line in ORDER)

- **Branch:** `claude/day-reorder-04` (pushed; cut from `claude/day-reorder-fix2`, which holds 5 real drag-and-drop tests and the mid-drag test, then merged with `day-reorder` c2ccfca8)
- **Checks:** `test/day_sheet_test.dart` 47 pass (6 new here, 6 from fix2). One at a time, all pass: `flows/plan_test`, `phone_bugs_r3_test`, `a11y_text_test`, `semantics_labels_test`, `flows/home_test`, `flows/day_swipe_test`, `home_cards_store_test`. `flutter analyze lib test` clean. Whole suite not run. No adb.

## Cause of the "goes back" report (build 2028)

The drop always committed. A day with no name is called DAY n by its place (D536), so after any drop the ORDER list read DAY 1 .. DAY 12 top to bottom again: the move did not show.

## Built

- Each ORDER row shows under its name one small line with the day's exercises, as the cards name them (`displayName`, so en and ro), joined by " · ", one line with an ellipsis (key `order-moves-<id>`). Its text scale is held at 1.3 at most. A day with no exercises shows no line.
- The row pitch is 64 dp (was 52): the name (shrinks to fit, never cut) over the line. The place column follows.
- Screen readers read the line after the name: "3, TODAY, LEGS, SQUAT · ROW".
- The held row is the same row, so it keeps the line.
- Tests: the line text per day; no line for an empty day; a drag of an unnamed day keeps its line (the name becomes DAY 3, the line moves to the bottom); the held row shows the line; the screen-reader label; RO at 1.6 at 360 x 780 and 360 x 791 with 5 exercises per day and a long name.

## Known

- With the taller row, a finger in the last 30 dp of the screen pushes the held row up to about 10 dp past the screen edge (it was 52 dp high and stayed inside). The test of the bottom edge scroll now holds the finger 50 dp above the edge; the list still scrolls there. Earlier accepted: up to 20 dp over the bottom inset.
- The reduced-motion slide (standard list) is unchanged.

## Decision row

| D | Decision | Date | Source |
|---|---|---|---|
| D665 | **ORDER rows show the day's exercises.** Under the day name each ORDER row shows the day's exercises in one small line, as the cards name them, joined by " · ", cut with an ellipsis; a day with no exercises shows none. So a move of an unnamed day (DAY n follows the place, D536) shows. Screen readers read it after the name. Rows are 64 dp. | 16 Dec 2026 | Owner (phone check, build 2028) |

product-rules.md: add to the ORDER line (line 133): "Under each day name a small line shows the day's exercises as the cards name them (one line, ellipsis); a day with no exercises shows none. (D665)"

## Phone steps (both phones, `com.alex.pumplex`)

1. Tap the day name: each ORDER row shows its exercises under the name; a long one ends with "…".
2. With unnamed days, drag DAY 11 up to place 9: the row there is now called DAY 9 but shows DAY 11's exercises; the open day keeps its underline.
3. Romanian at a large text size: rows fit, nothing overlaps.
4. TalkBack on a row: place, TODAY if so, name, then the exercises.
