# PUMPLEX flow check plan

Date: 1 Dec 2026 (version 3). Source: screenmap/flowchart.md draft 14 and screenmap/check-results.md (later owner answers win).

## How to use

- Do the parts in order. Each step is one action and one expected result. Mark each step as pass or fail.
- NEW steps fail until the change is built. EXISTS steps must pass on the app now.
- Version 3 has the results of the finished check of version 2 (check-results.md). Steps 4.1 to 6.16 of version 2 are all marked.
- CHECK AGAIN: the expected result of the step changed after your check. The old mark does not fit. Do the step again.
- A step with a letter (for example 4.5a) is new. It follows the step with the same number. The old step numbers did not change.
- REMOVED: the step is not used any more. Skip it. Its number stays, so your old marks stay on the right steps.
- DATA CHANGE: the step changes the data on the phone (a real FINISH, LOAD BACKUP, DELETE CHARACTER, the phone clock). Use SAVE BACKUP first.
- No open points are left. Every expected result is the owner's answer.

## Before you start

- Part 1 needs a fresh install, or DELETE CHARACTER (profile, BODY tab). This deletes all data. Use SAVE BACKUP first.
- Parts 3 to 6 log real sets on the phone. They go into your history.
- Part 4 finishes two real workouts and cancels two. A cancel deletes the sets of that workout.
- Some steps need a past session. If you have none, do Part 4 first and come back.
- Step 4.19k needs the next day. You can set the phone clock one day forward and put it back after.

## Part 1. Setup

| # | Do this | Expected result | Tag | Pass? |
|---|---|---|---|---|
| 1.1 | Open the app. | CHARACTER shows (STEP 1 OF 4). | EXISTS | [ ] |
| 1.2 | Tap NEXT: CLASS. | CLASS shows (STEP 2 OF 4). | EXISTS | [ ] |
| 1.3 | Tap BACK. | CHARACTER shows. | EXISTS | [ ] |
| 1.4 | Tap NEXT: CLASS. | CLASS shows. | EXISTS | [ ] |
| 1.5 | Tap NEXT: STARTING AREA. | AREA shows (STEP 3 OF 4). | EXISTS | [ ] |
| 1.6 | Tap BACK. | CLASS shows. | EXISTS | [ ] |
| 1.7 | Tap NEXT: STARTING AREA. | AREA shows. | EXISTS | [ ] |
| 1.8 | Tap NEXT: READY?. | READY shows (STEP 4 OF 4). | EXISTS | [ ] |
| 1.9 | Look at the rows. | Rows CLASS, GEAR, DIFFICULTY, AREA show. | EXISTS | [ ] |
| 1.10 | Look at the same rows. | No row has a pencil. | NEW | [ ] |
| 1.11 | Tap BACK. | AREA shows. | EXISTS | [ ] |
| 1.12 | Tap NEXT: READY?. | READY shows again. | EXISTS | [ ] |
| 1.12a | Do not tap BUILD ME ONE or I HAVE MY OWN. Tap LET'S GO!!!. | The setup does not go on. A message asks you to pick BUILD ME ONE or I HAVE MY OWN. READY stays. | NEW | [ ] |

## Part 2. READY and EDIT PLAN

