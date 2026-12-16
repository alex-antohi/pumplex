# Day drag on Home: report

Branch `claude/day-drag-home` (from origin/next b6177d02). Ticket 1 = commit a97e56bb (function, instant). Ticket 2 = the motion commit after it. Not merged.

Owner words (16 Dec 2026): the day drag on Home works like the exercise drag. The day keeps its name; under it the exercises show, separated by dots. Delete is a drop on the trash. The day shrinks to the new form and the other days come into view. It REPLACES the ORDER list of the DAY sheet.

## What is built

Engine (`lib/views/lift.dart`):
- A second list: `LiftLayer(days:)`, `LiftKind.cards | days` on `LiftSlot` and `LiftHandle`.
- A deferred lift (`LiftList.outside`): the handle (the day name) is outside the list. The engine takes the name's rect as `rest`, calls `onLifted`, and measures the day slots in the next frame. Until it measures, the held slot is not collapsed (so the measure is true); a release before the measure puts the day down with no change.
- Aim rule: for an outside list the place changes only while the finger is inside the list area. The place comes from where the view's top is (not from how far the finger went), so a still hold on the name moves nothing.
- Scroll and edge scroll come from the day slots. `LiftTrash`, edge scroll and the drop settle are unchanged.

Home:
- `lib/views/day_rows.dart` (new): `DayRow` (name, and under it the exercises with ` · `), `DayRows` (fixed place column with numbers and TODAY, one scroll view of `LiftSlot`s), `dayHeldView`, `DayLayers` (the motion).
- `workout.dart`: `_liftDays()`, `_dayLiftIndex()` (lift only on a plan day, before the first set; not on LAST TIME or + NEW WORKOUT; 1 day lifts, for the trash). Drop in the list: `store.moveDayTo`. Drop on the trash: the existing `_removeDay` (REMOVE THIS DAY?).
- `day_pager.dart`: `hold` locks the pager during the hold. After the drop the pages sig changes, so the pager is built again on the same day at its new index, with no animation.
- `day_title.dart`: the name has a `LiftHandle` where the day can lift; no long press = tap there. Where the day cannot lift, a long press still opens the DAY sheet. Screen reader on the name: Move earlier / Move later / Remove (new i18n `day.moveEarlier`, `day.moveLater`, en + ro; `day.order` removed).
- `day_sheet.dart`: the ORDER list, `_OrderRow` and `onRemoveDay` are gone. The sheet keeps the name field, DONE and SAVE AS PLAN DAY.

Motion (ticket 2, `DayLayers`): one controller, 180 ms in and 180 ms out, ease out. Layer A (the cards) fades out and shrinks 8% toward the title and takes no touch. Layer B (the day rows) stands in its final layout from frame 1 and only fades in; no transform on the slots. The held row rises from the name's rect to the finger (the engine's 150 ms rise, with the card's held look and tilt). Drop: the row settles, the store moves the day, the pager jumps, the layers reverse. Back/cancel also reverses. Reduced motion: all at once.

## Tests (all pass)
- `test/flows/day_drag_test.dart`: 72 tests (new). Phones 360x780 and 360x791 with real insets; EN 1.0 and RO 1.6; 1 / 7 / 15 days: fit, no overflow, trash off the level bar, aim rule, pager lock and jump, edge scroll at 15 days. Also: no lift after the first set, on LAST TIME and on + NEW WORKOUT; held look; reduced motion; back while held; tap on the name opens the sheet; TODAY stays on its place after a drag and after screen-reader moves; exercise line; real-drag scenarios (OPPO 12-day cases); two drags in a row; rebuild mid-drag; motion (rows fade in 180 ms, cards fade and shrink, going out, reduced motion).
- Moved to the new behaviour, not weakened: `test/day_sheet_test.dart` (ORDER group removed; the sheet asserts no ORDER; TODAY store tests kept), `test/flows/plan_test.dart`, `test/phone_bugs_r3_test.dart` (the day trash is now a drop on the lift trash; helper `dropDayOnTrash` in `test/flows/support.dart`).
- Also run and green: `lift_test`, `flows/lift_exercise_test`, `flows/title_row_test`, `workout_layout_test`, `day_pages_test`, `flows/day_swipe_test`, `flows/train_a_home_test`. `flutter analyze lib test` clean.
- Not run: the whole suite (owner rule).
- Known, not mine: `test/world_buttons_test.dart` has 11 failures on origin/next too (stale key `day-progress-check`, left by train A).
- Dropped on purpose: the old screen-reader test "the exercises are read after the name" (the rows show only while held and are excluded from semantics; the day name carries the actions).

## product-rules.md: lines to change
The file is not in this checkout, so the old text is quoted from the day-reorder reports (which put it there). Check the exact lines. New lines end with "(owner, 16 Dec 2026)". No D-numbers.

