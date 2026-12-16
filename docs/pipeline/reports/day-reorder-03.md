# Report: day-reorder-03 (the day lift and the day grid go)

- **Branch:** `claude/day-reorder-03` (pushed, cut from `day-reorder` d498d256)
- **Checks:** `flutter analyze lib test` clean. One at a time, all pass: `day_sheet_test` (29), `lift_test` (21), `lift_math_test` (11), `phone_bugs_r3_test`, `day_pages_test`, `a11y_text_test`, `semantics_labels_test`, `quest_cards_test`, `card_gestures_test`, `trash_test`, `today_look_test`, `flows/home_test`, `flows/plan_test`, `flows/title_row_test`, `flows/swipe_log_test`, `flows/lift_exercise_test`, `flows/owner_rules_test`, `flows/phone_r5_test`. Whole suite not run. No adb. `graphify update` not run (no graphify-out in this worktree).

## Built

- `day_title.dart`: the day name has no `LiftHandle` and no screen-reader move or remove actions. A long press calls `onName`, as a tap does (the DAY sheet). `liftIndex`, `onMoveEarlier`, `onMoveLater`, `onRemove` and `RailDayName` are gone. The squares window function moved here as `squareWindow` (was `railWindow` in lift.dart).
- `lift.dart` is cards only: no `days` list, no `railView`, no `LiftViewport`, no `axis` on `LiftHandle`, no day grid maths, no settle animation, no app-lifecycle observer, no keep-inside clamp. The card drag (D518–D522) is unchanged.
- `workout.dart`: `_liftDays`, `_railDay`, `_dayPlace` and the `LiftViewport` wrapper are gone; `_peek` has no `grey` switch.
- `day_rail.dart` is deleted.
- The ORDER trash closes the DAY sheet when it removes the last plan day (no plan left to order).
- i18n keys `day.moveEarlier` and `day.moveLater` removed (en and ro); nothing uses them now.
- Tests removed with the code: `flows/day_rail_test`, `day_rail_aim_test`, `day_rail_direct_test`, `day_rail_polish_test`, `flows/lift_day_test`, `flows/rail_grid.dart`, the day grid groups of `lift_math_test`, the 3 day tests of `lift_test`, the Day rail half of one `swipe_log_test`. Moved to the ORDER trash: 2 `flows/plan_test` tests and 1 `phone_bugs_r3_test`. New in `day_sheet_test`: a long press on the name opens the sheet and lifts nothing; the name has no move or remove action; after the first set a long press opens the sheet with no ORDER.

## Known (accepted by the orchestrator, 16 Dec 2026)

- Reduced motion: the ORDER rows still slide (the standard Flutter reorderable list).
- A held ORDER row near the bottom can lie up to about 20 dp over the bottom inset; the screen edge never cuts it.

## Decision rows

New text for D664 (replace the row from ticket 01):

| D | Decision | Date | Source |
|---|---|---|---|
| D664 | **The day name and screen readers.** A long press on the day name does the same as a tap: it opens the DAY sheet. Nothing on Home lifts a day. Screen readers: the day name has only its tap; each ORDER row reads its place, TODAY if it is today's place, and its name, with Move up, Move down and Remove. | 16 Dec 2026 | Owner (option B) |

Mark as replaced by D660–D664 (the day lift, rail and grid): D480 (the day part: "Lift a day"), D499, D520, D521, D523, D528, D529, D530 (the trash and screen-reader parts move to D663/D664), D533, D534, D535, D536, D621, D622, D623, D624, D650, D655, D656, D657. D484: the day-name actions are replaced by D664 (the card actions stay).
Stay: D620 (today keeps its place), D531, D532, D537, D538, D658.

## product-rules.md changes

1. Remove line 134 whole: "A long press on the day name lifts the day, before the first set only. It lifts as a narrow cut page ... Today keeps its place: after a move, the day that stands in today's place is today. (D620)" (the D528–D536, D620–D624, D650, D655–D657 grid line). D620 is already in line 133.
2. Line 133: add at the end, before the D list: "A long press on the day name does the same as a tap. Nothing on Home lifts a day." and make the list "(D660–D664, D620)".
3. Line 28: "The lift and the slide of cards and days show no tilt and move at once." -> "The lift and the slide of cards show no tilt and move at once; the ORDER rows of the DAY sheet slide as the standard list does." (D207, D486, D661)
4. Line 46: "on the open page, on peeks and in the lifted day row" -> "on the open page and on peeks".
5. Line 86: "While a card or a day is lifted, a trash target shows" -> "While a card is lifted, a trash target shows".
6. Line 136: "The day trash removes it." -> "The trash of its ORDER row removes it." (D483, D486, D663)
7. Line 333: "Each card title and the day name carry hidden screen reader actions: Move up / Move down (Move earlier / Move later for days) and Delete." -> "Each card title carries hidden screen reader actions: Move up / Move down and Delete. Plan days have Move up / Move down / Remove on their ORDER rows (D664)."
8. Status line 8: add "D660–D664 (day order list)".

## Phone steps (both phones, `com.alex.pumplex`; new character and existing character -> BODY)

1. Home before the first set: a long press on the day name opens the DAY sheet; no day lifts, no grid, no trash shows.
2. A tap on the day name still opens the DAY sheet; a sideways swipe on the list still changes the day page.
3. A long press on an exercise title still lifts the card; it moves and drops; the trash at the top right still takes it.
4. With one plan day: ORDER trash -> REMOVE: the plan ends, the sheet closes, BUILD A PLAN shows.
5. TalkBack on the day name: only "Edit day" (no Move earlier / Move later).
