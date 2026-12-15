# 07: Lift and remove an exercise

**What to build:** Exercise cards lift, reorder and go to the trash (D477–D479, D484, D486).

**Blocked by:** 03, 06

**Status:** built

**Spec:** [SPEC.md](SPEC.md)

- [x] A long press on a card title lifts it, collapsed to its title, first set row and "..". Drag up or down; others make room; the list scrolls near its edges.
- [x] The drop writes the order to the plan day; it works during a workout; the open set stays on its exercise; the list does not jump unless the open row is hidden (D444).
- [x] While lifted, the trash shows at the top right over the scene.
- [x] A drop on the trash removes the exercise with its sets and XP, with the four questions (none / ITS N SETS GO TOO / <DAY> GOES TOO / both), buttons REMOVE and KEEP.
- [x] The only exercise takes its day too; the view goes to + NEW WORKOUT; the last plan day ends the plan. No logged set left: the workout is a draft again and the swipe unlocks.
- [x] On the LAST TIME page the trash is off for its only card. Old empty days still show (D486).
- [x] Screen-reader actions Move up, Move down and Remove on each card title (D484).

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [x] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [x] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.

## Built

**Wired** (`lib/views/workout.dart`, `exercise_card.dart`)
- `LiftLayer(cards: _liftCards())` wraps the Home stack once. `LiftTrash(key: lift-trash-place)` sits at the top right of the scene (6 dp in). `LiftSlot(key: slot-<id>)` wraps each card (the card keeps its own `section-<id>` key). `LiftHandle` is on `exercise-title-area`.
- `LiftedCardView` (in `exercise_card.dart`) is the floating form: title, counter, first set row, "..". It shares `cardName` and `cardCounter` with the card. `ExerciseCard.spacing` is the one spacing of card and `inset`.
- `onDropped` calls `store.moveInTodayTo` at once, then `_keepCards` (LAST TIME makes DAY 1, D470; tested). `onTrash` calls the existing `_remove`, so it uses `askRemoveExercise` (the D479 question). `canTrash` is false for the only card of LAST TIME.
- Screen readers: Move up and Move down (new `today.moveUp`, `today.moveDown`, en and ro) next to REMOVE on `exercise-title-actions`. They use the same `_moveCard`.
- D444: the list follow already watches the card order, so a move scrolls only when the open row is hidden.

**Tests:** new `test/flows/lift_exercise_test.dart` (reorder, open set, trash place, question, KEEP, only exercise, last plan day, draft again, LAST TIME, set row, screen readers; EN 1.0 and RO 1.6 at 360 x 780 and 360 x 791 with insets).

**Store test:** `home_cards_store_test.dart` 'the open page gives its own cards, sets and all' failed because since D489 `addSet` of an exercise not on the card does nothing. I moved the test to the new behaviour: it adds the exercise with `addToToday` first. The expected result is the same. The code is unchanged.

**For 08**
- Wrap the day pages in `LiftViewport` and pass `days:` to the same `LiftLayer` (`_liftCards()` is the pattern). Day name handle: `LiftHandle(axis: Axis.horizontal)`.
- `onTrash` for a day must ask every time. `_remove` is for cards only.
- The trash place is already there; the layer draws it for both.

**Open**
- Not tried on a phone or emulator. The trash place at the top right is not seen on a real scene (a bubble or the level bar may be near it).
