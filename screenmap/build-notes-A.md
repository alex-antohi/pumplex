# Build notes, agent A (workout state and saved data)

Branch `worktree-agent-a512202e65ec188a2`, based on `df7923d`. Spec read from branch `flow-handoff` (`screenmap/flowchart.md` "The workout state model", `docs/data-schema.md` section 7, `docs/decisions.md` D143 to D162, `screenmap/test-map.md`): those files are not in this worktree, so they were read with `git show flow-handoff:<file>`.

## Built

| Item | What changed | Files |
|---|---|---|
| 15 (D150, D160) | The SESSION record has `id`, `day`, `startedAt`, `endedAt`, `from` (`SessionFrom`: plan / last / picked), and on the open session `moves` and `setOrder`. Finished sessions are `sessions_v4` (a list, oldest start first), the open session `open_session_v1` (STARTED = this key exists), the picked moves `picked_moves_v1`. XP is still computed: one `sets` and one `session` (+50) event per session, crit seed = session id, the 10-set cap per session. Every reader of the date moved to the open session or the finished sessions (the 14 places of 7.1). The one-time migration of 7.5 (`_migrateSessions`) with `sessions_by_day_v0_backup`, safe to run twice, a stop in step 7 only deletes the old keys, Q43 case (finished + running workout: one open session with all the sets of the day). The app dying between the two writes of FINISH: the next start drops the open key. PAST SESSIONS: one row per finished session, key `session-row-<id>`, the running session is not listed (Q40), SESSION DETAIL by id. The session survives a restart and midnight. | `lib/game/model.dart`, `lib/game/rules.dart`, `lib/store.dart`, `lib/main.dart`, `lib/views/profile.dart` |
| 21 (D157) | Backup file version 8 (`sessions_v4`, `open_session_v1`, `picked_moves_v1`, no quest keys); versions 2 to 7 still load and go through the migration. Every LOAD BACKUP first deletes the workout state (`today_v2`, `ended_today_v1`, `open_session_v1`, `picked_moves_v1`, `workout_card_v1`) and clears the preview, the swap target and the coming-set values. | `lib/store.dart`, `lib/main.dart` |
| 5 (D147, our half) | `_finishSetup` no longer calls `seedStarterToday`; the function is gone. After LET'S GO!!! HOME shows NEXT UP (or NO PLAN), nothing started, nothing picked. The "needs a plan choice" gate was NOT built (agent C). | `lib/main.dart`, `lib/store.dart` |
| 8 (D151) | FINISH and CANCEL show at all times in a started workout (0 sets, the ADD EXERCISE card too), next to each other at the right of the dots row; both ask the shared `confirmRemove`. FINISH keeps its label; with 0 sets it saves nothing and HOME shows; with sets: WORKOUT COMPLETE!, KEEP / SAVE, then the session is closed. CANCEL deletes the open session (its sets and XP, so the level follows), HOME shows the card it was started from. The trash on the last card ends the session like CANCEL with no confirm. | `lib/views/workout.dart`, `lib/views/quest_done.dart`, `lib/main.dart`, `lib/store.dart`, i18n |
| 23 (D156) | No WORKOUT DONE tag (the `done` state, `quest_done_v1`, `questDoneToday` are gone). After FINISH, HOME is NOT STARTED. | `lib/views/quest_done.dart`, `lib/views/workout.dart`, i18n |
| 12 (D152) | ADD EXERCISE on the NO PLAN card, CHALK, add, DONE: the moves are picked, no session. The NO PLAN card is replaced by a card (tag NO PLAN, title FREE WORKOUT) that lists the picked moves with only START WORKOUT (`quest-accept`). FORGE IT from HOME picks too. The picked moves survive a restart and stay after CANCEL; FINISH with sets clears them. | `lib/views/workout.dart`, `lib/store.dart` |
| 6 (D148) | `_CopyDay`, its keys, `copyDay`, `pastDays`, `dayMoves` removed (LAST TIME AGAIN uses `sessionMoves`); i18n keys `today.copyTitle`, `today.empty`, `today.emptyHint`, `today.copy`, `today.copyCards.*`, `today.copyNote`, `today.more`, `today.olderDay`, `today.newerDay` removed in EN and RO. LAST TIME AGAIN and FREE WORKOUT stay. | `lib/views/workout.dart`, `lib/store.dart`, i18n |
| 14 (D159) | The history lines are back on the move card (taken off in `0a275b3`): the start day of each last finished session with the move, then weight, reps and sets, newest first, at most 5; a workout finished earlier today counts; the open session does not. `lastSetLog`, `lastDaySets`, `lastDaysSets` read the finished sessions newest `endedAt` first. | `lib/views/workout.dart`, `lib/store.dart` |
| 22 (D155) | The UNDO chip has no timer. One chip: it shows on the card of the move that has the newest set of the open session and undoes that set (`setOrder`, saved, so it survives PROFILE and a restart). | `lib/views/workout.dart`, `lib/store.dart` |

