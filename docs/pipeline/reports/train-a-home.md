# Train A: home — report

Branch `claude/train-a-home`. No merge. No adb.

## Built

1. **No x/x beside the day name (D690).** The count and its check icon are gone from the title row (`lib/views/day_title.dart`). The name alone shows. The screen reader label is the name and "edit".
2. **Cards grow in (D693).** New widget `GrowIn` (`lib/views/grow_in.dart`): from 95% with a fade, 200 ms, once. It wraps the TAP FOR NEW EXERCISE card in the live list. It also wraps an exercise card that is new in the open day (for example a pick from CHALK). The cards that were there when the day opened do not grow. The peeks of the moving pages do not grow. Reduced motion: at once.
3. **FINISH greyed before the first set (D692).** `DayEndBlock` has `showFinish`. FINISH shows at the end of the list on every page that has cards. It is the normal greyed `BrutalButton` (50%, `onTap` null, screen reader: disabled). After the first set it is the normal FINISH. It does not show on + NEW WORKOUT and on the empty card. The list does not scroll to the greyed FINISH (`_follow` goes to FINISH only in a workout).
4. **Day squares (D691).** Today's square is a wider rectangle with the word TODAY (ro AZI) inside, lime outline kept. The fill (the filled box that slides) takes the shape of the square it is on, and the word turns to the background colour under it. Squares now have their own x and width (`_SquareLayout`). A tap on today goes to today.
5. **Sheet drag (D694).** One fix in the shared sheet code (`lib/sheet_drag.dart`, `showBrutalSheet`). It covers the Menu, DAY, Level menu, CHALK, FORGE and the others.

## Cause of 4 (the tap on a square)

Not a bug. A rule blocks it. Product rules: "In a workout the squares stay, and a tap on one does nothing. (D475, D448)" and "From the first set until SAVE or DISCARD, the swipe is locked. (D448)". In the code: `onTap: store.started ? null : …` in `day_title.dart`, and `DayPager.jump` returns when `_store.started`. In a workout `pagesOf(store)` is only the open day: the other day pages are not built, so there is nothing to show. (D457 only makes the workout a draft again when the last set goes; it is not the lock.)

- Before the first set, a tap on any square opens that day. Tests: `day_pages_test`, `title_row_test` (RO 1.6, 12 days) and the new `train_a_home_test`.
- After the first set the tap stays off, as the rule says. I did not change this: a tap would have to show a day page that the workout hides. If the owner wants the tap in a workout, that is a new rule (D448 and D475 change). Open question below.
- I found no other cause: the owner probably taps in a workout, or on a day that is cut at the edge in a long plan.

## Cause of 5 (the sheet drag)

Flutter's sheet drag moves the route's animation value, and the route shows that value through a sharp ease-out curve. So at the start of a drag the sheet hardly moved (it looks late), and then the rest came fast (it looks like a jump). The stock sheet hides this by switching to a linear curve at drag start; with an inner scroll view it does not start at all, because the list wins the drag. Fix: `enableDrag: false` and our own `SheetDrag`. It moves the sheet by pixels, 1:1 with the finger. The touch slop (about 18 dp that the finger already moved) is paid back over the next 2 to 3 frames, so it neither lags nor jumps. A pull down on a list that sits at its top moves the sheet too (overscroll). A pull up brings the sheet back before the list moves. Release: closes past half the height or on a fling over 700 dp/s; else it springs back (180 ms). On close the route slides the sheet on from where the finger left it. The sheet colour and its 4 dp top line now move with it (the sheet is a transparent route; `SheetDrag` draws colour and line). Reduced motion works: no animation, drag still closes.

Limit: the first 18 dp of finger move are still not "seen" by the system as a drag (touch slop); they are paid back at once, so the sheet is under the finger within 2 to 3 frames. Check on the phone.

## Tests

- New: `test/sheet_drag_test.dart` (5), `test/flows/train_a_home_test.dart` (8).
- Changed to the new rules: `title_row_test` (no progress; 6 whole squares when more than 7 squares and today is in view; the tap helper walks by the edge square), `other_days_test`, `home_test`, `today_look_test`, `ui_polish_test`, `finish_test`, `logged_sets_test`, `home_finish_test`, `home_first_set_test`, `today_test`, `app_test`, `chalk_test` (FINISH is now greyed, not missing).
- Run one by one, all pass: the files above plus `day_pages_test`, `day_swipe_test`, `bar_goes_test`, `edit_paths_test`, `chalk_slide_test`, `day_sheet_test`, `level_menu_test`, `menu_test`, `menu_backup_test`, `forge_sheet_test`, `today_open_test`, `swipe_log_test`. The batch of the other sheet users is in the commit message / the orchestrator suite.
- `flutter analyze lib test`: no issues. The whole suite is NOT run (orchestrator does).

## Squares at RO 1.6 / 360 dp

- Up to 7 squares (a plan of 6 days and +): all 7 show whole, today wide. Row = 6 x 28 + (28 + extra) with extra 32 (en TODAY) or 14 (ro AZI). Test "RO at 1.6, 360 x 780/791, 6 plan days: the row fits" passes (name, squares, no overflow).
- More than 7 squares (7 days and +, or more): the window shows 6 whole squares while today is in view (the wide square takes the room of one), 7 when it is out of view; half squares at the cut edges. The window width does not change, so the name keeps its room. This is the only change from "7 whole".
- The name has about 32 dp (en) / 14 dp (ro) less room than before. Long names scale down (they did before).

