# Report: swipe-log 06, the nudge

- **Train:** C
- **Branch and commit:** `claude/swipe-log-06-217dfd` at `<see the last commit of the branch>` (pushed)
- **Checks:** touched test files: `test/swipe_row_test.dart`, `test/set_rows_test.dart`,
  `test/flows/nudge_test.dart` (new), `test/flows/swipe_log_test.dart` pass (46 tests);
  `flutter analyze lib test`: clean. The full suite was not run (pipeline rule).

## What changed

- `lib/store.dart`: `setsInApp`, the sets of every saved session plus the open one (D512).
  No new saved data.
- `lib/views/swipe_row.dart`: `onNudged` (called once, when the nudge starts) and a test
  switch `SwipeRow.nudges` (`@visibleForTesting`, true in the app). The nudge itself is
  ticket 01's: paint only, a touch stops it, none with reduced motion.
- `lib/views/set_rows.dart`, `lib/views/exercise_card.dart`: pass `nudge` and `onNudged`
  through to the open coming set's `SwipeRow`.
- `lib/views/workout.dart`: the open coming set nudges when `setsInApp < 3` and that set
  (exercise + row) has not nudged on this screen yet. DONE and a delete mark the set that
  opens again as nudged (D517, story 49b). A logged set open to edit never nudges.
  Copies (held card, Day rail, D621) get no `onLog`, so they have no swipe row and never nudge.
- `test/flutter_test_config.dart`: `SwipeRow.nudges = false` for every test, as
  `LifeFx.enabled`. Tests that need the nudge switch it on (`nudge_test`, `swipe_row_test`).
  So no other test file changes.
- `test/flows/nudge_test.dart` (new, stories 44-49b): first 3 sets nudge with lime under,
  then none; saved sets count; an old user (3+) never; reduced motion never; a tap during
  the nudge hits + where the row stands, logs nothing, stops the nudge; no nudge after DONE;
  no nudge after a delete, also when the delete brings the count below 3 again;
  360 x 780 and 360 x 791 with insets; Romanian at 1.6.
- `test/swipe_row_test.dart`: switches the nudge on; tests for `onNudged` and the switch.

## Decision rows (the orchestrator adds them)

None. D512, D515 and D517 cover the build.

product-rules.md line(s): none.

## Phone steps (the orchestrator runs them)

The OPPO test data has more than 3 logged sets, so it never nudges there (story 46).

1. Old user: open the app on the OPPO with its test data. The open set does not move by itself.
2. New user: profile -> SAVE BACKUP first. Then DELETE CHARACTER and make a new character
   (setup). On Home, the open set waits about 0.4 s, slides about 24 dp right with lime under
   it, and slides back (about 1.1 s in all). Once only.
3. Log the set with a swipe right. The next open set nudges once. Log again: the third set
   nudges. Log the third set: the fourth open set does not nudge.
4. During a nudge, tap + on the weight. The weight goes up, no set logs, the row stops at once.
5. Tap a logged set (it opens to edit), then DONE. The open set that comes back does not nudge.
6. Delete a logged set. The set that opens again does not nudge.
7. Android Settings -> Accessibility -> Remove animations on, new character again: no nudge.
   Turn it off again.
8. Restore: LOAD BACKUP with the file from step 2.
9. Screenshots: the card stays inside the screen during the slide; nothing is clipped.

## Feel risks (what the owner should try)

- **Timing:** 400 ms wait, 350 ms out, 350 ms back. The wait may feel slow, or the nudge
  may come while the eye is still on the burst of the set before.
- **Size:** 24 dp right. It may be too small to see on a 44 dp row, or the lime strip may
  look like a fault.
- **Count:** 3 sets. A new lifter may log 3 sets before they notice the nudge.
- The nudge plays while the list scrolls to the next open set (D444); check that the two
  moves do not look like one jerk.

## Open questions

- After an app restart, the open set nudges again if fewer than 3 sets are logged (the
  "nudged" memory lives only on the screen, D512 says "no new saved data"). Is that OK?
- A delete that brings the count below 3 lets the next new sets nudge again. Is that OK?

## RC C.1 fix (16 Dec 2026, branch `claude/swipe-log-c1`)

- **Bug (RC C build 2024, OPPO):** with 0 sets logged, a swipe right on the open set did not
  log; the day pages moved to the day before (Day 9 -> Day 8; on Day 1 they bounced back).
- **Where:** not in train C. It was in `swipe-log` before C (5fd29585): ticket 01's `SwipeRow`.
- **Cause:** `SwipeRow` builds its drag recognizer with `RawGestureDetector`, which does not
  read `MediaQuery.gestureSettings`. So the row used Flutter's touch slop (18 dp). The day
  `PageView` (a `Scrollable`) uses the phone's slop: on Android about 8 dp. On a swipe of
  small moves (a finger, or `adb input swipe`) the day pages passed their slop first and
  won the drag. With 1+ sets the day pages are locked (D457), so the swipe always logged.
  Tests had no gesture settings: both sides used 18 dp, and the row (deeper) won.
- **Fix:** `lib/views/swipe_row.dart`: the recognizer takes
  `MediaQuery.maybeGestureSettingsOf(context)`, as `GestureDetector` and `Scrollable` do.
- **Test:** `test/flows/swipe_log_test.dart`: with the phone slop (8 dp, `t.view.gestureSettings`),
  day 2, 0 sets: a swipe from the set number, 250 dp in 12 and in 60 moves, logs the set and
  the day stays. The 60-move test was red before the fix (day went to d1, 0 sets).
- **Phone steps:** as before, on a day with 0 sets logged (Day 9 of the test data): swipe
  right on the open set with `adb input swipe` 150 -> 900 px, 300-600 ms, at y 1300-1500.
  The set logs and the day stays. Also swipe beside the open set (above the cards): the day
  still changes (D448).
