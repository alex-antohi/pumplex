# PUMPLEX: work items and the automated tests

Date: 1 Dec 2026. Source: `screenmap/flowchart.md` draft 14 (items 1 to 23), the D-numbers D143 to D162 (the decisions of 1 Dec 2026), and the files in `test/` at commit `df7923d`.

Nothing was run. The line numbers are from the files as they are now. Each "breaks" line names a test that will fail or must change when the item is built. For a test that I read, the line of the assertion is given. For a test that I only found by name, the line is the start of the test and the line says "check".

## 1. How the tests are run

- The only command in the repo is in `README.md` (section "Test"): `flutter test`. It runs every file in `test/` and needs no device.
- No CI config exists (no `.github/`, no other pipeline file). `docs/HANDOFF.md` and `docs/exercise-list-plan.md` say: run `flutter analyze` and `flutter test` after each step.
- Run the commands from the repo root. The tests read `assets/` files from disk by a relative path.
- One file: `flutter test test/chalk_test.dart`. One test: `flutter test test/chalk_test.dart --plain-name "BACK TO TODAY"`.
- `test/flutter_test_config.dart` switches the idle animations off (`LifeFx.enabled = false`) for every test. `test/life_test.dart` and `test/loops_test.dart` switch them on.
- `test/shots_test.dart` makes screenshots. It has almost no assertions; a changed screen does not fail it, but a changed key can.
- `test/open_chalk_helper.dart` (`openChalkSheet`) opens CHALK from the last card of the workout. Many files use it.

## 2. The big cross-cutting risk (items 5, 8, 12, 15, 23)

Today almost every widget test does this: `store.addToToday(...)` or `store.addSet(...)`, then `pumpWidget(GymApp(store: store))`, then expects the workout screen with its cards. In the wanted model "Today has moves" is NOT "the workout is started". If the build keeps `addSet` and `addToToday` as an implicit start, these tests survive. If the build needs an explicit start (a new store call, for example `startWorkout()`), all of them need a shared helper that starts the workout first.

Files with this pattern (check each, by name): `today_test.dart` (483, 508, 532, 566, 592), `today_card_test.dart` (196, 251, 276, 290), `card_gestures_test.dart` (76), `undo_test.dart` (all tests, through `_open`), `set_log_test.dart` (101 to 285), `workout_layout_test.dart` (150, 194, 249, 301, 349, 397, 418, 445, 471, 555), `app_test.dart` (588, 612, 1134, 1186, 1197, 1262, 1294, 1322, 1338, 1746, 1771, 1786), `chalk_test.dart` (1071, 1144, 1172, 1351, 1409, 1435), `life_test.dart` (141, 164), `quest_done_test.dart` (110, 147, 165).

Advice: write one helper in `test/` (for example `startedStore(...)`) in the first step of the build, and use it everywhere. Then the file lists below only name the tests whose expected behaviour changes.

## 3. Map, item by item

### Item 1. READY rows have no pencils (D158)

Breaks: nothing asserts the pencils. `shots_test.dart:233` and `:400` take screenshots of READY (check only).

New tests:
- `plan_sheet_test.dart`, group "setup summary" (334): on READY there is no `PxIcon` with id `edit` and no tap target for a row. The rows CLASS, GEAR, DIFFICULTY and AREA still show.
- `app_test.dart` "first launch" (988): BACK from READY goes to AREA with the chosen area kept (the value is changed with BACK).

### Item 2. CHALK opens fresh (D143)