## Tests

- Baseline (clean copy of `df7923d`, before any change): 382 passed, 14 skipped, 0 failed.
- Final: `flutter analyze` no issues; `flutter test` 403 passed, 14 skipped, 0 failed.
- Shared helper for the new state: **`test/fixtures/started.dart`** (`startWorkout(store, moves, sets)`, `logSet(store, id)`, `addCard(store, id)`). Before D150 "Today has moves" was a started workout; `logSet` and `addCard` open a session first when none is open. All existing calls `x.addSet(` / `x.addToToday(` in the tests were turned into `logSet(x, ` / `addCard(x, `. Agents B and C should move their new tests to it at the merge.
- Tests added: `test/session_migration_test.dart` (nothing lost, total XP and level equal before and after, run twice, stop in step 7, the three day-of-update cases incl. Q43, backup v8 round trip with two sessions on one day and an open session, v7 import, LOAD clears the state); `test/workout_flow_test.dart` (rewritten: NOT STARTED does nothing, FINISH, FINISH with 0 sets, CANCEL only the open session, picked moves kept / cleared / restart, level down and LEVEL UP again, D160 per-session bonus and cap, midnight, trash last card, death between the FINISH writes, NEXT UP, two sessions on one day, UNDO order); widget tests in `quest_done_test.dart` (FINISH / CANCEL at 0 sets and on ADD EXERCISE, both dialogs, 0-set FINISH, CANCEL back to the plan card and to the picked card, no tag), `today_test.dart` (item 12 flow), `quest_cards_test.dart` (no COPY card), `today_card_test.dart` (history lines, today's finished workout, two on one day, 360 dp RO 1.6), `app_test.dart` (LET'S GO!!! starts nothing, two sessions on one day in PAST SESSIONS), `undo_test.dart` (no timer, one chip of any move).
- Tests removed: `test/starter_test.dart` (it only tested `seedStarterToday`); the COPY A PAST DAY widget test; the 5 s chip test.
- Tests changed because the rule changed: the date-session tests in `app_test.dart`, `plan_test.dart` (its `nextDay` now FINISHes the stores first), `quest_personas_test.dart` (`Sim.day` FINISHes first; midnight test rewritten), `today_test.dart`, `today_card_test.dart`, `levels_recap_test.dart`, `set_log_test.dart`, `workout_layout_test.dart` (the past line is back), `rewards_test.dart`.

## Touched outside my files / API changes

Files outside my list:
- `assets/i18n/en.json`, `assets/i18n/ro.json`: new keys next to `questDone.button` (`questDone.cancel`, `finishTitle`, `finishEmpty`, `cancelTitle`, `cancelSets.*`, `cancelYes`), removed `questDone.tag` and the COPY keys.
- Tests of the other agents' areas, only where my state change broke them: `chalk_test.dart`, `forge_test.dart`, `forge_sheet_test.dart`, `all_variants_test.dart`, `plan_sheet_test.dart` (BUILD ME ONE now expects no workout). CHALK and FORGE from HOME now pick (assert `store.pickedMoves`); tests that need CHALK twice or a workout card start a workout first.
- I did not touch `lib/views/chalk.dart`, `forge.dart`, `exercise_edit.dart`, `setup.dart`, `plan_sheet.dart`, `setChalk` / `store.chalk`, the long press on the forged title (`onEdit` in `_card`), or the EDIT PLAN call (`onEditPlan: widget.onEditPlan`) in `workout.dart`.

