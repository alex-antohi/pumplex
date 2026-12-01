# PUMPLEX: screens and links that the flowchart does not have

Date: 1 Dec 2026. Compared: `screenmap/flowchart.md` (draft 6) with the app code (`lib/`, branch `flow-handoff`, code of commit `df7923d`) and with the night app on the phone (`com.alex.pumplex.night`, version 1.0.1, installed 30 Nov 2026).

How it was made: three agents read the code, one part each (setup and profile; workout and plan; CHALK, FORGE and the scene). The main agent walked the night app on the phone with taps and screenshots. The flowchart is NOT changed for this list yet. The owner decides which points go in.

## 1. Screens and cards that are in the app but not in the flowchart

| # | What | Where it shows | Code |
|---|---|---|---|
| U1 | LEVEL UP card. It shows after a set that raises the level. It closes by itself or on a tap. The flowchart has it only as half a sentence in a table. | Workout | `lib/main.dart` 437, `lib/views/intro.dart` 37 |
| U2 | SEE IT button on the LEVEL UP card. It shows only when the level unlocks a new mark colour. It opens PROFILE on the AREA tab and drops the KEEP / SAVE question. | Workout | `lib/views/intro.dart` 195, `lib/main.dart` 536 |
| U3 | CHALK preview card. A move that is picked in CHALK but is not in Today shows as a card with a thin line on top, no pencil and no trash. The first set adds it to Today. | Workout | `lib/views/workout.dart` 397, 497 |
| U4 | UNDO chip and the set count tag ("n SETS") in the dots row. A tap takes back the newest set. The chip shows for 5 seconds after a set. | Workout | `lib/views/workout.dart` 621 |
| U5 | Set pips on the weight / reps strip ("1 · 22x10"). A tap on a pip picks the set that the strip edits. | Workout | `lib/views/set_log.dart` 36, 115 |
| U6 | LIFTER tile in PAST SESSIONS and SESSION DETAIL. A tap goes back to the profile editor. Seen on the phone. | PROFILE | `lib/views/profile.dart` 191 |
| U7 | WORKOUT DONE ✓ tag on HOME, bottom right, after a finished workout. It does nothing on a tap. Seen on the phone. | HOME | `lib/views/quest_done.dart` 62 |
| U8 | LET'S GO!!! burst. A big text over the screen right after LET'S GO!!! in the setup. | After setup | `lib/main.dart` 407, `lib/pumplex.dart` 629 |
| U9 | FORGE IT button on the first CHALK screen. It shows above DONE when the picked words give 0 exercises. It opens FORGE. | CHALK | `lib/views/chalk.dart` 387 |
| U10 | Typing keyboard in FORGE: + TYPE THE MOVE, + TYPE THE TOOL, + TYPE THE PATTERN. The flowchart names only the NICKNAME keyboard. | FORGE | `lib/views/forge.dart` 487, 1043 |
| U11 | TAP TO SKIP during the ANVIL reveal. A tap jumps to the NEW ITEM! card. | FORGE | `lib/views/forge.dart` 643 |
| U12 | Messages at the bottom for 4 seconds, with no button: backup saved, not saved, load failed, not a backup file, and more. | PROFILE, UPGRADE | `lib/main.dart` 386 |
| U13 | The phone "Save as" screen also opens from the UPGRADE scene (SAVE BACKUP & UPGRADE). The flowchart has it only for PROFILE. | UPGRADE | `lib/main.dart` 148 |
| U14 | The small animals in the workout scene. A tap makes one move faster. | Workout scene | `lib/views/area_life.dart` 782 |

## 2. Taps and exits that have no link in the flowchart

| # | What |
|---|---|
| T1 | Phone back in the setup (CHARACTER, CLASS, AREA, READY) and on the UPGRADE scene leaves the app. It does not go one step back. |
| T2 | Phone back in PROFILE goes one level up: session day, session list, head panel, then it closes PROFILE. The flowchart has it only for the two session screens. |
| T3 | Each sheet also closes with phone back, a swipe down or a tap outside it: keypad, EDIT sheet, KEEP / SAVE question (same as NOPE), PASTE MY LIST (no change), CHALK, FORGE. For CHALK and FORGE this close keeps the picked words (the owner wants a fresh CHALK: item 2). |
| T4 | MOVE SELECTION and VIBE SELECTION on the first CHALK screen are folds. A tap opens or closes the section. The flowchart draws MOVE SELECTION as a link to a second screen. Seen on the phone. |
| T5 | A tap on a dot in the dots row jumps to that card (HOME and workout). |
| T6 | A hold on minus or plus of KG / REPS repeats in steps of 5. |
| T7 | In the setup, a tap on the head area closes the head panel with no DONE. |

## 3. Links in the flowchart that the app does differently

