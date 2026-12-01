# PUMPLEX check results, round 1

Date: 30 Nov 2026. The owner did the check on the phone with screenmap/flow-check-plan.md (steps 1.1 to 3.5).
Status: notes only. Nothing here is built. Build an item only when the owner asks for it.

How to read this file:
- "Owner's words" is the note the owner wrote, copied as written.
- "Meaning" is my reading of it. Where I am not sure, the line starts with "Not sure".
- This file is newer than screenmap/flowchart.md and screenmap/flow-notes.md. Where they disagree, this file wins. The flowchart is updated for this file (draft 2, 1 Dec 2026).

## 1. Raw results (as the owner pasted them)

```
1.1 PASS
1.2 PASS
1.3 PASS
1.4 PASS
1.5 PASS
1.6 PASS
1.7 PASS
1.8 PASS
1.9 PASS
1.10 FAIL
1.11 PASS
1.12 PASS
2.1 PASS
2.2 PASS
2.3 PASS
2.4 PASS
2.5 PASS
2.6 PASS
2.7 PASS
2.8 PASS
2.9 PASS
2.10 PASS
2.11 PASS
2.12 PASS
2.13 FAIL - chalk screen should open fresh, with no state kept
2.14 PASS
2.15 FAIL - it was added to today, the chalk returned to the main screen, it should have remained on the exercise seelction screen
2.16 PASS
2.17 PASS
2.18 PASS
2.19 PASS
2.20 FAIL - it found the move, it should have a cancel/back button that returns to edit plan with the unsaved modification, and a use this plan button with confirmation that it overwrites exising plan
2.21 FAIL - cancel shoudl return to edit plan with the unsaved modifications if they exist
2.22 FAIL - read it shoud say of the mov was found or not, like it does today
2.23 FAIL - read it should say no move found, like it does today
2.24 FAIL - read it should say no move found
2.25 PASS
2.26 FAIL - the workout whould not be started
3.1 PASS
3.2 NOTE - remove copy past day
3.3 FAIL - should open with that day expanded
3.4 FAIL - should open with that day expanded
3.5 PASS
```

Not checked yet: steps 3.6 to 6.16.

## 2. Work items for agents

Each item: the step, what the owner saw, what the owner wants, where to look in the code.

### C1. READY rows have no pencils (step 1.10)
- Result: FAIL, as expected. The change is not built.
- Wanted: the rows CLASS, GEAR, DIFFICULTY, AREA on READY have no pencil. The user changes a value with BACK.
- Same as item 1 of "NEW work for agents" in flowchart.md. Code: lib/views/setup.dart (`SummaryView`, `_SummaryRow`).

### C2. CHALK opens fresh (step 2.13)
- Step: in an open day of EDIT PLAN, tap ADD EXERCISE.
- Owner's words: "chalk screen should open fresh, with no state kept".
- Meaning: when CHALK opens, it has no words picked from the last time: no body part, no tool, no move. It shows the picker (VIBE SELECTION, GEAR RACK, MOVE SELECTION), not the results.
- NEW rule. It was not in the flowchart.
- Not sure: does this hold for each open of CHALK (from HOME, from a workout, from SWAP), or only from EDIT PLAN? I read it as each open. Ask the owner before the build.
- Code: lib/views/chalk.dart (`ChalkSheet`, the words in `store.chalk`), lib/store.dart (`setChalk`). Today DONE clears the words; a close with no DONE (back, swipe down) does not.

### C3. CHALK stays on the exercise selection after an add (step 2.15)
- Step: in CHALK (opened from a plan day), tap the add button on one card.
- Owner's words: "it was added to today, the chalk returned to the main screen, it should have remained on the exercise seelction screen".
- What the owner saw: after the add, CHALK went back to its first view (the picker).
- Wanted: after the add, CHALK stays on the exercise selection (the results list), on the same card. The user can add more or tap DONE.
- This changes the flowchart (D4): the flowchart says CHALK stays open, but it does not say on which view.
- Not sure: "it was added to today". CHALK was opened from a plan day, so the move must go into the day, not into Today. Step 2.16 passed (the move was in the day). So this can be only the owner's wording, or the button said ADD TO TODAY in a plan day. Check the button label and where the move went (`ChalkPick` in lib/views/chalk.dart, `_openChalk` in lib/views/plan_sheet.dart) before the build.