Store / model API:
- Removed: `seedStarterToday`, `endWorkout`, `completeQuest`, `questDoneToday`, `questDays`, `todaySession` (use `openSession`), `pastDays`, `copyDay`, `dayMoves` (use `sessionMoves(Session)`), `QuestDoneButton.done`.
- Renamed: `xpFirstSetOfDay` -> `xpFirstSetOfSession`; `lastSetReward(..).firstOfDay` -> `firstOfSession`; computed XP source `day` -> `session`; `isCritical(seed, ..)` (first parameter is the session id; positional, no call change).
- Same signature, new meaning: `addToToday` (no session: picks), `forge(.., toToday: true)` (no session: picks), `todayIds` (the open session's moves; empty when NOT STARTED), `inToday` (no session: the picked moves), `removeFromToday` (no session: unpicks; the last card ends the session), `addSet` (no session: nothing), `acceptQuest` (opens a new session; nothing while one is open), `acceptSideQuest`, `sessions` (finished only, by id), `history`, `setRecapSeen(sessionId)`, `lastDayQuest` (+ `id`), `saveTodayAsDay` (sets the open session's `from`), `backupVersion` = 8, `backupKeepsProfile` (version 3 and later).
- New: `started`, `openSession`, `pickedMoves`, `startPicked`, `startLast`, `finishWorkout`, `cancelWorkout`, `sessionById`, `newestSetId`, `undoNewestSet`, `today`, `backupVersions`, `sessionsKey`, `openSessionKey`, `pickedMovesKey`, `sessionsBackupKey`; `Session.id / day / startedAt / endedAt / from / moves / setOrder`, `Session.fromRecord`, `Session.toDayJson`, `SessionFrom`; `CancelWorkoutButton` (key `cancel-workout`).
- `main.dart`: `_completeQuest` is async (confirm first); `_finishSetup` only lost the seed call (agent C adds the plan-choice gate there).

## Not built

Nothing of my list. Not mine: the "needs a plan choice" gate of D147 (agent C, item 17). New D-numbers that the items ask for (D98, D6 changes) are not written: `docs/` must not be edited by agents.

## Unclear

1. CANCEL next to FINISH: both sit in the right slot of the dots row (34 % of the width), each text scaled down, so the dots stay in the exact centre (an existing test). Each keeps the full 48 dp row height as its tap target.
2. The FINISH dialog: title FINISH THE WORKOUT?, yes FINISH, no BACK; at 0 sets the line NO SETS YET. NOTHING IS SAVED. The CANCEL dialog: CANCEL THE WORKOUT?, "n SETS GO, WITH THEIR XP." when there are sets, yes CANCEL WORKOUT, no KEEP. The texts are mine (no owner wording given).
3. FINISH order: confirm, WORKOUT COMPLETE!, KEEP / SAVE, then the record is closed (7.2). If the card is left another way (SEE IT, another scene) the session is closed then.
4. The card with the picked moves keeps the tag NO PLAN and the title FREE WORKOUT (it "replaces" that card); START WORKOUT has the key `quest-accept`.
5. The UNDO chip shows only on the card of the move with the newest set. The tap on the set count and the HOLD on the object still take back the last set of the card shown (not part of D155).
6. The recap card: none while a set was done today (open session or a session started today), as before; else the newest finished session started before today (Q42).
7. LAST TIME AGAIN reads the newest finished session with moves, also one of today (7.4); before, "before today". The trash on the last card of a session started from the picked moves shows the picked card again (as CANCEL).
8. The migration runs when any old workout key exists (not only `sessions_v3`), so a phone that only had `today_v2` / `quest_days_v1` is converted too. A non-legacy day with 0 sets is dropped unless an XP event points to it.
9. `acceptSideQuest` (no view uses it) opens a session with no `from`.

## Bugs seen outside my items

- In `undo_test.dart`'s 392 x 851 dp view, opening the lifter profile showed `A RenderFlex overflowed by 118 pixels` in `lib/views/setup.dart:738`. Not investigated; the test was not kept.