| # | Flowchart says | The app does |
|---|---|---|
| X1 | A + CHALK button in the dots row of the workout (D0, D3, D4). | There is no + CHALK button. Only the ADD EXERCISE card at the end opens CHALK. This fits the owner's note on step 4.14. |
| X2 | The button to end a workout is WORKOUT DONE. | The button says FINISH. WORKOUT DONE ✓ is the tag that shows after the workout is finished (U7). |
| X3 | in the flowchart as wanted; the table Note says what the app does now | yes, second walk (FORGE ANOTHER opened the exercise list with the words of the forged move) | D4 table |
| X4 | The NEW ITEM! card says ADDED TO TODAY. | The text also shows when FORGE was opened from a plan day. There the move goes into the day, so the text is wrong. |
| X5 | LOAD BACKUP, yes: back to PROFILE. | If the backup has no profile, the app goes to the setup (CHARACTER). |
| X6 | SAVE BACKUP & UPGRADE goes on to the next check. | Only when the file was saved. If the user cancels "Save as", a message shows and the UPGRADE scene stays. |
| X7 | NO PLAN and LAST TIME cards have MAKE A PLAN. | Only when there is no plan. With a plan that has only empty days the link says EDIT PLAN. |
| X8 | REMOVE on a card in CHALK asks the confirm dialog. | REMOVE shows only in Today mode and only for a move with no logged sets. In a plan day there is no REMOVE in CHALK. |
| X9 | The confirm dialogs have yes / no. | The real labels: DELETE / KEEP (DELETE EVERYTHING?), LOAD / CANCEL (LOAD THIS BACKUP?), REMOVE / KEEP. |
| X10 | The setup buttons are NEXT. | The real labels: NEXT: CLASS, NEXT: STARTING AREA, NEXT: READY?. |

## 4. Code that nothing opens

- The edit mode of the setup summary (`_editing` in `lib/main.dart`). Already work item 11.
- Text keys with no use: `chalk.forge` ("NO SUCH MOVE. FORGE IT?"), `today.openChalkHint`, `today.editTitle`, `today.editVariant`, `today.title`, `today.results`.

## 5. What was checked on the phone, and what was not

- Seen on the phone, and in the flowchart: HOME with the cards NEXT UP, NO PLAN and TODAY IS EMPTY (the copy card, to be removed); PROFILE with the tabs, SAVE BACKUP, LOAD BACKUP and DELETE CHARACTER; PAST SESSIONS; SESSION DETAIL; the return by the small workout card; EDIT PLAN closed and with a day open; PASTE MY LIST; the EDIT sheet of a plan move; the first CHALK screen.
- Seen on the phone, not in the flowchart: U6, U7, T4.
- NOT walked on the phone, because it changes the owner's data: START WORKOUT and the active workout, logging a set, adding an exercise, FORGE, the setup, DELETE CHARACTER, LOAD BACKUP. These parts come from the code only.
- The phone was left on HOME, on the NEXT UP card. No data was changed.
- The night app was installed on 30 Nov 2026. It was not checked that it is built from the same code as commit `df7923d`.

## 6. What happened to each item (walk of the night app, 1 Dec 2026; flowchart draft 7)

"Seen" means seen on the phone in this walk (or in the first walk, where the table says so). "From the code" means the flowchart row says "from the code, not seen on the phone".

