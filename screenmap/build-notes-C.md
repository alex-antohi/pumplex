# Build notes, agent C

## Built
- Item 1 (D158): `SummaryView` rows CLASS, GEAR, DIFFICULTY, AREA have no pencil and no tap (`_SummaryRow.onTap` is optional now; the editing-mode PLAN row keeps its icon and tap). `lib/views/setup.dart`.
- Item 17 (D147): `_chose` in `_SummaryViewState` is set by BUILD ME ONE (opened) and by I HAVE MY OWN (sheet answered, also with no exercise). LET'S GO!!! on the first setup without it shows `summary-need-choice` (key `summary.planNeed`, EN + RO) and does not call `onGo`. BUILD ME ONE no longer shows as selected by default. No change in `_finishSetup`.
- Item 4 (D146, REMOVED by D166: PASTE MY LIST is gone): `_PasteSheet` has a BACK button (`paste-back`) and USE THIS PLAN asks `confirmRemove` (keyPrefix `plan-confirm`, keys `summary.planReplace*`) every time; No keeps the sheet open. `lib/views/plan_sheet.dart`.
- Item 7 (D149): `PlanSheet.openDay`, `showPlanSheet(openDay:)`, `editPlan(openDay:)`. The card day is passed from NEXT UP / OR cards.

## Tests
- Baseline: the worktree was run once while I was already editing, so it is not clean: +359 ~14 -1 (1 failure in a file I did not touch, not identified).
- Final: `flutter analyze` no issues; `flutter test` +390, 14 skipped, 0 failed.
- app_test first launch: `pushes.pushes` is now 2 (the BUILD ME ONE sheet is a route).
- Changed: plan_sheet_test (paste tests confirm; BUILD ME ONE test taps `plan-build`), app_test first launch (BACK from READY, BUILD ME ONE tap), shots_test (taps BUILD ME ONE before GO).
- Added: plan_sheet_test (READY no pencil; LET'S GO!!! needs a choice; own with no exercise; paste confirm yes/no; paste BACK; random text; openDay), quest_cards_test (EDIT PLAN opens the card's day).

## Touched outside my files
- `lib/views/workout.dart`: `TodayView.onEditPlan` is now `ValueChanged<String?>?`; the plan-day card passes `d.id`, the no-plan cards pass null.
- `lib/main.dart` (one line): `onEditPlan: (day) => editPlan(context, _store, openDay: day)`.

## Not built
- Items 10 and 11 (optional).

## Unclear
- I HAVE MY OWN counts as a choice when its sheet returns a plan (DONE or any change). Closing the sheet with no change does not count.
- The spec files (`screenmap/`, `docs/decisions.md` D143+) were not in this worktree (untracked in the main checkout); I read them from the main checkout.

## Bugs seen outside my items
- None.
