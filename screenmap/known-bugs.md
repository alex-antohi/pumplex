# PUMPLEX known bugs

Date: 1 Dec 2026. Bugs and rough spots that are known and NOT fixed. Add a row when one is found outside the work in hand. Remove a row only when the fix is merged and checked; say so in the commit.

How to read: "Found" says who saw it and how. "On the phone" says if it was seen on a real phone. The phone test of 1 Dec 2026 was done on the build of branch `flow-build` (installed as PUMPLEX TEST, `com.alex.pumplex.flowtest`); its full results are in `phone-test-results.md`.

## Open

| # | What | Where | Found | On the phone | Status |
|---|---|---|---|---|---|
| B2 | A layout overflow of 118 pixels in the profile, on a narrow screen (392 x 851 dp). Flutter reports "A RenderFlex overflowed". | `lib/views/setup.dart`, about line 738 (the profile reuses the setup views). | Build agent A, in a test run. The test that showed it was not kept. | Not seen: test agent 3 looked at every PROFILE tab on the OPPO phone and saw no overflow. | Open. Not reproduced on a phone. It may show only on a narrower screen. |
| B5 | After two workouts on one day, the history on an exercise card shows two lines that look the same (same date). The user cannot tell them apart. | The history lines on the move card (`lib/views/workout.dart`, item 14). | Test agent 1. | Yes | Open. New with "several workouts on one day" (D150). |
| B6 | WORKOUT COMPLETE! says "1 SETS" for one set. | The WORKOUT COMPLETE! card text. | Test agent 3. | Yes | Open. Wording. Not known if it is new. |
| B7 | After DELETE CHARACTER, the READY step of the new setup still shows the class, the difficulty and the area of the deleted character. | The setup state after a delete (`lib/main.dart`, `lib/views/setup.dart`). | Test agent 3. | Yes | Open. Not known if it is new. The new character can still change them with BACK. |
| B8 | The day names in the collapsed EDIT PLAN are cut off ("FULL BO..."). | `lib/views/plan_sheet.dart`, the day row. | Test agent 1. | Yes | Open. Not known if it is new. |
| B9 | The set panel label "SET n" shows the number of sets already logged, not the number of the set the user is about to do. | The set panel on the move card (`lib/views/set_log.dart`). | Test agent 1. | Yes | Open. May be as designed; not judged. |
| B10 | After UNDO of the first set of a workout while a later set stays, the +50 first-set bonus moves to the set that stays. The total is right, but the XP shown drops by 10, and by 60 at the last UNDO. | XP is worked out from the sets each time (`lib/store.dart`). | Test agent 2. | Yes | Open. Works as the rules say; the jump may surprise the user. Not judged. |
| B11 | In CHALK a forged exercise and the exercise it was made from look the same: after forging a PLANK, the plain PLANK card shows IN TODAY / IN THE DAY. | The CHALK result cards (`lib/views/chalk.dart`). | Test agent 2. | Yes | Open. Not known if it is new. |
| B12 | The FORGE edit screen keeps the big title FORGE; only a small grey label says EDIT MOVE. | `lib/views/forge.dart`. | Test agent 2. | Yes | Open. Looks, not a fault. |
| B13 | Once, the exercise picked on the NO PLAN card was gone after the test app was updated to a newer build. A plain close and open of the app keeps it (checked twice). | `picked_moves_v1` in `lib/store.dart`. | Test agent 2 saw it gone; test agent 3 could not repeat it with a restart. | Seen once, not repeated | Open. Cause not known. It may also be a wrong note of the first test agent about its end state. |
| B14 | The BACKUP LOADED. bar was still on HOME a moment after a restore. | The message bar (`lib/main.dart`). | Test agent 3. | Yes | Open. The bar stays 4 seconds by design; likely not a fault. |

## Will not be fixed (the owner's decision)

| # | What | Where | Decision |
|---|---|---|---|
| B1 | MELT of a forged exercise that is in a plan day deletes the exercise but leaves its place in the plan day. | `meltForged` in `lib/store.dart` removes the move from Today only. | The owner answered Q51 on 1 Dec 2026: leave it as it is. |

## Fixed on branch `flow-build` and checked on the phone (1 Dec 2026)

| # | What | Fix | Checked |
|---|---|---|---|
| B3 | The NEW ITEM! card said ADDED TO TODAY when FORGE was opened from a plan day. | Item 20 (D154): it says ADDED TO THE DAY. | Test agent 2: PASS. |
| B4 | After LOAD BACKUP, exercise cards that were in the workout before the load stayed. | Item 21 (D157). | Test agent 3: PASS. An open workout with a set was gone after the load. |

## Not tested on the phone

- A workout left open over midnight (the phone clock was not changed). Covered only by an automated test.
- The update of an existing install in place. The phone refused the test build over the night app (a different signing key). The conversion of old data was tested by loading a backup of the old app instead: every number matched.
- The SEE IT button on the LEVEL UP card, the UPGRADE scene, SAVE AS A PLAN DAY?, and a tap on the NEW ITEM! card before it closes.