## Decision rows (proposed; orchestrator adds them)

| No. | Row text | Changes |
|---|---|---|
| D690 | **No x/x beside the day name.** The count of exercises with a set, and its check icon, leave the day title row. The row shows the name only. | D474: "the day name and progress on the left" |
| D691 | **TODAY square.** Today's day square is a wider rectangle with the word TODAY (ro AZI) inside, with the lime outline. A tap on it goes to today's page. The other squares stay 20 dp squares. With more than 7 squares the window shows 6 whole squares while today is in view. A tap on any square opens that day only while the day pages can be shown, that is before the first set (D448 lock stays). | D658 (look A: outline only), D532/D537 ("7 squares at a time"), D475 |
| D692 | **FINISH is always at the end of the list, greyed before the first set.** On a page with cards FINISH shows before the first set: greyed, not tappable (screen reader: disabled). After the first set it is the normal FINISH (D376). It does not show on + NEW WORKOUT and on the empty card. The list does not scroll to it before the first set. | D451 ("FINISH (after the first set)"), D376 |
| D693 | **Cards grow in.** TAP FOR NEW EXERCISE and an exercise card that is new in the open day grow in from 95% with a fade, 200 ms (D674 as proposed, 180 ms there). Cards present when the day opens do not. Reduced motion: at once. | adds to D504 / D460; D674 is a proposal only |
| D694 | **Sheet drag.** Every bottom sheet follows a drag down at once, 1:1, also over a list that sits at its top; it closes past half or on a fling, else it springs back. One handler in `showBrutalSheet` (`SheetDrag`). | D588 / D542 ("a swipe down closes it": now smooth) |

## Product-rules lines to change

- Line 60. Old: "The day title row is 44 dp, under the scene. It shows the day name and its progress. A tap on the name opens the DAY sheet. There is no sign in the scene. (D474)". New: "... It shows the day name. There is no count beside it. ... (D474, D690)".
- Line 49. Old: "Today's square has a lime outline. A tap goes to that page. They are under 44 dp. (D475, D486) The row shows 7 squares at a time ...". New: add "Today's square is wider, with the word TODAY (ro AZI) in it. (D691)". And: "With more than 7 squares and today in view the window shows 6 whole squares. (D691)".
- "There is no TODAY button. Today's square has a lime outline, the today mark; ... A tap on it goes to today's page. (D658)". New: add "The square is a wide rectangle with the word TODAY (ro AZI). (D691)". The word "TODAY" is now on screen, so a screen reader says the name and "TODAY" as before.
- Line 52. Old: "In a workout the squares stay, and a tap on one does nothing. (D475, D448)". Unchanged (this is the cause of 4). Add: "A tap on a square opens its day whenever the day pages can be shown: before the first set. (D691)".
- Line 97. Old: "+ ADD EXERCISE always ends the list. FINISH follows it after the first set. (D451)". New: "TAP FOR NEW EXERCISE always ends the list. FINISH follows it: greyed and off before the first set, the normal FINISH after it. It is not on + NEW WORKOUT and the empty card. (D451, D692)".
- Line 195 (FINISH section). Old: "FINISH shows after the first set. It asks SAVE, DISCARD or KEEP GOING. (D376, D451)". New: "FINISH is at the end of the list; before the first set it is greyed and off. After the first set it asks SAVE, DISCARD or KEEP GOING. (D376, D451, D692)".
- Line 78. Old: "With no unlogged set left, no row is open. Nothing can be logged. FINISH shows. (D454)". Unchanged.
- Line 283. Old: "A tap outside, back or a swipe down closes it. (D588, D542)". New: add "The sheet follows the finger at once. (D694)".
- New line near the add card (line 98): "The add card and a new exercise card grow in from 95% with a fade in 200 ms; with reduced motion at once. (D693)".

## 5 phone steps

1. Open Home on a plan day, before any set. Check the title row: the day name only, no "0/2". At the end of the list FINISH shows greyed. Tap it: nothing happens.
2. Look at the squares: today's is a wide rectangle with TODAY (ro AZI). Tap another square, then a third one, then today's: each opens that day, today's goes back to today. Swipe the pages: the fill slides and the wide fill shows the word in the dark colour. Check a plan with 7 days.
3. Log one set. FINISH is now the normal button. The squares take no tap (rule). Delete the set: FINISH is greyed again.
4. Tap TAP FOR NEW EXERCISE, pick an exercise from CHALK: the new card grows in (not a pop). The add card moves down. Turn on reduced motion: no grow.
5. Open the Menu. Put a finger on it and drag down slowly: it follows at once, with no lag and no jump. Let go before half: it springs back. Past half: it closes smoothly. Do the same on the DAY sheet, the Level menu and CHALK (start the drag on the list at its top, then on the header).

## Open questions

- Owner: should a tap on a square work in a workout? Today the rule (D448) says no, and the other days are hidden in a workout. If yes, a new rule is needed (for example "a tap asks to leave the workout").
- The 7-day plan (8 squares) shows 6 whole squares with today in view. Say if the owner wants 7 and a smaller TODAY.