### C4. PASTE MY LIST: keep the preview, add CANCEL, confirm on USE THIS PLAN (steps 2.20 to 2.24)
- This CANCELS change R3 (READ IT fills EDIT PLAN directly, no preview, no USE THIS PLAN). Do not build R3.
- Owner's words:
  - 2.20: "it found the move, it should have a cancel/back button that returns to edit plan with the unsaved modification, and a use this plan button with confirmation that it overwrites exising plan"
  - 2.21: "cancel shoudl return to edit plan with the unsaved modifications if they exist"
  - 2.22: "read it shoud say of the mov was found or not, like it does today"
  - 2.23: "read it should say no move found, like it does today"
  - 2.24: "read it should say no move found"
- Wanted flow:
  ```
  EDIT PLAN -> [PASTE MY LIST] -> paste sheet
  paste sheet -> [READ IT] -> the sheet shows, per day, the moves found and the lines not found (as the app does now)
  paste sheet -> [READ IT], nothing found -> the sheet says that no move was found (as the app does now)
  paste sheet -> [USE THIS PLAN] -> confirm dialog "this overwrites the existing plan" -> yes -> EDIT PLAN with the pasted days
                                                                                     -> no  -> paste sheet
  paste sheet -> [CANCEL / BACK] -> EDIT PLAN, as it was, with the user's unsaved changes kept
  ```
- What stays as the app is now: READ IT, the found / not found preview, the USE THIS PLAN button.
- What is NEW: (1) a CANCEL or BACK button on the paste sheet; (2) a confirm dialog on USE THIS PLAN.
- Use the shared confirm dialog (`confirmRemove`, lib/pumplex.dart). Do not make a new dialog.
- Not sure: does the confirm show each time, or only when EDIT PLAN has days with moves? The owner said "overwrites existing plan", so I read: only when there is something to overwrite. Ask the owner.
- Not sure: the label, CANCEL or BACK. The owner wrote "cancel/back".
- Code: lib/views/plan_sheet.dart (`_PasteSheet`, `_paste`).

