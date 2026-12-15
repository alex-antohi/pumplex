# 08: Lift and remove a day

**What to build:** Whole days lift, reorder sideways and go to the trash (D480, D481, D484).

**Blocked by:** 07

**Status:** built

**Spec:** [SPEC.md](SPEC.md)

- [x] A long press on the day name lifts the whole day page at about 85% with a tilt; the other plan days shrink to about 60% in a row and slide aside; the row scrolls near the screen edges.
- [x] The drop sets the new order; the squares update after the drop; unnamed days take their name from their place (D485).
- [x] A drop on the trash always asks (REMOVE THIS DAY?); the last plan day ends the plan.
- [x] Only before the first set; the LAST TIME and + NEW WORKOUT pages cannot be lifted.
- [x] The DAY sheet keeps only the name (and SAVE AS PLAN DAY on a one-off); MOVE EARLIER, MOVE LATER and REMOVE DAY go.
- [x] Screen-reader actions Move earlier, Move later and Remove on the day name (D484).

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [x] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [x] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.

## Built

**Wired** (`lib/views/workout.dart`, `day_title.dart`)
- `LiftLayer(days: _liftDays())` next to `cards:`. `count` = plan days. It is null from the first set and with no plan. `view` is `_dayPage(key)`: the name and `0/n`, then `_peek(key)` in a clip (built from `store.cardsOf`).
- `_ExercisePanel` wraps its box (title row and list) in `LiftViewport`. So the lifted page is as big as the title row plus the list.
- `DayTitleRow` got `liftIndex`, `onMoveEarlier`, `onMoveLater`, `onRemove`. `liftIndex` puts `LiftHandle(axis: Axis.horizontal)` on the name; it is null on LAST TIME, + NEW WORKOUT and after the first set. A tap still opens the DAY sheet. `DayTitleRow.nameBlock` is now public (the lifted page uses it).
- `onDropped` calls `store.moveDayTo` (only if the plan is still the same). `onTrash` calls `_removeDay`: the shared confirm dialog (REMOVE THIS DAY?, keys `day-remove-*`) every time, then `store.removePlanDay`. The last day ends the plan.
- Screen readers on `day-edit`: Move earlier, Move later (new `day.moveEarlier`, `day.moveLater`, en and ro) and REMOVE. Same moves and same question.
- DAY sheet: only the name (and SAVE AS PLAN DAY). MOVE EARLIER, MOVE LATER, REMOVE DAY, their texts (`today.moveEarlier`, `today.moveLater`, `day.remove`) and `store.moveDay` are gone.

**Tests:** new `test/flows/lift_day_test.dart` (row and drop, squares, names from place, trash asks, KEEP, last day ends the plan, drag to the edge, back, no lift in a workout, on LAST TIME or + NEW WORKOUT, screen readers, DAY sheet; EN 1.0 and RO 1.6 at 360 x 780 and 360 x 791 with insets). Old tests moved to the lift or to the store call (`day_sheet_test`, `plan_test`, `home_test`, `day_pages_test`, `phone_bugs_r3_test`): where a test removed a day in a workout the lift is off, so it calls `store.removePlanDay`.

**For 09**
- The title row is `Row(name, 6 dp, squares)`. Put the TODAY button between them or at the right end; the name `Expanded` is also the lift handle, so keep the button outside it.
- `_titleRow` in `workout.dart` builds the row. The lifted day page has its own name block; it needs no button.
- Greyed other days: the lift row shows the plan pages through `_dayPage`; grey them there too if the owner wants the same look.

**Open**
- Not tried on a phone or emulator. The scale of the lifted page (85%) and of the row (60%) are only seen in tests. The trash place and the title row may touch at the right end on a real scene.
- No new decision. D480, D481, D484, D485 cover it; product-rules.md was already true.
