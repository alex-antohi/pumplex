# PUMPLEX flow check plan

Date: 30 Nov 2026. Source: screenmap/flow-notes.md (later owner answers win).

## How to use

- Do the parts in order. Each step is one action and one expected result. Mark each step as pass or fail.
- NEW steps fail until the change is built. EXISTS steps must pass on the app now.
- "Expected: not decided" means the notes have no answer. Write what you see in the Pass column.

## Before you start

- Part 1 needs a fresh install, or DELETE CHARACTER (profile, BODY tab). This deletes all data. Use SAVE BACKUP first.
- Parts 3 to 6 log real sets on the phone. They go into your history.
- Some steps need a past session. If you have none, do Part 4 first and come back.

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
| 2.13 | In the open day, tap ADD EXERCISE. | CHALK opens (title ADD EXERCISE). | EXISTS | [ ] |
| 2.14 | Tap a tool in the GEAR RACK. | The exercise selection opens. | EXISTS | [ ] |
| 2.15 | Tap ADD TO DAY on one card. | The card shows IN THE DAY. CHALK stays open. | EXISTS | [ ] |
| 2.16 | Tap DONE. | EDIT PLAN shows. The move is in the day. | EXISTS | [ ] |
| 2.17 | Tap the pencil of the move. | The EDIT EXERCISE sheet opens. | EXISTS | [ ] |
| 2.18 | Tap DONE on the sheet. | The sheet closes. | EXISTS | [ ] |
| 2.19 | Tap PASTE MY LIST. | The paste sheet opens. | EXISTS | [ ] |
| 2.20 | Type two lines: a day name, then a known move with 3x8. Tap READ IT. | A confirm dialog asks before the days are replaced. | NEW | [ ] |
| 2.21 | Cancel the dialog. | Expected: not decided (see open point N5). | NEW | [ ] |
| 2.22 | Tap READ IT again. Confirm. | EDIT PLAN shows the read days. No preview. No USE THIS PLAN button. | NEW | [ ] |
| 2.23 | Paste a list with one unknown line. Tap READ IT. Confirm. | EDIT PLAN shows a note for the line not found. | NEW | [ ] |
| 2.24 | Paste only random text. Tap READ IT. | The sheet stays open. It shows NOTHING FOUND. CHECK THE TEXT. | NEW | [ ] |
| 2.25 | Close the sheet. Tap DONE. | READY shows. | EXISTS | [ ] |
| 2.26 | Tap LET'S GO!!!. | HOME shows. The workout is not started. | EXISTS | [ ] |

## Part 3. HOME

| # | Do this | Expected result | Tag | Pass? |
|---|---|---|---|---|
| 3.1 | Look at HOME. | WHAT'S TODAY?, NEXT UP, day name, move list, START WORKOUT, EDIT PLAN, XP bar, page dots. | EXISTS | [ ] |
| 3.2 | Swipe left. | The other cards show (other plan days, COPY A PAST DAY if you have past days). | EXISTS | [ ] |
| 3.3 | On the NEXT UP card, tap EDIT PLAN. | EDIT PLAN opens with the day of this card expanded. | NEW | [ ] |
| 3.4 | Tap DONE. Swipe to an OR card. Tap EDIT PLAN. | EDIT PLAN opens with the day of this OR card expanded. | NEW | [ ] |
| 3.5 | Tap DONE. | HOME shows. | EXISTS | [ ] |
| 3.6 | Show the NO PLAN card (own plan with no moves, or no plan). Tap ADD EXERCISE. | CHALK opens. | EXISTS | [ ] |
| 3.7 | Tap a tool. Tap ADD TO TODAY on one card. | The card shows IN TODAY. CHALK stays open. | EXISTS | [ ] |
| 3.8 | Tap DONE. | Expected: not decided (see open point N6). The app now shows the workout cards. | EXISTS | [ ] |
| 3.9 | Show HOME with Today empty. Swipe to COPY A PAST DAY. Tap its open button. | PAST SESSIONS opens. Where it opens: not decided (see open point N4). | NEW | [ ] |
| 3.10 | Look at the COPY A PAST DAY card. | No arrows, no date, no move names on the card. | NEW | [ ] |
| 3.11 | In PAST SESSIONS, tap a day. | SESSION DETAIL opens. | NEW | [ ] |
| 3.12 | Tap COPY TO TODAY. | ACTIVE WORKOUT opens with the moves of that day in Today. | NEW | [ ] |
| 3.13 | Tap BACK on PAST SESSIONS (do this before 3.12 on a second try). | Expected: not decided (see open point N4). | NEW | [ ] |

