# 01: Prepare the Home code

**What to build:** Nothing changes on screen. The Home list code is split so later tickets do not collide, and the store gets the functions the later tickets need.

**Blocked by:** None (can start immediately)

**Status:** done

**Spec:** [SPEC.md](SPEC.md)

- [x] The Home list is split into separate files: the exercise card, the day title area, and the day pager. The old widget keys stay.
- [x] The store can give the cards of any day page without opening it (for the peek and the day row).
- [x] The store can move an exercise in a plan day to an index, and move a plan day to an index (the old one-step moves use these).
- [x] The store can remove an exercise with its logged sets, with the XP counted again (D479), and say if it was the day's only exercise.
- [x] The store can make a new plan day with its first exercise in one step (D483).
- [x] Test helpers for a long press, a move and a release exist in the flow test support.
- [x] All flow files and the touched tests pass unchanged; no screen change.

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [x] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [x] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.

## Built

Nothing changes on screen. All widget keys stay.

**Files**
- `lib/views/exercise_card.dart`: `ExerciseCard` (title row, pencil, set rows), keyed `section-<id>`.
- `lib/views/day_title.dart`: `DayTitle` (TODAY tag and sign), `DayDots`, `dayPageName`, `openDayName`, `openDayProgress`.
- `lib/views/day_pager.dart`: `DayPager` (list, sideways swipe, slide, scroll to top on another day; `DayPagerState.jump(i)`), `DayEndBlock`.
- `lib/views/workout.dart` keeps the scene, the open row, the bubble and the sheets.

**Store (unit tests: `test/home_cards_store_test.dart`)**
- `cardsOf(key)`: the cards of a day page, without opening it.
- `moveInTodayTo(id, index)`, `moveDayTo(id, index)`. `moveInToday` and `moveDay` use them.
- `removeExercise(id)`: D479. It also removes the day and opens + NEW WORKOUT. It asks no question. True: it was the only card.
- `addPlanDayWith(id)`: D483.

**Test helpers** (`test/flows/support.dart`): `longPress`, `dragTo`, `release`, `longPressDrag`.

**For 02**
- The scene's place comes from `workoutFrame` in `workout_layout.dart`.
- `workout.dart` still draws the sky, the set badge, the bubble, the dots (`strip.top + 37`) and the sign (`strip.top + 2`).

**For 03**
- Nothing on the Home uses a long press yet. The list is the `SingleChildScrollView` in `DayPager`, and its controller is private there. An edge scroll needs that controller, or the `Scrollable` above the card.
- The test helpers only move the thumb. They do not know the engine.

**For 04**
- The pencil, `card-off-plan` and `suggested-line` are in `exercise_card.dart`. `_editCard`, `_remove`, `_pick`, `_confirmRemove` and `ChipFlow` are still in `workout.dart`.
- `removeFromToday` still keeps the sets on a plan day (D387). The new trash path is `removeExercise`: use it for the screen-reader action and the test hook.
- `addPlanDay` (the empty day) is still the + NEW WORKOUT path. Change `_newWorkout` to pick first, then `addPlanDayWith` (use `store.useVariant` on the id first, as CHALK does). `_keepCards` also calls `addPlanDay` when the last LAST TIME card is removed (D470).

**For 06 and 07**
- `cardsOf` does not clear the rows added by ONE MORE SET (`_planned`); `openCard` does. A peeked page can show one row more than the opened page.
- After a move or a removal with no plan, the view must still call `_keepCards` (D470).

