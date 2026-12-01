# PUMPLEX check results, round 1

Date: 30 Nov 2026. The owner did the check on the phone with screenmap/flow-check-plan.md (steps 1.1 to 3.5).
Status: notes only. Nothing here is built. Build an item only when the owner asks for it.

How to read this file:
- "Owner's words" is the note the owner wrote, copied as written.
- "Meaning" is my reading of it. Where I am not sure, the line starts with "Not sure".
- This file is newer than screenmap/flowchart.md and screenmap/flow-notes.md. Where they disagree, this file wins. The flowchart is NOT updated yet for C3, C4 and C5.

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