## Part 4. ACTIVE WORKOUT

| # | Do this | Expected result | Tag | Pass? |
|---|---|---|---|---|
| 4.1 | On HOME, tap START WORKOUT. | ACTIVE WORKOUT opens on the first move. | EXISTS | [ ] |
| 4.2 | Look at the card. | Scene, name, pencil, trash, star, tags, SET panel, day tag, page dots. | EXISTS | [ ] |
| 4.3 | Open a card of a move with history. | One line per past day, every set, newest first, 5 days max, above the SET panel. | EXISTS | [ ] |
| 4.4 | With 0 sets logged, look for CANCEL. | A CANCEL button shows. WORKOUT DONE does not show. | NEW | [ ] |
| 4.5 | Tap CANCEL. | HOME shows. The workout is not started. No question asked. | NEW | [ ] |
| 4.6 | Tap START WORKOUT. | ACTIVE WORKOUT opens. | EXISTS | [ ] |
| 4.7 | Tap the object in the scene. | +1 set. XP shows. | EXISTS | [ ] |
| 4.8 | Look at the screen. | WORKOUT DONE shows bottom right. CANCEL is gone. | NEW | [ ] |
| 4.9 | Tap the pencil of the move. | The EDIT EXERCISE sheet opens. | EXISTS | [ ] |
| 4.10 | Tap DONE. | The sheet closes. | EXISTS | [ ] |
| 4.11 | Tap the star. Tap it again. | Favorite turns on, then off. | EXISTS | [ ] |
| 4.12 | Tap the trash. | The REMOVE? dialog opens. | EXISTS | [ ] |
| 4.13 | Tap KEEP. | The move stays. | EXISTS | [ ] |
| 4.14 | Swipe to the last card. Tap + CHALK. | CHALK opens. | EXISTS | [ ] |
| 4.15 | Tap DONE. | The workout shows again. | EXISTS | [ ] |
| 4.16 | Tap WORKOUT DONE. | The WORKOUT COMPLETE! card shows sets and XP. | EXISTS | [ ] |
| 4.17 | Wait. Do not tap. | The card closes by itself (about 3 seconds). | EXISTS | [ ] |
| 4.18 | Look at the sheet. | KEEP CHANGES FOR NEXT TIME? shows if Today differs from the plan day. SAVE AS A PLAN DAY? shows if there was no plan day. | EXISTS | [ ] |
| 4.19 | Tap KEEP, SAVE AS, or NOPE. | HOME shows. The workout is not started. | EXISTS | [ ] |

## Part 5. CHALK and FORGE

Open CHALK from EDIT PLAN (ADD EXERCISE) or from + CHALK in a workout.

| # | Do this | Expected result | Tag | Pass? |
|---|---|---|---|---|
| 5.1 | Look at CHALK. | VIBE SELECTION, GEAR RACK, MOVE SELECTION, DONE show. | EXISTS | [ ] |
| 5.2 | Tap a body part in VIBE SELECTION. | The body-part filter changes. The exercise selection does not open. | EXISTS | [ ] |
| 5.3 | Tap a tool in the GEAR RACK. | The exercise selection opens. | EXISTS | [ ] |
| 5.4 | Tap FILTERS. | CHALK shows the picker again. | EXISTS | [ ] |
| 5.5 | Tap MOVE SELECTION. Tap a move tile. | Move tiles show. The tile opens the exercise selection. | EXISTS | [ ] |
| 5.6 | Tap ADD TO TODAY (or ADD TO DAY) on one card. | The card shows IN TODAY (or IN THE DAY). CHALK stays open. | EXISTS | [ ] |
| 5.7 | Tap DONE. | The opener shows (EDIT PLAN or HOME). | EXISTS | [ ] |
| 5.8 | Open CHALK. Scroll to the end of the list. Tap FORGE IT. | The FORGE sheet opens. It has BACK TO ADD EXERCISE and FORGE IT. | EXISTS | [ ] |
| 5.9 | Tap BACK TO ADD EXERCISE. | CHALK shows. | EXISTS | [ ] |
| 5.10 | Tap FORGE IT. Pick a MOVE word. Tap FORGE IT. | The ANVIL reveal plays. The NEW ITEM! card shows. | EXISTS | [ ] |
| 5.11 | Tap FORGE ANOTHER. | CHALK shows. The words stay. | EXISTS | [ ] |
| 5.12 | Forge again. Tap the NEW ITEM! card. | FORGE closes. You are back on the screen that opened CHALK: ACTIVE WORKOUT on the new card, or EDIT PLAN with the move in the day. | EXISTS | [ ] |
| 5.13 | Open the EDIT sheet of a forged move (workout card or plan-day move). | A button to edit the forged move shows. | NEW | [ ] |
| 5.14 | Tap that button. Change the nickname. Tap SAVE. | FORGE (edit) opens. SAVE returns to the EDIT sheet. | NEW | [ ] |
| 5.15 | Long press the forged move name on a workout card. | FORGE does not open. | NEW | [ ] |

