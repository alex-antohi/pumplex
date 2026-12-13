# Bugs found by the flow tests (`test/flows/`)

Each open bug has a test that is skipped with `skip: 'BUG: ...'`. Change `skippedTest` to `testWidgets` when you fix it.

| Test | Expected (decision) | What happens | Where |
|---|---|---|---|
| `home_test.dart`: a day row tapped on the ADD EXERCISE card opens that day with its ladder | A tap on a day row opens that plan day, and the open day card shows its set ladder (D374, D375). | The title changes to the new day, but the ADD EXERCISE card stays. It happens when the last exercise shown is also the first one of the new day. Steps: plan DAY 1 (squat, bench), DAY 2 (bench, row); NEXT, NEXT; tap DAY 2. | `lib/views/workout.dart:119` (`_openRow`) and `:580`: the card moves only when `store.pickedCard` changes. | **Fixed** (13 Dec 2026).