### C5. After LET'S GO the workout is not started (step 2.26)
- Step: on READY, tap LET'S GO!!!.
- Owner's words: "the workout whould not be started".
- What the owner saw: the app opened with a workout already started (moves in Today).
- Wanted: HOME with no workout started. The NEXT UP card shows with START WORKOUT. Today is empty.
- This agrees with the flowchart (READY -> LET'S GO!!! -> HOME, workout not started). The check plan marked the step EXISTS; that was wrong, the app does not do this now.
- Cause in the code, to verify: `_finishSetup` in lib/main.dart calls `_store.seedStarterToday(...)`, which puts starter moves in Today on the first setup (D98, D138). A Today with moves is the active workout.
- This changes D98 (and touches D138). It needs a new D-number from the owner.
- The owner made a plan by hand in this run (I HAVE MY OWN). Not sure if the same happens with BUILD ME ONE and with no plan choice; test all three.

### C6. Remove the COPY A PAST DAY card (step 3.2)
- Owner's words: "remove copy past day".
- Wanted: HOME has no COPY A PAST DAY card.
- This CANCELS change R2 (the card opens PAST SESSIONS and SESSION DETAIL with COPY TO TODAY). Do not build R2. Open point N4 is closed with it.
- Not sure: the LAST TIME "... AGAIN?" card (it shows only with no plan and also copies a past day). The owner did not name it. Leave it until the owner says.
- Code: lib/views/workout.dart (`_CopyDay`, `_copyKey`, the `past` list), lib/store.dart (`copyDay`, `pastDays`), the i18n keys `today.empty`, `today.emptyHint`, `today.copy*`.

### C7. EDIT PLAN from a HOME card opens with that day expanded (steps 3.3, 3.4)
- Result: FAIL, as expected. The change is not built.
- Owner's words: "should open with that day expanded".
- Wanted: the EDIT PLAN link on a NEXT UP card or an OR card opens EDIT PLAN with the day of that card expanded.
- Same as item 2 of "NEW work for agents" in flowchart.md. Code: lib/views/plan_sheet.dart (`PlanSheet`, `_lastOpenDay`), lib/views/workout.dart (the card's EDIT PLAN link).

## 3. Steps that passed

1.1 to 1.9, 1.11, 1.12, 2.1 to 2.12, 2.14, 2.16 to 2.19, 2.25, 3.1, 3.5. No work.

## 4. What this changes in the earlier plan

| Earlier item | Now |
|---|---|
| R2 (COPY A PAST DAY opens PAST SESSIONS) | Cancelled by C6. The card goes away. |
| R3 (READ IT fills EDIT PLAN, no preview) | Cancelled by C4. The preview and USE THIS PLAN stay. |
| N4 (where PAST SESSIONS opens for R2) | Closed. Not needed. |
| N5 (confirm before overwrite; nothing found) | Replaced by C4. |
| R1, R4, CANCEL in the workout, READY pencils, day expanded | No change. Still wanted. |
| New rules | C2 (CHALK opens fresh), C3 (CHALK stays on the selection after an add), C5 (no started workout after LET'S GO). |

## 5. Questions for the owner before the build

1. C2: CHALK opens fresh on each open, or only from EDIT PLAN?
2. C3: was the move added to Today, or to the plan day? (Step 2.16 passed, so the day had it.)
3. C4: the confirm on USE THIS PLAN shows each time, or only when the plan has moves? The button label: CANCEL or BACK?
4. C5: OK to change D98 (starter moves in Today on the first day)?
5. C6: does the LAST TIME "... AGAIN?" card stay?

## 6. Round 2, first part (1 Dec 2026)

The owner did these steps on the phone with version 2 of the check plan. The agent read the marks and notes from the open check page (http://localhost:8766/). The page was not changed. Only new or changed results are here; the other marks are the same as in round 1.

### 6.1 Raw results (the owner's words, as written)

```
2.16a FAIL - it should open on teh first page of chalkscreen without anything filtered
2.16b PASS
2.22 PASS
2.23 PASS
2.24 PASS
2.24a FAIL - it should do: A confirm dialog opens (same look as the REMOVE dialogs). It says that this overwrites the existing plan.
2.24b FAIL - it should do: The paste sheet shows. The plan is not changed.
2.24c PASS
3.6 FAIL - chelk screen should open without any filters selected
3.7 FAIL - it was added to today but chalk screen should stay on the exercise selection
3.8 PASS - done should go to the day that was no plan, but now showing the exercises i picked in chalk screen, wokout shouldnt be started
```

Not checked yet: steps 4.1 to 6.16.

### 6.2 What the results mean

- 2.16a and 3.6 (C2): CHALK must open fresh also after a close with no DONE, and also from HOME. This answers question 1 of section 5: CHALK opens fresh on each open, not only from EDIT PLAN. Not sure: the open from SWAP was not checked. I read "each open" to include it.
- 3.7 (C3): after ADD TO TODAY from HOME, CHALK must stay on the exercise selection. The same rule as for a plan day. Here "added to today" is correct, so question 2 of section 5 is most likely only wording in step 2.15.
- 2.22, 2.23, 2.24 PASS (C4): READ IT shows the moves found, the lines not found, and "no move found". The app does this now. It stays.
- 2.24a, 2.24b FAIL (C4): the confirm on USE THIS PLAN is not built. As expected. The owner's notes repeat the expected result of the step.
- 2.24c PASS (C4): USE THIS PLAN puts the pasted days in EDIT PLAN.

### C8. Moves added from HOME do not start the workout (step 3.8)

- This answers open point N6.
- Step: HOME, NO PLAN card, ADD EXERCISE, CHALK, ADD TO TODAY, DONE.
- Owner's words: "done should go to the day that was no plan, but now showing the exercises i picked in chalk screen, wokout shouldnt be started".
- Wanted: DONE goes back to HOME. The card that was the NO PLAN card now shows the exercises picked in CHALK. The workout is not started.
- NEW rule. It agrees with C5 (no started workout after LET'S GO!!!): a workout starts only when the user starts it.
- The owner marked the step PASS. The owner answered on 1 Dec 2026: "it returned to home but it wasnt doing all that i want from the notes". So the return to HOME exists. The rest of the note is not all there: the card with the picked exercises, and the workout not started. Which part is missing is not known yet; ask the owner what HOME showed.
- Not sure: the buttons of that card. I read: START WORKOUT, as on the other day cards. The owner did not say it. Ask the owner.
- This changes a key fact of the flowchart: "Today with moves = ACTIVE WORKOUT" is how the app works now. The owner wants: moves in Today do not start the workout.
- Code, to verify: lib/views/workout.dart (HOME and the workout are one screen; the NO PLAN card), lib/store.dart (Today, the "started" state).

## 7. Round 2, second part (1 Dec 2026)

Read from the open check page (http://localhost:8766/) without a change of the page. Steps 4.1 to 5.7. The page then showed PASS 55, FAIL 21, LEFT 25.

Rule from the owner (1 Dec 2026): "if a test is passed but with notes, add what is in the noited in the flowchart". A PASS with a note is also a wish. Put the note in the flowchart.

### 7.1 Raw results (the owner's words, as written)

```
4.1 PASS
4.2 PASS
4.3 FAIL - it shoudl say on the exercise card the last date i did the exercise and the weight reps and sets done
4.4 FAIL - next to finish workout i should have the cancel button visible at all times, when clicked i need confirmation for canceling the started workout, the workout exists the started stage
4.5 FAIL - when tap cancel need confirmation, same screen as for delete
4.6 PASS
4.7 PASS
4.8 FAIL - in an active workout the cancel and finish buttons should be visible, both buttons need confirmation
4.9 PASS
4.10 PASS
4.11 PASS
4.12 PASS
4.13 PASS
4.14 FAIL - last card has the add exercise button when clicked opens chalk screen
4.15 PASS
4.16 PASS
4.17 PASS
4.18 FAIL - if today differs ask if keep changes for next tome, if yes add the ercise to that plan day, if no, then no change, save as plan day when there was no plan day
4.19 PASS
5.1 PASS
5.2 PASS
5.3 PASS
5.4 PASS
5.5 FAIL - when exiting the exercise selection screen, the filters should be removed, when i reenter the exercise selection it should be with the new filters seelected from move or vibe
5.6 FAIL - after add to today it should remain in the exercise selection
5.7 PASS - it shows edit plan if add exercise was from the edit planscreen, or it should return me to home if the add exercise was pressed from there
```

Not checked yet: steps 5.8 to 6.16.

### C9. The move card shows the last day of the move (step 4.3)

- Owner's words: "it shoudl say on the exercise card the last date i did the exercise and the weight reps and sets done".
- Wanted: the card of a move shows the last date the user did the move, with the weight, the reps and the sets.
- The flowchart says the card has history lines (one line per past day, every set, max 5 days; D111, D116) and marks them EXISTS. The step failed.
- Not sure what failed: the lines did not show, or they show no date, or the move had no history on this phone. Ask the owner, then look at the card in the code.

### C10. CANCEL and WORKOUT DONE: always visible, both ask first (steps 4.4, 4.5, 4.8)

- This answers the CANCEL question (question 6 of HANDOFF.md). The agent's assumption was wrong.
- Owner's words: see 4.4, 4.5 and 4.8 above.
- Wanted:
  - In an active workout the CANCEL button and the finish button (WORKOUT DONE) are both visible at all times. CANCEL is next to WORKOUT DONE.
  - CANCEL opens a confirm dialog, "same screen as for delete": the shared confirm dialog (`confirmRemove`). Yes: the workout leaves the started state, HOME shows. No: the workout stays.
  - WORKOUT DONE also opens a confirm dialog first.
- Replaces: "CANCEL shows only at 0 sets and asks nothing" and "WORKOUT DONE shows after the first set".
- The owner answered on 1 Dec 2026 ("Yes, delete them"): after CANCEL and yes, the logged sets of this workout are deleted.
- Not sure: do the moves stay in Today (see C8), or is Today empty after CANCEL? Ask the owner.

### C11. The last card of the workout (step 4.14)

- Step: swipe to the last card, tap + CHALK. Expected: CHALK opens.
- Owner's words: "last card has the add exercise button when clicked opens chalk screen".
- Meaning: the last card has the ADD EXERCISE button, and it opens CHALK. The step named the button + CHALK; that was wrong for the last card.
- Not sure: why FAIL. Maybe the owner found no + CHALK button. Ask: is ADD EXERCISE on the last card enough, or is a + CHALK button wanted too?

### C12. The question after WORKOUT DONE (step 4.18)

- Owner's words: "if today differs ask if keep changes for next tome, if yes add the ercise to that plan day, if no, then no change, save as plan day when there was no plan day".
- Wanted: Today differs from the plan day: ask KEEP CHANGES FOR NEXT TIME?. Yes: the exercise is added to that plan day. No: no change. No plan day: ask SAVE AS A PLAN DAY?.
- This is the same as the flowchart (D3). The step failed.
- Not sure what failed: the sheet did not show, or KEEP did not change the plan day. Ask the owner.

### C13. The filters are cleared when the user leaves the exercise selection (step 5.5)

- Step: tap MOVE SELECTION, tap a move tile.
- Owner's words: "when exiting the exercise selection screen, the filters should be removed, when i reenter the exercise selection it should be with the new filters seelected from move or vibe".
- Wanted: when the user leaves the exercise selection (the results), the filters are removed. The next time the exercise selection opens, it has only the filters picked new, from MOVE SELECTION or VIBE SELECTION.
- NEW rule. It goes with C2 (CHALK opens fresh).
- Not sure: does FILTERS (back to the picker) also clear the words, or does it keep them so the user can change one? I read: it clears them. Ask the owner.

### Other results

- 5.6 FAIL: the same as C3 (after ADD TO TODAY, CHALK stays on the exercise selection).
- 5.7 PASS with a note: DONE in CHALK goes back to the opener: EDIT PLAN when ADD EXERCISE was pressed in EDIT PLAN, HOME when it was pressed on HOME. The flowchart has this (D0, D4). With C8: from HOME, the workout is not started.

## 8. Round 2, third part: the check is finished (1 Dec 2026)

The owner said the steps are finished. Read from the open check page without a change of the page. The page showed PASS 74, FAIL 26, LEFT 1 (step 3.2 has a note and no mark).

### 8.1 Raw results (the owner's words, as written)

```
5.8 PASS
5.9 PASS - back to exercise goes back to the exercise selection list; it does that today and it it what i want but the test wasnt specific about what chalk screen page
5.10 PASS
5.11 PASS - forge another should return to main chalk screen
5.12 PASS
5.13 FAIL - edit sheet for a forged move should look the sdame as an edit sheet for any other exercise, but the name should have an edit icon,if i clikc on the name the edit forge move screen appears
5.14 FAIL - taapping the name opens the edit forge move screen, melt should have a trahs icon too and confirmation if pressed and save saved the edits and returns to previous screen from which i came, same as back
5.15 FAIL - forge should not open
6.1 PASS
6.2 FAIL - there is no back button here, i tap the workout card for returning to workout and i want this behaviour to be kept
6.3 PASS
6.4 PASS
6.5 PASS
6.6 PASS
6.7 PASS
6.8 PASS
6.9 PASS
6.10 FAIL - here there is no back, if i weant to return to workout i click on the workout card and it maximisez, this is tha current behaviour and i want it kept
6.11 PASS
6.12 PASS - the described behaviour is currently present in the app
6.13 PASS
6.14 PASS
6.15 PASS
6.16 PASS
```

### C14. Edit a forged move: tap the name in the EDIT sheet (steps 5.13, 5.14, 5.15)

- This changes R1 and answers the label question: there is no extra button.
- Owner's words: see 5.13 and 5.14 above.
- Wanted:
  - The EDIT sheet of a forged move looks the same as the EDIT sheet of any other exercise.
  - For a forged move, the name has an edit icon. A tap on the name opens the edit forge move screen (FORGE, edit mode).
  - In FORGE (edit): SAVE saves the edits and returns to the screen the user came from. BACK returns to the same screen.
  - MELT has a trash icon and asks a confirm dialog.
  - The long press on the move name does not open FORGE (5.15: it still opens now).

### C15. PROFILE has no BACK button; the workout card returns (steps 6.2, 6.10)

- Owner's words: see 6.2 and 6.10 above.
- The flowchart and the check plan were wrong: PROFILE has no BACK button. The user taps the small workout card, and it grows back to the workout (or HOME).
- Wanted: keep this as it is. Do not add a BACK button.

### Other results

- 5.9 PASS with a note: BACK TO ADD EXERCISE in FORGE goes back to the exercise selection list of CHALK. The app does this now and the owner wants it.
- 5.11 PASS with a note: FORGE ANOTHER returns to the main CHALK screen (the picker).
- 6.12 PASS with a note: LOAD BACKUP already opens a confirm dialog with the same look as the REMOVE dialogs. So R4 is not a change that the owner sees. In the code it can still be a second function (`confirmReplaceBackup`); to merge it with `confirmRemove` is cleanup only.

## 9. The owner's answers to the open questions (1 Dec 2026)

The owner typed these in the answer page (screenmap/open-questions.html). The questions are in screenmap/open-questions.md. Words as written; "Meaning" is the agent's reading.

- Q1: "everytime"
  - Meaning: The confirm on USE THIS PLAN shows every time.
- Q2: "back button"
  - Meaning: The new button on the paste sheet is BACK.
- Q4: "keep it"
  - Meaning: The LAST TIME ... AGAIN? card stays.
- Q7: "it shouldnt touch the existing plan, it only affects the filters when adding new exercises (check if that is the current behaviour,if so keep it)"
  - Meaning: A class or difficulty change in PROFILE does not touch the plan. It only changes the filters in CHALK when the user adds exercises. Check that the app does this now; if yes, keep it.
- Q8: "doesnt not matter what it currently shown since i want to change the behaviour as stated in that note"
  - Meaning: Not needed. The owner wants the behaviour of his note on step 3.8.
- Q9: "it was started and i want it not started if it wanst started before adding the exercise"
  - Meaning: The app started the workout. Wanted: adding exercises from HOME does not start the workout, if it was not started before.
- Q10: "only start workout if the user wnated to add more exercises he could have done so when adding an exercise"
  - Meaning: The HOME card with the picked exercises has only START WORKOUT. No ADD EXERCISE on it.
- Q11: "it showed nothing but i want it to show what i wrote in that note"
  - Meaning: The card showed nothing about past workouts. Wanted: the last date of the exercise with weight, reps and sets.
- Q12: "option A"
  - Meaning: A: after CANCEL, HOME shows the same day card as before the start, with its exercises and START WORKOUT.
- Q13: "option A"
  - Meaning: A: the XP of the deleted sets is removed too.
- Q14: "option A"
  - Meaning: A: nothing is wrong in the app. The step text was wrong. ADD EXERCISE on the last card is what the owner wants.
- Q15: "the question showed keep changes for next time on nope it didnt add them on keep it did"
  - Meaning: The question showed. NOPE did not add the exercise, KEEP did. So the app does what the owner wants. No work.
- Q16: "option A"
  - Meaning: A: FILTERS removes all picked filters. Nothing is selected on the first CHALK screen.

What this changes:

- C4: the confirm shows every time; the button is BACK.
- C6: the LAST TIME ... AGAIN? card stays. Only COPY A PAST DAY goes.
- C8: confirmed. The app starts the workout now; it must not. The card has only START WORKOUT.
- C9: the card showed nothing. The cause is still to find in the code (no history for that move, or a bug).
- C10: after CANCEL, HOME shows the same day card as before the start; the XP of the deleted sets is removed.
- C11: closed. No change in the app.
- C12: closed. The app does what the owner wants.
- C13: FILTERS removes all picked filters.
- The profile: a class or difficulty change does not touch the plan. Verify it in the code, then keep it.

## 10. The owner's answers to Q17 to Q20 (1 Dec 2026)

Read from the answer page (screenmap/open-questions.html) without a change of the page. Words as written; "Meaning" is the agent's reading.

- Q17 (the FREE WORKOUT card with the tag NO PLAN shows when a plan exists): "no plan card means starting an workout outside of the existing plan- it means i want to do a workout today whihc is not in the plan and i will chose the exercises"
  - Meaning: the card is right as it is. It also shows when a plan exists. NO PLAN means: a workout of today that is outside the plan, and the user picks the exercises. No change.
- Q18 (START WORKOUT on a day that was already finished today): "option a, it doesnt matter if i do multiple workouts in a day, when i finish a workout, then it becomes a past session"
  - Meaning: START WORKOUT always starts a new workout with no sets. A finished workout is a past session, also on the same day. More than one workout in a day is fine. Now the app opens the cards with the earlier sets of today: this is a change to build (C16).
- Q19 (which sets CANCEL deletes): "option a, start workout start a workout session, cancel deletes only the logged sets in that session"
  - Meaning: START WORKOUT starts a workout session. CANCEL deletes only the sets logged in that session. It adds to C10.
- Q20 (the label of the end button): "option a"
  - Meaning: the button says FINISH. WORKOUT DONE with a check is only the tag on HOME after a finished workout.

### C16. A workout is a session: START WORKOUT starts a new one, FINISH closes it (Q18, Q19)

- NEW rule, from the answers to Q18 and Q19.
- Wanted: START WORKOUT starts a new workout session with no sets on the cards. FINISH makes it a past session. A second workout on the same day is a second past session. CANCEL deletes only the sets of the open session.
- Now (seen on the phone, 1 Dec 2026): after a finished workout, START WORKOUT on the same day opens the cards with the sets of the finished workout on them.
- This touches the rule in the app docs that a session is one calendar day (docs/app-flow.md: "A later calendar day starts a new session"). It needs a new D-number at the build.
- It goes with C5, C8 and C10: all four need a clear "workout started / not started" state.

## 11. The owner's answers to Q21 to Q30 (1 Dec 2026)

Read from the answer page without a change of the page. Words as written; "Meaning" is the agent's reading.

- Q21: "option a"
  - Meaning: After CANCEL the level goes back down too, when the removed XP takes the user below the level.
- Q22: "option a"
  - Meaning: After CANCEL of a workout that was started from the card with the picked exercises, HOME shows that same card with the exercises and START WORKOUT.
- Q23: "after creating character you either build your won plan or tap build me one, can you reach the workout home screen without having a plan from character creation?clicking let's go without any of the 2 options selected should announce you that you need to pick build one or i have my own"
  - Meaning: The setup must end with a plan choice. LET'S GO!!! with no choice made does not go on: it tells the user to pick BUILD ME ONE or I HAVE MY OWN. Answer to his question: yes, today the app lets LET'S GO!!! through with no choice and builds a starter plan by itself.
- Q24: "optioon a"
  - Meaning: No extra button on the NEW ITEM! card.
- Q25: "option b"
  - Meaning: CHALK opened from the swap icon opens with the body part, tool or move of the exercise that is swapped. This is the one exception to "CHALK opens with nothing picked".
- Q26: "new item card should dissapear on its own after 3 seconds and then return on the previous screen"
  - Meaning: The NEW ITEM! card closes by itself after 3 seconds and the app returns to the previous screen. Not sure: which screen is the previous one, and if FORGE ANOTHER stays (new questions Q31, Q32).
- Q27: "option a"
  - Meaning: From a plan day the NEW ITEM! card says ADDED TO THE DAY (or the name of the day), not ADDED TO TODAY.
- Q28: "option a"
  - Meaning: After LOAD BACKUP the workout shows only what the backup has. The cards from before the load are removed.
- Q29: "the undo chip remains should remain visible next to the set, when clicked it undoes the set; the level up card dissapears on itwn own (current behaviour and we keep it); after clicking finish and confirm the workout screen goes in the state of workout not started, so there is no workout done label; forge it button remains how it is"
  - Meaning: UNDO: the chip stays visible next to the set (now it goes away after 5 seconds); a tap undoes the set. LEVEL UP: no change. After FINISH and the confirm, HOME is in the state "workout not started"; the WORKOUT DONE tag is removed. FORGE IT when nothing matches: no change. Not sure: one UNDO for the newest set, or one for each set (new question Q33).
- Q30: "yes"
  - Meaning: The owner accepts the extra taps.

New work from these answers:

- C17 (Q23): LET'S GO!!! needs a plan choice.
- C18 (Q25): CHALK from the swap icon opens with the words of the swapped exercise.
- C19 (Q26): the NEW ITEM! card closes by itself after 3 seconds.
- C20 (Q27): the NEW ITEM! card says ADDED TO THE DAY from a plan day.
- C21 (Q28): LOAD BACKUP removes the cards from before the load.
- C22 (Q29): the UNDO chip stays visible.
- C23 (Q29): no WORKOUT DONE tag on HOME; after FINISH the screen is "workout not started".
- Adds to C10: the level goes back after CANCEL (Q21). Adds to C8: after CANCEL, HOME shows the card with the picked exercises (Q22).

## 12. The owner's answers to Q31 to Q34 (1 Dec 2026)

Read from the answer page without a change of the page. Words as written; "Meaning" is the agent's reading.

- Q31: "option c"
  - Meaning: After the NEW ITEM! card closes, the app shows the first CHALK screen.
- Q32: "option a"
  - Meaning: FORGE ANOTHER is removed. The NEW ITEM! card has no button.
- Q33: "option a"
  - Meaning: One UNDO chip. It undoes the newest set only.
- Q34: "option a"
  - Meaning: I HAVE MY OWN with no exercise counts as a plan choice. LET'S GO!!! goes to HOME, and HOME shows the NO PLAN card.

What this changes: the old wish for FORGE ANOTHER (step 5.11) is replaced. The card closes by itself and the first CHALK screen shows; the button goes away.

## 13. The owner's answers to Q35 to Q37 (1 Dec 2026)

Read from the answer page without a change of the page. Words as written; "Meaning" is the agent's reading.

- Q35: "option a"
  - Meaning: FINISH with no sets saves nothing. HOME shows, like after CANCEL. No WORKOUT COMPLETE! card.
- Q36: "option a"
  - Meaning: PAST SESSIONS shows two rows for two workouts on one day, one for each workout.
- Q37: "option b, the calendaristic date does not influence a workout session, the workout starts when the user tap start and the workout finishes when user taps cancel/finish and cofirms"
  - Meaning: A workout left open stays open on the next day, with its sets. The calendar date has no effect on a workout session. A session starts with START WORKOUT and ends only with FINISH or CANCEL and the confirm. This changes what the app does today.

What this changes: Q35 and Q36 confirm the defaults of the workout state model. Q37 changes one: a session never ends by the date.

## 14. The owner's answer to Q38 (1 Dec 2026)

Read from the answer page without a change of the page.

- Q38: "option a"
  - Meaning: a workout that runs over midnight shows in PAST SESSIONS under the day it was started.

All questions Q1 to Q38 are answered. No question is open.

## 15. The owner's answer to Q39 (1 Dec 2026)

Read from the answer page without a change of the page.

- Q39: "option b"
  - Meaning: the XP bonuses count by the workout, not by the day. Each workout gets its own +50 XP for its first set, and its own count to set 11 of one exercise. This changes docs/rules.md.

All questions Q1 to Q39 are answered. No question is open.

## 16. The owner's answers to Q40 to Q43 (1 Dec 2026)

Read from the answer page without a change of the page. The four points came from the data design (docs/data-schema.md, section 7.9).

- Q40: "option a"
  - Meaning: PAST SESSIONS shows only finished workouts. The workout that is running shows after FINISH.
- Q41: "option a"
  - Meaning: the LEVEL UP card shows each time the user reaches the level, also again after a CANCEL.
- Q42: "option a"
  - Meaning: the LAST TIME card at the start of the app shows the newest workout finished before today. One card.
- Q43: "option b"
  - Meaning: on the day of the update, with one workout finished and a second one running, the second workout stays open with all the sets of that day in it. This changes the first default of the design.

All questions Q1 to Q43 are answered. No question is open.

## 17. The owner's answers to Q44 to Q51 (1 Dec 2026, after the build)

Read from the answer page without a change of the page. The eight questions were the choices the build agents made on their own.

- Q44: "A"
  - Meaning: The texts of the FINISH and CANCEL confirm dialogs stay as built.
- Q45: "UNDO ON ALL CARDS, IT UNDOS THE LAST SET ON THAT CARD"
  - Meaning: The UNDO chip shows on every exercise card that has a set. A tap undoes the last set of THAT card, not the newest set of the workout. This replaces the answer to Q33.
- Q46: "a"
  - Meaning: LAST TIME ... AGAIN? also offers a workout finished today. As built.
- Q47: "A"
  - Meaning: BACK TO ADD EXERCISE in FORGE returns to the same exercise list with the picked filters. As built.
- Q48: "A"
  - Meaning: After a swap that goes through FORGE, the first CHALK screen has nothing picked. As built.
- Q49: "B"
  - Meaning: Opening I HAVE MY OWN is enough to count as a plan choice, also when it is closed with no DONE and no change. This changes what was built.
- Q50: "A"
  - Meaning: The card with the picked exercises keeps the tag NO PLAN and the title FREE WORKOUT. As built.
- Q51: "B"
  - Meaning: MELT stays as it is: the empty place in the plan day is not cleaned. No fix.

What this changes in the build (branch `flow-build`):

- Item 22 (D155): one UNDO chip on each card with sets; it undoes the last set of that card. The first build had one chip for the newest set of the workout.
- Item 17 (D147): opening I HAVE MY OWN counts as the plan choice. The first build counted it only after DONE or a change.
- Bug B1 (MELT and the plan day): the owner does not want a fix.