## Part 6. PROFILE

| # | Do this | Expected result | Tag | Pass? |
|---|---|---|---|---|
| 6.1 | On HOME, tap the lifter. | PROFILE opens. | EXISTS | [ ] |
| 6.2 | Tap BACK. | HOME (or the workout) shows. | EXISTS | [ ] |
| 6.3 | Tap the XP bar. | PROFILE opens. | EXISTS | [ ] |
| 6.4 | Tap the tabs BODY, CLASS, AREA. | Each tab shows its setup screen. No BACK or NEXT. | EXISTS | [ ] |
| 6.5 | On CLASS, pick another class. Leave PROFILE. Open it again. | The new class is saved. | EXISTS | [ ] |
| 6.6 | Tap a session tile. | PAST SESSIONS opens, newest first. | EXISTS | [ ] |
| 6.7 | Tap a day. | SESSION DETAIL opens. | EXISTS | [ ] |
| 6.8 | Tap BACK. | PAST SESSIONS shows. | EXISTS | [ ] |
| 6.9 | Tap BACK. | The profile editor shows. | EXISTS | [ ] |
| 6.10 | Tap BACK. | HOME (or the workout) shows. | EXISTS | [ ] |
| 6.11 | Open PROFILE. Tap SAVE BACKUP. | The phone shows "Save as". Save the file. BACKUP SAVED. shows. | EXISTS | [ ] |
| 6.12 | Tap LOAD BACKUP. Pick the file. | The shared confirm dialog opens (same look as the REMOVE dialogs). | NEW | [ ] |
| 6.13 | Cancel the dialog. | The data stays. | EXISTS | [ ] |
| 6.14 | Tap LOAD BACKUP again. Pick the file. Confirm. | BACKUP LOADED. shows. | EXISTS | [ ] |
| 6.15 | OPTIONAL, DESTRUCTIVE. On the BODY tab, tap DELETE CHARACTER. | The DELETE EVERYTHING? dialog opens. | EXISTS | [ ] |
| 6.16 | OPTIONAL, DESTRUCTIVE. Tap DELETE. | CHARACTER shows, as a new install. All data is gone. | EXISTS | [ ] |

## Tap count to the goal

Goal: HOME shows START WORKOUT. Start: a fresh install, CHARACTER open.
Count: every tap, NEXT buttons included. Sliders and swipes do not count.
Assumptions: minimum path; HOME opens on the NEXT UP card; the LET'S GO choice is the plan tapped last.

| Path | Taps |
|---|---|
| (a) LET'S GO, no plan choice | 4 |
| (b) BUILD ME ONE, DONE, LET'S GO | 6 |
| (c) I HAVE MY OWN, 1 day, 1 exercise via CHALK | 10 |

Tap order:

- (a) 1 NEXT: CLASS. 2 NEXT: STARTING AREA. 3 NEXT: READY?. 4 LET'S GO!!!.
- (b) 1 to 3 as in (a). 4 BUILD ME ONE. 5 DONE. 6 LET'S GO!!!.
- (c) 1 to 3 as in (a). 4 I HAVE MY OWN. 5 ADD EXERCISE (day 1 is open). 6 a tool in the GEAR RACK. 7 ADD TO DAY. 8 DONE (CHALK). 9 DONE (EDIT PLAN). 10 LET'S GO!!!.

Notes: in (c) the tool tap opens the exercise selection (tool tap = results). A body-part tap alone only filters.

## Open points that block a step

- N4: where PAST SESSIONS opens for COPY A PAST DAY, and where BACK goes. Blocks 3.9 and 3.13.
- N6: DONE in CHALK after ADD TO TODAY on HOME. The owner wants HOME; the app shows the workout cards. Blocks 3.8.
- CANCEL assumption (notes 1d): CANCEL shows at 0 sets, asks nothing, and the moves leave Today. This is not the owner's words. Blocks 4.4, 4.5 and 4.8.
- N5 (part): what the cancel of the READ IT confirm does. Blocks 2.21.