| # | Do this | Expected result | Tag | Pass? |
|---|---|---|---|---|
| 2.1 | On READY, tap BUILD ME ONE. | EDIT PLAN opens (title YOUR PLAN) with days that have exercises. | EXISTS | [ ] |
| 2.2 | Tap DONE. | READY shows. | EXISTS | [ ] |
| 2.3 | Tap I HAVE MY OWN. | EDIT PLAN opens with day 1 only. Day 1 is open and has no exercises. | EXISTS | [ ] |
| 2.4 | Tap + ADD DAY. | A new day shows, open. | EXISTS | [ ] |
| 2.5 | Tap the check on the open day. | The day collapses. | EXISTS | [ ] |
| 2.6 | Tap the collapsed day row. | The day expands. | EXISTS | [ ] |
| 2.7 | Collapse the day. Tap its pencil. | The day expands. | EXISTS | [ ] |
| 2.8 | Tap the arrow down on day 1. | Day 1 moves down. | EXISTS | [ ] |
| 2.9 | Tap the arrow up on the same day. | The day moves up. | EXISTS | [ ] |
| 2.10 | Tap the trash on the second day. | The REMOVE THIS DAY? dialog opens. | EXISTS | [ ] |
| 2.11 | Tap KEEP. | The dialog closes. The day stays. | EXISTS | [ ] |
| 2.12 | Tap the trash again. Tap REMOVE. | The second day goes. | EXISTS | [ ] |
| 2.13 | In the open day, tap ADD EXERCISE. | CHALK opens (title ADD EXERCISE) on the picker. No body part, no tool and no move is picked. | NEW | [ ] |
| 2.14 | Tap a tool in the GEAR RACK. | The exercise selection opens. | EXISTS | [ ] |
| 2.15 | Tap ADD TO DAY on one card. | The card shows IN THE DAY. CHALK stays on the exercise selection, on the same card. | NEW | [ ] |
| 2.16 | Tap DONE. | EDIT PLAN shows. The move is in the day. | EXISTS | [ ] |
| 2.16a | Tap ADD EXERCISE. Tap a tool. Swipe the sheet down to close it (no DONE). Tap ADD EXERCISE again. | CHALK opens on the picker. Nothing is picked. | NEW | [ ] |
| 2.16b | Tap DONE. | EDIT PLAN shows. | EXISTS | [ ] |
| 2.17 | Tap the pencil of the move. | The EDIT EXERCISE sheet opens. | EXISTS | [ ] |
| 2.18 | Tap DONE on the sheet. | The sheet closes. | EXISTS | [ ] |
| 2.19 | Tap PASTE MY LIST. | The paste sheet opens. | EXISTS | [ ] |
| 2.20 | Type two lines: a day name, then a known move with 3x8. Tap READ IT. | The sheet shows the day and the move found. USE THIS PLAN shows. A BACK button shows. | NEW | [ ] again |
| 2.21 | Tap BACK. | EDIT PLAN shows as it was. Your unsaved changes are kept. | NEW | [ ] again |
| 2.22 | Tap PASTE MY LIST. Type the same two lines. Tap READ IT. | The sheet shows the day and the move found. | EXISTS | [ ] |
| 2.23 | Add one unknown line to the text. Tap READ IT. | The sheet shows the move found and the line not found. | EXISTS | [ ] |
| 2.24 | Replace the text with random text. Tap READ IT. | The sheet stays open. It says that no move was found. | EXISTS | [ ] |
| 2.24a | Type the two lines of 2.20 again. Tap READ IT. Tap USE THIS PLAN. | A confirm dialog opens (same look as the REMOVE dialogs). It says that this overwrites the existing plan. | NEW | [ ] |
| 2.24b | Cancel the dialog. | The paste sheet shows. The plan is not changed. | NEW | [ ] |
| 2.24c | Tap USE THIS PLAN again. Confirm. | EDIT PLAN shows the pasted days. | NEW | [ ] |
| 2.24d | Tap PASTE MY LIST. Type the same two lines. Tap READ IT. Tap USE THIS PLAN. | The confirm dialog opens again. It asks every time, also when the plan is the same. | NEW | [ ] |
| 2.24e | Cancel the dialog. Tap BACK. | EDIT PLAN shows with the pasted days. | NEW | [ ] |
| 2.25 | If the paste sheet is open, close it. Tap DONE. | READY shows. | EXISTS | [ ] |
| 2.26 | Tap LET'S GO!!!. | HOME shows. The workout is not started. The NEXT UP card shows START WORKOUT. | NEW | [ ] |
| 2.26a | Look at HOME. | There are no moves in Today. FINISH and CANCEL do not show. | NEW | [ ] |

## Part 3. HOME

