# Build notes, merge of agent A into flow-build

## Conflicts and how they were resolved
- `lib/views/workout.dart` (`_ExerciseText` constructor): B removed `onEdit`, A added `lasts` (history lines, D159). Kept `lasts`, no `onEdit` (B, D153). C's `onEditPlan: ValueChanged<String?>?` came in without conflict.
- `test/chalk_test.dart` (3): B's "FORGE reveal" tests kept (no button, closes after 3 s, first CHALK screen) and A's "picked" asserts: `store.todayIds` became `store.pickedMoves` (FORGE from HOME picks, D152); A's `pickedCard` / card-text asserts dropped in those spots because CHALK shows on top of HOME there (D154). The nickname test keeps `forgedById(..).nickname` plus `pickedMoves`.
- `test/forge_sheet_test.dart`: no `forge-another` (D154) and `pickedMoves == [f.id]` (D152).
- `test/plan_sheet_test.dart`: C's three new READY tests kept; A's BUILD ME ONE test kept (renamed to say no workout starts, D147).
- `test/quest_cards_test.dart`: C's EDIT PLAN test kept; A's renamed START WORKOUT test kept.
- `test/today_test.dart`: A's setup (`startWorkout`, todayIds `[x0, pick]`) with B's D144 asserts (CHALK stays on the list, card shows IN TODAY); A's "back to start view" asserts dropped (D144).

## Tests whose setup changed (after the merge)
- `chalk_test.dart`: "CHALK from the swap icon of the EDIT sheet ..." and "the EDIT sheet of a catalog move: no edit icon ..." used `store.addToToday(id)` as "started"; now `addCard(store, id)` (D150). Assertions unchanged.

## Code changes outside conflict resolution
None.

## Tests added
- `plan_sheet_test.dart`: LET'S GO!!! needs a plan choice (stays on READY with the message), then after I HAVE MY OWN + DONE lands on HOME, nothing started, nothing picked (D147, D150).
- `chalk_test.dart`: FORGE IT from CHALK opened on the NO PLAN card: NEW ITEM! card closes by itself, first CHALK screen with nothing picked, after DONE the forged move is on the picked card, no workout (D152, D154).

## Result
`flutter analyze`: no issues. `flutter test`: 418 passed, 14 skipped, 0 failed. Nothing left failing.