Breaks (they call `store.setChalk(...)` and then open CHALK and expect the results; a fresh CHALK shows the picker and ignores the words):
- `chalk_test.dart`: 278 (280), 304 (306, 337), 441 (435), 473 (479), 503 (505), 520 (522), 657 (664), 679 (681), 833 (836), 853 (855), 1071 (1076, 1083), 1089 (1091, 1098).
- `plan_sheet_test.dart`: 217 (220, "ADD EXERCISE opens CHALK", `chalkPlus` needs results), 274 (setChalk at 277; the swap case is item 18).
- `today_test.dart`: 368 (376, setChalk before `openChalkSheet`).
- `forge_test.dart`: 265 (270) and 302 (307): both set words, open CHALK and scroll to FORGE IT at the end of a result list.
- `forge_sheet_test.dart`: `_openForge` (helper used by 125 and 140) sets the words first.
- `all_variants_test.dart`: 258 (check how it gets to the results of the move EXTENSION).
- `chalk_test.dart:1071` and `:1089` ("BACK TO TODAY ... wipes the words") stay valid in meaning (DONE clears), but their set-up uses `setChalk`.
- Fix for all: a test helper that opens CHALK and taps the words (a tool, a move tile) in the picker, instead of `setChalk`.

New tests:
- `chalk_test.dart`: set `store.chalk` to words, close CHALK with DONE, open it again: `store.chalk` is empty and `chalk-tiles` (the picker) shows, not `chalk-results-view`.
- Same, but the close is a swipe down / `handlePopRoute` (no DONE): the words are gone on the next open (the owner's 2.16a).
- Same from the three openers: EDIT PLAN (`plan-add-move-0`), HOME NO PLAN card (`today-open-chalk`), the last workout card.
- `store`: `setChalk` is empty after `ChalkSheet` opens (unit level).

### Item 3. After an add, CHALK stays on the exercise list (D144)

Breaks:
- `chalk_test.dart:520` (555 to 558): after ADD TO TODAY it expects `store.chalk` empty and `chalk-tiles`. It must expect the results list and the same card with IN TODAY.
- `all_variants_test.dart:258` (310, 311): the same two lines.
- `plan_sheet_test.dart:217` (225 to 227): after the add in a plan day it expects `chalk-tiles` and no `chalk-results-view`. It must expect the results and IN THE DAY.
- `plan_sheet_test.dart:274` (check: after `chalkPlus` it taps `chalk-back-today`).

New tests:
- `chalk_test.dart`: add from HOME. `chalk-results-view` still shows, `store.chalk` still has the words, the card shows IN TODAY (`chalk-result-today-<id>`), a second card can be added.
- `plan_sheet_test.dart`: the same in a plan day with IN THE DAY; DONE then returns to EDIT PLAN with the move in the day.

### Item 4. PASTE MY LIST: BACK and a confirm (D146) (REMOVED by D166: PASTE MY LIST and its tests are gone)

Breaks:
- `plan_sheet_test.dart:179` (195): taps `paste-use` and expects 2 days at once. It must confirm the dialog first (`plan-confirm-confirm`).
- `plan_sheet_test.dart:155` (171): `paste-use` from 0 days; the confirm shows also when the plan is empty.
- `shots_test.dart:408` to `412`: takes screenshots only (check the keys).

New tests:
- `plan_sheet_test.dart`: `paste-use` opens `plan-confirm-dialog` with the overwrite text; cancel keeps the sheet open and the plan as it was; confirm gives the pasted days. This also holds when the plan is empty.
- `plan_sheet_test.dart`: a new BACK button on the paste sheet (key to be chosen, for example `paste-back`) closes the sheet; the plan sheet keeps its unsaved changes (add a day first, then paste, then BACK, then count the days).
- `plan_sheet_test.dart`: READ IT with random text still says that no move was found (regression for steps 2.22 to 2.24).
- `paste_test.dart` (50 to 141): no change; it tests the parser only.

### Item 5. After LET'S GO!!! no workout is started (D147, changes D98 and D138)

Breaks:
- `app_test.dart:988` "first launch" (1124 to 1131): expects `today-empty-card` not shown and `world-object` shown (the starter workout). It must expect HOME with NEXT UP and no `world-object`. It also taps LET'S GO!!! with no plan choice (1117): that is item 17.
- `plan_sheet_test.dart:349` "BUILD ME ONE (default)" (359): expects `todayIds` not empty. It must expect empty. The test also names a "default"; see item 17.
- `plan_sheet_test.dart:362` and `:363`: Today is empty already; add the NO PLAN card check (item 17).
- `starter_test.dart`: 31 (for each class), 44, 52, 60 all test `seedStarterToday`. If the function is removed, delete the file. If it stays for another use, rename the tests.
- `quest_personas_test.dart`: 263 (279, "user from before plans ... seed does nothing"), 289 (291, "seedStarterToday on a brand new user fills a full day"), 322 (336). The same.

New tests:
- `plan_sheet_test.dart`: for each path (BUILD ME ONE, I HAVE MY OWN with moves, I HAVE MY OWN with none): after LET'S GO!!! `store.todayIds` is empty, no session is open, and HOME shows `quest-card` (NEXT UP) or the NO PLAN card.
- `app_test.dart`: after the burst HOME shows START WORKOUT and no FINISH and no CANCEL.

### Item 6. Remove the COPY A PAST DAY card (D148)

Breaks:
- `quest_cards_test.dart:74` (89, 90): expects `copy-day-card` after NO PLAN, and the title says "COPY (D142)". Remove those lines; the card order is NEXT UP, OR cards, NO PLAN.
- `today_test.dart:401` "COPY A PAST DAY": delete the test.
- `today_test.dart:271` (286 to 292): uses `store.copyDay`. Remove those lines if `copyDay` goes.
- `quest_personas_test.dart:100` (234) and `:262` group (281): use `copyDay` for the LAST TIME case. Keep them only if the LAST TIME AGAIN card still uses `copyDay`.
- `quest_cards_test.dart:126` "no plan and a past day: LAST TIME first": stays (the card stays).

New tests:
- `quest_cards_test.dart`: with past days and a plan, swiping through all cards never shows `copy-day-card`, and the text "COPY A PAST DAY" (and `today.copy*`) is not on screen.
- `app_test.dart:168` (language keys): the removed keys are removed in EN and RO (the test already checks that both files have the same keys).

### Item 7. EDIT PLAN from a HOME card opens with that day expanded (D149)

Breaks: nothing asserts the old `_lastOpenDay` from a HOME card. `plan_sheet_test.dart:504` ("the open day stays open") covers the close with the back button; check that it still holds.

New tests:
- `plan_sheet_test.dart`: open `PlanSheet` with an `openDay` (the name of the new parameter is the builder's choice) for day 2: only day 2 shows its moves; the other days are collapsed.
- `quest_cards_test.dart`: tap EDIT PLAN on NEXT UP and on an OR card: the sheet opens with the day of that card expanded.
- `plan_sheet_test.dart:124`: from READY (BUILD ME ONE, I HAVE MY OWN) nothing changes.

### Item 8. FINISH and CANCEL always visible, both ask first (D151)

Breaks:
- `quest_done_test.dart:110` (118): expects the button not shown before the first set. FINISH now always shows. Taps at 128 and 154 to 157 and 172 to 175 go straight to WORKOUT COMPLETE!; they need the confirm dialog tap.
- `quest_done_test.dart:147` and `:165`: the same tap on `complete-quest`.
- `quest_done_test.dart:189` and `quest_cards_test.dart:181` (190 to 194) and `:198`: layout of the dots, the count and FINISH. A second button (CANCEL) changes the row; the asserted rects change.
- `workout_flow_test.dart:21` and `:54`: they call `store.completeQuest()` and `store.endWorkout()`. The API changes (FINISH with no set saves nothing, CANCEL is new).
- `quest_personas_test.dart`: lines 90, 161, 181, 187, 216, 284, 302, 348 call `completeQuest`.
- `plan_test.dart:353` and `:369`: `completeQuest` on an empty Today and in a broken backup.

New tests:
- `quest_done_test.dart`: with 0 sets FINISH (`complete-quest`) and CANCEL (new key) both show, also on the ADD EXERCISE card.
- Tap CANCEL: the shared confirm dialog opens. No keeps the workout and the sets. Yes: the sets of this workout and their XP are deleted, `store.totalXp` goes back to the value before the start, HOME shows the card the workout was started from.
- Cancel after a level-up: the level goes back down (`levelFor(xp)` of the new total).
- CANCEL keeps the sets of an earlier finished workout of the same day.
- CANCEL of a workout started from the card with picked exercises: HOME shows that card again with the exercises.
- Tap FINISH: the dialog opens; No keeps the workout; Yes with sets shows WORKOUT COMPLETE!, then KEEP or SAVE AS when it applies.
- FINISH with 0 sets: no WORKOUT COMPLETE! card, nothing saved (`store.history` unchanged), HOME shows.
- Trash of the last move ends the session with no confirm (D151 text, state model).

### Item 9. Edit a forged move from the EDIT sheet (D153, changes D83)

Breaks:
- `chalk_test.dart:1351` "FORGE edit (D78)": opens FORGE by `longPress` on `exercise-title-area` (1366, 1387, 1419). It must open the EDIT sheet (`today-edit`), tap the name, then FORGE. The check at 1366 to 1370 ("a plain tap opens nothing") is reversed: a tap on the name in the EDIT sheet opens FORGE.
- `chalk_test.dart:1409` "MELT with no sets asks too" (1419): the same long press.
- `chalk_test.dart:1435` "a long-press on a catalog card title opens nothing": stays; add the forged case.

New tests:
- `chalk_test.dart` or `all_variants_test.dart:183`: the EDIT sheet of a forged move looks the same as for any move (same keys), and the name has an edit icon. For a catalog move there is no edit icon and a tap on the name does nothing.
- A tap on the name opens FORGE with the title EDIT MOVE and the buttons BACK, MELT, SAVE.
- SAVE saves the nickname and returns to the EDIT sheet; BACK returns without saving.
- MELT shows a trash icon, asks the dialog, KEEP keeps, MELT deletes (`store.forged` empty, `todayIds` empty).
- A long press on the name of a forged move on a workout card opens nothing.
- The same from a plan-day move (`plan-edit-0-0`).

### Item 10. LOAD BACKUP uses `confirmRemove` (optional, no D-number)

Breaks: `app_test.dart:1728`, `:1740`, `:1741`, `:2018`, `:2024` use the keys `backup-load`, `backup-replace-dialog`, `backup-replace-cancel`, `backup-replace-confirm`. If the shared dialog has other keys these lines change. `app_test.dart:2042` (the text "IT REPLACES ALL THE DATA ON THIS PHONE") changes only if the text changes.

New tests: none needed beyond keeping the five assertions above green.

### Item 11. Remove the dead `_editing` summary mode (optional, no D-number)

Breaks: none found by name (`grep` for `_editing` and `editing:` in `test/` found nothing).
New tests: none. Run the whole suite. `class_screen_test.dart` (78 to 146) and `area_lifter_test.dart` (74, 89) use the setup views and are the ones to watch.

### Item 12. Moves added from HOME do not start the workout (D152)

Breaks:
- `today_test.dart:458` (an empty Today: NO PLAN holds ADD EXERCISE) and `:483` (ADD EXERCISE card opens CHALK): check; they depend on the model in section 2.
- `quest_cards_test.dart:74`: the card list; the NO PLAN card is replaced by the card with the picked exercises after an add.
- `today_test.dart:368` (store `addToToday` then expects the sheet and cards).
- All tests of section 2 that add to Today and expect the workout screen.

New tests:
- `today_test.dart`: from an empty Today, ADD EXERCISE, a tool, ADD TO TODAY, DONE: HOME shows a card that lists the picked exercises with only START WORKOUT (`quest-accept`) and no ADD EXERCISE; no session is open; no FINISH, no CANCEL.
- START WORKOUT on that card opens the workout with the picked exercises and 0 sets.
- The picked exercises survive a close and open of the app, and a visit to PROFILE.

### Item 13. FILTERS removes all filters (D145)

Breaks:
- `chalk_test.dart:346` (393 to 397): "FILTERS goes back to the picker and keeps the words"; it expects `{'body.chest','tool.dumbbell'}`. It must expect empty.
- `chalk_test.dart:441` (452 to 459): after FILTERS it picks a move and expects `{'tool.barbell','move.press'}`. It must expect `{'move.press'}`.
- `chalk_test.dart:925` (945 to 947 and 957): the same pattern with `store.setChalk({})` as a patch.
- `chalk_test.dart:1071`: DONE already clears.

New tests:
- `chalk_test.dart`: in the results, tap FILTERS: `store.chalk` is empty and the picker shows with nothing selected.
- Any other exit of the results (x on the last word, DONE, back) leaves no words. Pick a tool, FILTERS, pick a move tile: only the move word is picked.

### Item 14. The move card shows the last date with weight, reps and sets (D159)

First find why the card shows nothing (item 14 in `flowchart.md`). The existing tests say the card shows no past day on purpose.

Breaks:
- `today_card_test.dart:196` "the card: no past days" (203 to 206): `last-time-label` and `last-time-sets` must NOT show. They must show now. The title and the comment say the opposite.
- `today_card_test.dart:251` (262, 263): the same two keys on a 360 dp phone at three text scales.
- `workout_layout_test.dart:349` (376) and `:555` (562, 563): "no past line"; the card height with 0, 1 and 5 past days is now different (a line is added).
- `today_card_test.dart:65`, `:76`, `:97`: the store functions `lastDaySets` and `lastDaysSets` stay, but they must read the past sessions (item 15). Check the "before today" rule when two workouts run on one day.

New tests:
- `today_card_test.dart`: a move with a past day shows the date (for example `19 NOV`) and the sets text (for example `102×4 · 72×12`) in `last-time-label` and `last-time-sets`.
- The card of a move with no history shows no line and does not overflow.
- Two past sessions on one day: the line shows the newest session.
- At 360 dp and text scale 1.6, in Romanian: no overflow.

### Item 15. A workout is a session (D150, also D160)

Breaks (these tests state the old rule or the old saved format):
- `app_test.dart:659` "one session per calendar day": `store.sessions.keys == ['2026-11-21']` (665) and `sessions_v3` as a map from the date (673 to 676).
- `app_test.dart:680` "a later day is a new session": the date ends the session (684 to 692).
- `app_test.dart:766` "each session keeps its own" class, difficulty and area.
- `app_test.dart:804` "XP ... first set of the day": `source == 'day'` once (816) and `s.length * xpFirstSetOfDay` (825, 828). The bonus now counts per session (D160).
- `app_test.dart:322` and `:291` (xp of a session in the migration), `:852` (migration), `:882` (backup round trip), `:1938`, `:1975`.
- `rewards_test.dart:57` (`firstOfDay`, 63 to 69): the flag is "first of the session".
- `today_test.dart:271` "the day ends: a new day starts empty" (279 to 285): the date does not end a workout (the owner, Q37).
- `workout_flow_test.dart:21` (46 to 52 "the next day nothing is ended").
- `quest_personas_test.dart:295` "midnight: quest at 23:59 with sets, then the next day" (the open session continues).
- `levels_recap_test.dart:68` group (90, 112, 122): the recap card reads the last day or session.
- `app_test.dart:1467`, `:1543`, `:1636`, `:1673`, `:1699`: PAST SESSIONS list by date (`session-row-<date>`); one row for each session now. The row key changes.
- Backups: `all_variants_test.dart:163`, `forge_test.dart:89`, `plan_test.dart:290`, `:369`, `quest_done_test.dart:95`, `quest_personas_test.dart:100`, `:208`, `app_test.dart:1719`.
- `fixtures/original_backup.json`, `original_import.json`: check that the converter still reads them.

New tests:
- START WORKOUT after a finished workout the same day: the cards open with 0 sets; the finished sets stay in history.
- Two finished workouts on one day: `store.history` has two sessions; PAST SESSIONS shows two rows for that date.
- A workout left open over midnight: after a restart on the next day `todayIds` and the sets are still there, and FINISH saves it under the start day.
- The saved format: a migration test from `sessions_v3` (date map) to the new format, with the same sets and XP; the backup file round trip with two sessions on one day.
- D160: the first set of a second workout the same day gives +50 XP (`xpEvents` has two `day` or `workout` events); set 11 of one exercise counts inside one session (set 11 gives 0 in each session separately).
- CANCEL deletes only the sets of the open session (see item 8).

### Item 16. CANCELLED (FORGE ANOTHER opens the first CHALK screen)

No test. The button is removed by item 19.

### Item 17. LET'S GO!!! needs a plan choice (D147)

Breaks:
- `app_test.dart:988` (1117): taps LET'S GO!!! with no choice and expects to leave the setup. It must tap BUILD ME ONE first (or expect the message).
- `plan_sheet_test.dart:349` "BUILD ME ONE (default)": the test name and the missing tap on `plan-build` assume a default choice. A fresh READY has no choice now.

New tests:
- `plan_sheet_test.dart`: LET'S GO!!! with no choice stays on READY, shows the message, saves no profile (`prefs.getString('profile_v1')` is null).
- I HAVE MY OWN with no exercise (DONE with an empty day) counts as a choice: LET'S GO!!! leaves the setup and HOME shows the NO PLAN card (`today-open-chalk`), Today empty.
- BUILD ME ONE chosen, then LET'S GO!!!: leaves the setup.
- English and Romanian texts exist for the message (`app_test.dart:168`).

### Item 18. CHALK from the swap icon opens with the words of the swapped move (D143)

Breaks:
- `plan_sheet_test.dart:274` (277, 289): sets other words first and expects results; the swap now picks the words of the swapped move.
- `all_variants_test.dart:183` (208): taps `edit-swap`; check what it expects of CHALK.
- `today_card_test.dart:161` "SWAP" (168 to 180): store level (`startSwap`, `swapTarget`); stays if the store API stays.
- `today_card_test.dart:196` (230): checks that `edit-swap` shows only.

New tests:
- `plan_sheet_test.dart`: EDIT sheet of a plan-day move, swap icon: `store.chalk` has the body, tool or move words of that move; the results show; the first add takes the place of the move.
- The same from a workout card (a move with sets: the confirm dialog first).
- After the swap and DONE, the next ordinary open of CHALK is fresh (no words kept; ties to item 2).

### Item 19. The NEW ITEM! card has no button and closes after 3 seconds (D154)

Breaks:
- `chalk_test.dart:1172` (1200, 1202 to 1209): expects `FORGE ANOTHER` and a tap on the loot overlay. It must expect no button, and the auto close after 3 seconds to the first CHALK screen. The test also checks `pickedCard` and the Today card title after the close (1207, 1208); with the picker shown, those checks change.
- `chalk_test.dart:1212` (1221 to 1225): the reduced motion variant; the tap close and `todayIds`.
- `chalk_test.dart:1288` (1323 to 1335): "No auto-close: the loot card stays until a button" and the tap on `forge-another`. Both are reversed.
- `chalk_test.dart:1338` "FORJA (D83)" (1344): the key list has `forge.another`.
- `forge_sheet_test.dart:140` (162 to 170, 172 to 176): `forge-another` must not exist; the tap on the reveal.
- `forge_test.dart:265` (282, 283 to 285): "kept for FORGE ANOTHER (D83)", then `store.chalk` empty after a tap.
- `app_test.dart:168`: the key `forge.another` is removed from EN and RO.

New tests:
- `chalk_test.dart`: after the loot card shows, `forge-another` is not found; after `pump(3 s)` the loot card is gone and the first CHALK screen shows (`chalk-tiles`, `store.chalk` empty). The forged move is in Today.
- A tap before 3 seconds closes to the same place.
- With reduced motion the card still stays 3 seconds.

### Item 20. The NEW ITEM! card says ADDED TO THE DAY from a plan day (D154)

Breaks: `forge_sheet_test.dart:140` (167): `find.text('ADDED TO TODAY')` is right for a workout; it must stay for that case.

New tests:
- `plan_sheet_test.dart`: from a plan day, ADD EXERCISE, FORGE IT, FORGE IT: the card says ADDED TO THE DAY (or the day name) and not ADDED TO TODAY; the move is in the day, not in Today (`store.todayIds` empty).
- EN and RO text for the new key.

### Item 21. LOAD BACKUP leaves no old cards (D157)

Breaks: `app_test.dart:882` (check what is asserted about `todayIds` after the import), `:1938`, `:1975`. `forge_test.dart:89`, `all_variants_test.dart:163` and `plan_test.dart:290` do not assert Today.

New tests:
- `app_test.dart`: make a backup, add two moves to Today, import the backup: `store.todayIds`, `store.carousel` and `store.pickedCard` hold only what the backup has; no open session unless the backup has one.
- A widget test: LOAD BACKUP then the small workout card: HOME shows no card from before the load.
- A backup with no profile (`app_test.dart:1938`) keeps its rule.

### Item 22. The UNDO chip stays (D155)

Breaks:
- `undo_test.dart:75` "the chip goes after 5 s; a new set restarts the time" (77 to 86): delete it.
- `undo_test.dart:63` (72): after the undo `_chip findsNothing`; check against the one-chip rule.
- `undo_test.dart:88` (93): `await _wait(t, 6)` then `_chip findsNothing`. The chip stays now; the 44 dp dot logic must be redone.
- `undo_test.dart:118` (320 dp: the chip moves neither the dots nor + CHALK) and `:142` (animations off): they wait for the chip to go; check.
- `today_card_test.dart:196` (217): `undo-chip` after a set; stays.

New tests:
- `undo_test.dart`: after a set, `pump(30 s)`: the chip is still there.
- After two sets there is one chip; a tap undoes the newest set only (`store.setsToday` is 1).
- The chip stays after a visit to PROFILE and back (check).

### Item 23. No WORKOUT DONE tag on HOME (D156)

Breaks:
- `quest_done_test.dart:110` (138 to 141): expects `quest-done-tag` after the card and `_button` gone. The tag must not exist; HOME shows the cards.
- `quest_done_test.dart:206` "QUEST DONE clears" (210 to 227): `questDoneToday` semantics.
- `workout_flow_test.dart:21` (42): `store.questDoneToday` isTrue after `endWorkout`.
- `quest_personas_test.dart:90`, `:216`, `:356`: `questDoneToday` isTrue.
- `quest_done_test.dart:54` (the key list `questDone.*` in both languages), `:95` (backup keeps `quest_done_v1`): check if the stored mark stays.
- `plan_test.dart:369`: `questDoneKey` in a broken backup.

New tests:
- `quest_done_test.dart`: after FINISH and yes, no `quest-done-tag` is found; HOME is "not started" (`questToday` null, no FINISH, no CANCEL).
- After a finished workout, START WORKOUT is offered again (ties to item 15).

## 4. Other decisions of 1 Dec 2026 that need tests

- D160 (XP bonuses by session): see item 15. Also `rewards_test.dart:33`, `:42`, `:57` (the per-set formulas stay).
- D161 (PROFILE has no BACK; the small workout card returns): `app_test.dart:1802` "the phone back button goes one level up ... on the workout it leaves the app" stays. New: a widget test that PROFILE has no BACK button (`find.text('BACK')` finds nothing on the profile root) and that a tap on `workout-card`-style tile returns to the workout.
- D162 (a class or difficulty change does not touch the plan): `app_test.dart:766` (class, difficulty and area can change) stays. New: after `setClass` or `setDifficulty`, `store.plan` is the same object value; only the CHALK order and marks change (`app_test.dart:698` "the class lights your gear" covers the second part).

## 5. Where each existing test file is affected most

Count of tests named above, by file:

| File | Tests named |
|---|---|
| `chalk_test.dart` | about 20 (items 2, 3, 9, 13, 19) |
| `app_test.dart` | about 15 (items 5, 15, 17, 21, 10) |
| `plan_sheet_test.dart` | about 8 (items 2, 3, 4, 5, 17, 18) |
| `quest_done_test.dart` | 6 (items 8, 23) |
| `undo_test.dart` | 4 (item 22) |
| `today_card_test.dart` | 4 (items 14, 18) |
| `today_test.dart` | 5 (items 6, 12, 15) |
| `quest_personas_test.dart` | 6 (items 5, 6, 8, 15, 23) |

By item (existing tests that break or change): item 2 (about 20), item 15 (about 20), item 19 (about 8), item 8 (about 9).