| # | Do this | Expected result | Tag | Pass? |
|---|---|---|---|---|
| 3.1 | Look at HOME. | WHAT'S TODAY?, NEXT UP, day name, move list, START WORKOUT, EDIT PLAN, XP bar, page dots. | EXISTS | [ ] |
| 3.2 | Swipe left. | The other plan days show (OR cards). There is no COPY A PAST DAY card. | NEW | [ ] |
| 3.3 | On the NEXT UP card, tap EDIT PLAN. | EDIT PLAN opens with the day of this card expanded. | NEW | [ ] |
| 3.4 | Tap DONE. Swipe to an OR card. Tap EDIT PLAN. | EDIT PLAN opens with the day of this OR card expanded. | NEW | [ ] |
| 3.5 | Tap DONE. | HOME shows. | EXISTS | [ ] |
| 3.6 | Swipe to the NO PLAN card (it shows also when you have a plan; with no plan it is the first card). Tap ADD EXERCISE. | CHALK opens on the picker. Nothing is picked. | NEW | [ ] |
| 3.7 | Tap a tool. Tap ADD TO TODAY on one card. | The card shows IN TODAY. CHALK stays on the exercise selection, on the same card. | NEW | [ ] |
| 3.8 | Tap DONE. | HOME shows. The card that was the NO PLAN card shows the exercises you picked. The workout is not started. | NEW | [ ] |
| 3.8a | Look at that card. | It has only START WORKOUT. It has no ADD EXERCISE. | NEW | [ ] |
| 3.8b | Tap START WORKOUT on that card. | ACTIVE WORKOUT opens with the exercises you picked. No set is logged. | NEW | [ ] |
| 3.8c | Tap CANCEL. Confirm. | HOME shows the same card with the exercises you picked and START WORKOUT. The workout is not started. | NEW | [ ] |

## Part 4. ACTIVE WORKOUT

| # | Do this | Expected result | Tag | Pass? |
|---|---|---|---|---|
| 4.1 | On HOME, tap START WORKOUT. | ACTIVE WORKOUT opens on the first move. | EXISTS | [ ] |
| 4.2 | Look at the card. | Scene, name, pencil, trash, star, tags, SET panel, day tag, page dots. | EXISTS | [ ] |
| 4.3 | Open a card of a move you did before. | The card shows the last day you did this move: the date, then the weight, the reps and the sets of that day. Older days show below it, newest first, 5 days max. | NEW | [ ] again |
| 4.4 | With 0 sets logged, look at the buttons. | FINISH and CANCEL both show, next to each other. WORKOUT DONE does not show. | NEW | [ ] again |
| 4.5 | Tap CANCEL. | A confirm dialog opens (same look as the REMOVE dialogs). It asks to cancel the started workout. | NEW | [ ] again |
| 4.5a | Tap the button that keeps the workout. | The dialog closes. The workout stays open. | NEW | [ ] |
| 4.5b | Tap CANCEL again. Confirm. | HOME shows the same day card as before the start, with START WORKOUT. The workout is not started. | NEW | [ ] |
| 4.6 | Tap START WORKOUT. | ACTIVE WORKOUT opens. | EXISTS | [ ] |
| 4.7 | Tap the object in the scene. | +1 set. XP shows. An UNDO chip shows next to the set. | EXISTS | [ ] |
| 4.7a | Wait 10 seconds. Do not tap. | The UNDO chip is still there. | NEW | [ ] |
| 4.7b | Tap the object in the scene again. | 2 SETS. There is one UNDO chip. | EXISTS | [ ] |
| 4.7c | Tap UNDO. | The newest set goes. The count shows 1 SET. The XP goes back by the XP of that set. | EXISTS | [ ] |
| 4.8 | Look at the buttons. | FINISH and CANCEL both show. WORKOUT DONE does not show. | NEW | [ ] again |
| 4.9 | Tap the pencil of the move. | The EDIT EXERCISE sheet opens. | EXISTS | [ ] |
| 4.10 | Tap DONE. | The sheet closes. | EXISTS | [ ] |
| 4.11 | Tap the star. Tap it again. | Favorite turns on, then off. | EXISTS | [ ] |
| 4.12 | Tap the trash. | The REMOVE? dialog opens. | EXISTS | [ ] |
| 4.13 | Tap KEEP. | The move stays. | EXISTS | [ ] |
| 4.14 | Swipe to the last card. Tap ADD EXERCISE. | CHALK opens on the picker. Nothing is picked. | NEW | [ ] again |
| 4.15 | Tap DONE. | The workout shows again. | EXISTS | [ ] |
| 4.15a | Look at the last card (ADD EXERCISE). | FINISH and CANCEL show on the ADD EXERCISE card too. | NEW | [ ] |
| 4.16 | DATA CHANGE. Tap FINISH. | A confirm dialog opens (same look as the REMOVE dialogs). It asks to finish the workout. | NEW | [ ] again |
| 4.16a | Tap the button that keeps the workout. | The dialog closes. The workout stays open. | NEW | [ ] |
| 4.16b | DATA CHANGE. Tap FINISH again. Confirm. | The WORKOUT COMPLETE! card shows sets and XP. | EXISTS | [ ] |
| 4.17 | Wait. Do not tap. | The card closes by itself (about 3 seconds). | EXISTS | [ ] |
| 4.18 | Look at the sheet. | KEEP CHANGES FOR NEXT TIME? shows if Today differs from the plan day. SAVE AS A PLAN DAY? shows if there was no plan day. | EXISTS | [ ] |
| 4.19 | Tap KEEP, SAVE AS, or NOPE. | HOME shows. The workout is not started. | EXISTS | [ ] |
| 4.19a | Look at HOME. | There is no WORKOUT DONE tag. FINISH and CANCEL do not show. | NEW | [ ] |
| 4.19b | On the same day, tap START WORKOUT. | ACTIVE WORKOUT opens. The cards have 0 sets. The sets of the finished workout are not on them. | NEW | [ ] |
| 4.19c | Look at the XP bar. Remember the XP and the level. | The XP bar shows the XP and the level. | EXISTS | [ ] |
| 4.19d | Tap the object in the scene once. | +1 set. The XP goes up by the set XP plus 50 XP. This is the bonus for the first set of this workout. | NEW | [ ] |
| 4.19e | Tap the object in the scene again. | +1 set. The XP goes up by 50 XP less than in 4.19d. There is no bonus. (A CRITICAL! set gives more.) | EXISTS | [ ] |
| 4.19f | DATA CHANGE. Tap CANCEL. Confirm. | HOME shows the same day card as before the start, with START WORKOUT. The XP and the level are the ones of 4.19c. The 2 sets are gone. The sets of the finished workout stay. | NEW | [ ] |
| 4.19g | OPTIONAL. Only if the XP bar is close to the next level. Start a workout. Tap the object until the LEVEL UP card shows. Tap CANCEL. Confirm. | The level goes back to the level before the start. If the XP bar is not close, skip this step and write SKIP in Notes. | NEW | [ ] |
| 4.19h | Tap START WORKOUT. Do not log a set. | ACTIVE WORKOUT opens with 0 sets. | NEW | [ ] |
| 4.19i | Tap FINISH. Confirm. | No WORKOUT COMPLETE! card shows. Nothing is saved. HOME shows. | NEW | [ ] |
| 4.19j | DATA CHANGE. Tap START WORKOUT. Tap the object once. Tap FINISH. Confirm. | The WORKOUT COMPLETE! card shows 1 set. The XP goes up by the set XP plus 50 XP (a second workout the same day). HOME shows. This is a second finished workout today. | NEW | [ ] |
| 4.19k | DATA CHANGE. OPTIONAL. Tap START WORKOUT. Tap the object once. Close the app. Set the phone clock one day forward. Open the app. | The same workout shows, with its set. FINISH and CANCEL show. No new workout was started. Put the clock back after the check. | NEW | [ ] |
| 4.19l | DATA CHANGE. OPTIONAL. Tap FINISH. Confirm. Then open PAST SESSIONS. | The workout is listed under the day you started it, not under the next day. | NEW | [ ] |