1. The ORDER line (day-reorder reports 01 to 04; was line 133): REMOVE it whole. Old text: "A tap on the day name opens the DAY sheet. Before the first set it shows ORDER: one row for each plan day with its place number, name and trash; the place numbers stay and TODAY stays on today's place, so the day that lands there is today. The trash asks REMOVE THIS DAY?. Screen readers: each row has Move up, Move down and Remove." and its two additions: "A long press on a row's name lifts it with the held-card look; the other rows slide, the place numbers and TODAY stay, the sheet scrolls at its edges while a row is held, and the drop sets the order; the open day stays open" and "Under each day name a small line shows the day's exercises as the cards name them (one line, ellipsis); a day with no exercises shows none."
2. ADD, in its place: "A tap on the day name opens the DAY sheet (its name, DONE, SAVE AS PLAN DAY). Before the first set, on a plan day, a long press on the day name lifts the day: the cards fade out and shrink toward the title, and one row for each plan day comes into view, each with its name and, under it, its exercises with dots between (one line, ellipsis; none for a day with no exercises). The place numbers and TODAY stay on their places, so the day that lands on today's place is today (D620). The place changes only while the finger is inside the list; the list scrolls at its edges. The drop sets the order; the open day stays open and the pages show it at its new place. A drop on the trash asks REMOVE THIS DAY? (owner, 16 Dec 2026)."
3. ADD: "A day does not lift after the first set, on LAST TIME or on + NEW WORKOUT; there a long press on the day name opens the DAY sheet, as a tap. One plan day lifts, for the trash. (owner, 16 Dec 2026)"
4. The pre-lift rule on the card list (line "While a card or a day is lifted, a trash target shows" at line 86 of the old file, if the day-reorder change 3.5 was never applied): keep "While a card or a day is lifted, a trash target shows".
5. The screen-reader line (old line 333): "Each card title carries hidden screen reader actions: Move up / Move down and Delete. Plan days have Move up / Move down / Remove on their ORDER rows" -> "Each card title carries hidden screen reader actions: Move up / Move down and Delete. The day name carries Move earlier / Move later / Remove, before the first set. (owner, 16 Dec 2026)"
6. The day trash line: "The trash of its ORDER row removes it." -> "A drop of the day on the trash removes it, after REMOVE THIS DAY?."
7. The lift and slide line (old line 28): "the ORDER rows of the DAY sheet slide as the standard list does" -> "the day rows slide as the cards do" (same motion; the day view has the card's held look, tilt included, as the cards do).
8. Add the motion line: "The day rows fade in and the cards fade out and shrink in 180 ms (ease out); they reverse the same way after a drop or a cancel. With reduced motion everything changes at once. (owner, 16 Dec 2026)"

Replaced: the old rows "ORDER in the DAY sheet", "long press on the day name does the same as a tap", "ORDER rows have the screen-reader actions", "the trash of its ORDER row". Kept and moved to Home: place numbers and TODAY stay, the exercise line under the name.

## Phone steps (OPPO; no adb was used here)
Test data only, `com.alex.pumplex`. Do each with 1, 7 and 15 days (build plan with that many days; rename two days to long names; Romanian at the biggest text size once).
1. Home, before the first set, on a plan day: hold the day name (about half a second). The cards fade and shrink; the day rows come in; the held day rises from the name under the finger with the pink border and tilt. Check: no flash, no jump of the rows at the lift.
2. Keep the finger still on the name: nothing moves. Move into the list: the rows slide aside and the place follows the finger. Drop: the day settles, the cards come back, the same day is open at its new place; the squares row shows the new order.
3. Place numbers and TODAY never slide. Drag today's day up or down: TODAY stays on its place; the day that lands there is today.
4. 15 days: hold the finger at the bottom and the top edge of the list: it scrolls; the drop still lands on the right place.
5. Drop on the trash (top right of the scene): the question REMOVE THIS DAY? shows; KEEP leaves the plan; REMOVE removes the day. 1 day: the hold lifts it and only the trash works.
6. Back button while held: the day goes down, nothing changes.
7. After the first set, on LAST TIME and on + NEW WORKOUT: a hold on the name opens the DAY sheet. The DAY sheet shows no ORDER.
8. TalkBack on the day name: Move earlier, Move later, Remove.
9. Swipe sideways on the list while held: no page change. Quick tap on the name: the DAY sheet opens.

## Feel risks
- The held view is 252 dp wide (the row), but it starts from the name's box (about 200 x 44): the rise changes size at once, not by a tween. If it looks like a jump, tween the width in `_floating` for outside lists.
- The finger starts on the name, above the list; the first 150 ms the view rises toward it. If the rows are not measured in time (one frame) a very fast release does nothing: by design, it is a cancel.
- The 8% shrink toward the top-centre of the list and the 180 ms are untested on the phone. The cards under the rows are at opacity 0 but still built (cost: one extra layer for 180 ms).
- The place follows the view's top, not the finger. With a short row (60 dp) this feels the same as the cards; check long drags on 15 days.
- Fallback (hold opens the list, each row lifts as a card) was not needed: the deferred lift works in tests. It is not proven on the phone.