| # | Status | Seen on the phone | Where in the flowchart |
|---|---|---|---|
| U1 | added to the flowchart | yes, second walk (LEVEL 12 card) | D3 |
| U2 | added to the flowchart | no (the new level unlocked no mark colour, so SEE IT did not show) | D3 |
| U3 | added to the flowchart, marked as not reachable | no. Nothing in the code calls `selectExercise`, so the card cannot show | D3 |
| U4 | added to the flowchart | yes (UNDO chip and the "n SETS" tag; XP 158 back to 140) | D3 |
| U5 | added to the flowchart | yes, second walk (a tap on pip 1 made the strip edit SET 1) | D3 |
| U6 | added to the flowchart | yes (also on the first walk) | D5 |
| U7 | added to the flowchart | yes (also on the first walk) | D3 |
| U8 | added to the flowchart | yes, second walk (pink star LET'S GO!!! with confetti) | D1 |
| U9 | added to the flowchart | yes, second walk (PLANK, LEGS and KETTLEBELL give 0 exercises) | D4 |
| U10 | added to the flowchart | yes, second walk also for + TYPE THE MOVE and the nickname | D4 |
| U11 | added to the flowchart | yes, second walk (THE ANVIL, TAP TO SKIP) | D4 |
| U12 | added to the flowchart | yes, second walk for BACKUP SAVED. and BACKUP LOADED.; the error messages not | D5 |
| U13 | added to the flowchart | no (the UPGRADE scene needs data of the old app) | D0 |
| U14 | added to the flowchart | partly (an animal showed and was tapped; the effect cannot be seen in a still picture) | D3 |
| T1 | added to the flowchart | yes, second walk for the setup (CLASS step: the app closed; it reopened on CHARACTER); UPGRADE not reached | D1 and D0 table |
| T2 | added to the flowchart | yes, second walk (session day, session list, editor, HOME); the head panel not tried | D5 |
| T3 | added to the flowchart | partly (keypad: tap outside; PASTE MY LIST: phone back) | D4 table, D2 |
| T4 | added to the flowchart | yes (the first CHALK screen has two folds with a chevron) | D4 |
| T5 | added to the flowchart | yes (tap on a HOME dot) | D3 |
| T6 | added to the flowchart | yes, second walk (KG went to 45 in about 2 seconds) | D3 |
| T7 | added to the flowchart | yes, second walk (a tap on the big head closed the panel) | D1 |
| X1 | added to the flowchart (link text fixed) | yes (no + CHALK button) | D0, D3, D4 |
| X2 | added to the flowchart (link text fixed, question Q20 for the label) | yes (the button says FINISH) | D0, D3 |
| X3 | already in the flowchart as wanted; the table Note says what the app does now | no | D4 table |
| X4 | added to the flowchart (table Note) | yes, second walk (ADDED TO TODAY showed for a move that went into a plan day) | D4 table |
| X5 | added to the flowchart | partly (a backup with a profile: LOAD stays on PROFILE; the no-profile case is from the code) | D5 |
| X6 | added to the flowchart | no | D0 |
| X7 | added to the flowchart (table Note) | no | D2 table |
| X8 | added to the flowchart (table Note) | partly (a move in Today with sets shows IN TODAY, no REMOVE) | D4 table |
| X9 | added to the flowchart (table Notes) | yes, second walk (LOAD THIS BACKUP?, DELETE EVERYTHING?, MELT THIS MOVE?, REMOVE FROM TODAY?, REMOVE?) | D3, D4 and D5 tables |
| X10 | added to the flowchart (table Note) | yes, second walk | D1 table |

New findings of this walk, not in the list above:

| What | Status | Seen on the phone |
|---|---|---|
| The FREE WORKOUT card (tag NO PLAN) also shows when a plan exists | question Q17; table Notes in D2 and D3 | yes |
| START WORKOUT on a day with a finished workout opens the cards with the earlier sets of today | question Q18 | yes |
| What CANCEL deletes on such a day | question Q19 | yes (the REMOVE? dialog says the sets go too, with their XP) |
| The label of the end button (FINISH or WORKOUT DONE) | question Q20 | yes |
| YOUR HEAD panel in PROFILE (BODY tab, tap the head) | added to the flowchart | yes |
| CLASS and AREA tab contents, locked mark colours, FORGE chip lists, the CHALK picker and its dimmed words | added as Notes | yes |
| EDIT sheet has a swap icon, not the word SWAP | added to the flowchart (D4 table) | yes |
| COPY A PAST DAY card labels | added to the D3 table row (the card is still to be removed) | yes |

Still not reached after the second walk: the UPGRADE scene and its Save as screen (U13, X6: they need data of the old app), the SEE IT button (U2: it needs a level that unlocks a mark colour), SAVE AS A PLAN DAY? (it needs a finished free workout), the error messages of the backup (U12), a backup with no profile (X5), and CANCEL (it does not exist yet). U3 cannot be reached at all: nothing calls its code. Reached in the second walk: the setup, WORKOUT COMPLETE!, KEEP CHANGES FOR NEXT TIME?, LEVEL UP, the ANVIL reveal, the NEW ITEM! card, the phone Save as screen and the file picker.

Phone note: during the walk a phone system screen (a One UI 9.0 update prompt) opened over the app. It is not a screen of the app. It was closed with the phone back key and nothing in it was tapped.

## 7. The second walk (1 Dec 2026)

The owner said the night app is a test setup and that the walk may change anything in it. Order: SAVE BACKUP first, then the workout, a level up, CHALK and FORGE, PROFILE, DELETE CHARACTER and the whole setup, then LOAD BACKUP to put the data back.

- Backup file on the phone: `Download/pumplex_backup_2026-12-01 (1).json` (saved 12:54). A copy is on the PC in the session scratch folder; it can go away.
- What changed and was put back by the load: 8 logged sets and a level up, two forged moves (TEST and SHRUG) and two moves added to PUSH DAY, a deleted character and a new one.
- After the load: LVL 11, 140/280 XP, PUSH DAY with its 3 moves, HOME on the NEXT UP card.
- One slip in the walk: after the first load the workout had 4 extra cards from the new character. The agent removed them, and one removal also deleted a real set of today (XP 126). A second load of the same backup put it back (XP 140, 10 sets).
- One difference to before the walk: the workout of today then showed 4 cards (4/4), not 3 (3/3). The fourth is a move that has one set today. The agent tapped FINISH and NOPE to get to HOME; the plan was not changed.
- New facts are in `flowchart.md`, section "Seen on the phone in the second walk". The possible bug of LOAD BACKUP is there too.