## Part 5. CHALK and FORGE

Open CHALK from EDIT PLAN (ADD EXERCISE), from the NO PLAN card on HOME (ADD EXERCISE), or from ADD EXERCISE on the last card of a workout.

| # | Do this | Expected result | Tag | Pass? |
|---|---|---|---|---|
| 5.1 | Look at CHALK. | VIBE SELECTION, GEAR RACK, MOVE SELECTION, DONE show. | EXISTS | [ ] |
| 5.2 | Tap a body part in VIBE SELECTION. | The body-part filter changes. The exercise selection does not open. | EXISTS | [ ] |
| 5.3 | Tap a tool in the GEAR RACK. | The exercise selection opens. | EXISTS | [ ] |
| 5.4 | Tap FILTERS. | CHALK shows the picker. No body part, no tool and no move is picked. | NEW | [ ] again |
| 5.5 | Tap MOVE SELECTION. Tap a move tile. | Move tiles show. The tile opens the exercise selection. Only the move word is picked. The tool from 5.3 is gone. | NEW | [ ] again |
| 5.6 | Tap ADD TO TODAY (or ADD TO DAY) on one card. | The card shows IN TODAY (or IN THE DAY). CHALK stays on the exercise selection, on the same card. | NEW | [ ] |
| 5.7 | Tap DONE. | The opener shows (EDIT PLAN or HOME). | EXISTS | [ ] |
| 5.7a | Tap ADD EXERCISE again. | CHALK opens on the picker. Nothing is picked. | NEW | [ ] |
| 5.8 | Open CHALK. Scroll to the end of the list. Tap FORGE IT. | The FORGE sheet opens. It has BACK TO ADD EXERCISE and FORGE IT. | EXISTS | [ ] |
| 5.9 | Tap BACK TO ADD EXERCISE. | CHALK shows the exercise selection list. | EXISTS | [ ] |
| 5.10 | Tap FORGE IT. Pick a MOVE word. Tap FORGE IT. | The ANVIL reveal plays. The NEW ITEM! card shows. | EXISTS | [ ] |
| 5.10a | Look at the NEW ITEM! card. Do not tap. | The card has no button. FORGE ANOTHER is not there. | NEW | [ ] |
| 5.10b | Look at the text on the card. | The card says ADDED TO TODAY (CHALK was opened from HOME or a workout). | EXISTS | [ ] |
| 5.10c | Wait 3 seconds. Do not tap. | The card closes by itself. The first CHALK screen shows (the picker, nothing picked). The new move is in Today. | NEW | [ ] |
| 5.11 | REMOVED: the FORGE ANOTHER button is removed (see 5.10a and 5.10c). | | EXISTS | [ ] |
| 5.12 | Forge again. Tap the NEW ITEM! card before 3 seconds pass. | The card closes. The first CHALK screen shows (the picker, nothing picked). | NEW | [ ] again |
| 5.12a | Open EDIT PLAN. Open a day. Tap ADD EXERCISE. | CHALK opens on the picker. | EXISTS | [ ] |
| 5.12b | Pick words that give no exercise (for example PLANK, LEGS and KETTLEBELL). Tap FORGE IT above DONE. | The FORGE sheet opens with the words in the boxes. | EXISTS | [ ] |
| 5.12c | Tap FORGE IT. | The ANVIL reveal plays. The NEW ITEM! card says ADDED TO THE DAY (or the name of the day). It does not say ADDED TO TODAY. | NEW | [ ] |
| 5.12d | Wait 3 seconds. Do not tap. | The card closes. The first CHALK screen shows. The new move is in the day. | NEW | [ ] |
| 5.13 | Open the EDIT sheet of a forged move (workout card or plan-day move). | The sheet looks the same as for any other exercise. The name has an edit icon. | NEW | [ ] |
| 5.14 | Tap the name. Change the nickname. Tap SAVE. | FORGE (edit) opens. MELT has a trash icon. SAVE saves and returns to the EDIT sheet. | NEW | [ ] |
| 5.14a | Tap the name again. Tap BACK. | The EDIT sheet shows again. Nothing changed. | NEW | [ ] |
| 5.14b | Tap the name again. Tap MELT. | A confirm dialog opens (MELT THIS MOVE?). | EXISTS | [ ] |
| 5.14c | Tap KEEP. | The dialog closes. The move is not deleted. | EXISTS | [ ] |
| 5.15 | Long press the forged move name on a workout card. | FORGE does not open. | NEW | [ ] |
| 5.15a | Open EDIT PLAN. Open a day with a move. Tap the pencil of the move. | The EDIT sheet opens. | EXISTS | [ ] |
| 5.15b | Tap the swap icon at the top right. | CHALK opens with the words of this move already picked (its body part, tool or move). | NEW | [ ] |
| 5.15c | Tap DONE. | CHALK and the EDIT sheet close. EDIT PLAN shows as before. | EXISTS | [ ] |
| 5.15d | Tap ADD EXERCISE in the day. | CHALK opens on the picker. Nothing is picked. The words of the swap are gone. | NEW | [ ] |
| 5.15e | Tap DONE. | EDIT PLAN shows. | EXISTS | [ ] |

## Part 6. PROFILE

| # | Do this | Expected result | Tag | Pass? |
|---|---|---|---|---|
| 6.1 | On HOME, tap the lifter. | PROFILE opens. | EXISTS | [ ] |
| 6.2 | Tap the small workout card. | HOME (or the workout) shows. PROFILE has no BACK button; the small workout card returns. | EXISTS | [ ] again |
| 6.3 | Tap the XP bar. | PROFILE opens. | EXISTS | [ ] |
| 6.4 | Tap the tabs BODY, CLASS, AREA. | Each tab shows its setup screen. No BACK or NEXT. | EXISTS | [ ] |
| 6.5 | On CLASS, pick another class. Leave PROFILE. Open it again. | The new class is saved. | EXISTS | [ ] |
| 6.6 | Tap a session tile. | PAST SESSIONS opens, newest first. | EXISTS | [ ] |
| 6.6a | Look at the rows of today. | Today has one row for each finished workout (two rows after 4.16b and 4.19j). Each row shows its own sets and XP. | NEW | [ ] |
| 6.7 | Tap a day. | SESSION DETAIL opens. | EXISTS | [ ] |
| 6.8 | Tap BACK. | PAST SESSIONS shows. | EXISTS | [ ] |
| 6.9 | Tap BACK. | The profile editor shows. | EXISTS | [ ] |
| 6.10 | Tap the small workout card. | HOME (or the workout) shows. There is no BACK button; the small workout card returns. | EXISTS | [ ] again |
| 6.11 | Open PROFILE. Tap SAVE BACKUP. | The phone shows "Save as". Save the file. BACKUP SAVED. shows. | EXISTS | [ ] |
| 6.11a | Tap the small workout card. On HOME, add one exercise: NO PLAN card, ADD EXERCISE, a tool, ADD TO TODAY, DONE. | HOME shows the card with the exercise you picked. It is not in the backup file. | EXISTS | [ ] |
| 6.11b | Tap the lifter. | PROFILE opens. | EXISTS | [ ] |
| 6.12 | Tap LOAD BACKUP. Pick the file. | A confirm dialog opens (same look as the REMOVE dialogs). | EXISTS | [ ] |
| 6.13 | Cancel the dialog. | The data stays. | EXISTS | [ ] |
| 6.14 | DATA CHANGE. Tap LOAD BACKUP again. Pick the file. Confirm. | BACKUP LOADED. shows. | EXISTS | [ ] |
| 6.14a | Tap the small workout card. | HOME shows only what the backup has. The exercise you added in 6.11a is gone. No card from before the load is left. | NEW | [ ] |
| 6.15 | OPTIONAL, DESTRUCTIVE. On the BODY tab, tap DELETE CHARACTER. | The DELETE EVERYTHING? dialog opens. | EXISTS | [ ] |
| 6.16 | OPTIONAL, DESTRUCTIVE. Tap DELETE. | CHARACTER shows, as a new install. All data is gone. | EXISTS | [ ] |
| 6.16a | DATA CHANGE. Tap NEXT: CLASS, NEXT: STARTING AREA, NEXT: READY?. | READY shows. | EXISTS | [ ] |
| 6.16b | DATA CHANGE. Tap BUILD ME ONE. Tap DONE. Tap LET'S GO!!!. | HOME shows. The workout is not started. Today is empty. The NEXT UP card shows START WORKOUT. No starter moves were put in Today. | NEW | [ ] |
| 6.16c | OPTIONAL, DESTRUCTIVE. Open PROFILE. On the BODY tab, tap DELETE CHARACTER. Tap DELETE. | CHARACTER shows, as a new install. | EXISTS | [ ] |
| 6.16d | DATA CHANGE. Tap NEXT: CLASS, NEXT: STARTING AREA, NEXT: READY?. | READY shows. | EXISTS | [ ] |
| 6.16e | DATA CHANGE. Tap I HAVE MY OWN. Add no exercise. Tap DONE. Tap LET'S GO!!!. | HOME shows the NO PLAN card (ADD EXERCISE, MAKE A PLAN). The workout is not started. Today is empty. | NEW | [ ] |
| 6.16f | OPTIONAL. Restore your data. Open PROFILE. Tap LOAD BACKUP. Pick the file from 6.11. Confirm. | BACKUP LOADED. shows. Your old data is back. | EXISTS | [ ] |

## Tap count to the goal

Goal: HOME shows START WORKOUT. Start: a fresh install, CHARACTER open.

The counts for this goal and for 22 other goals are in `screenmap/tap-counts.md`. They are counted from the flowchart, not on the phone. This plan does not repeat the numbers.

## Open points

No open points.
