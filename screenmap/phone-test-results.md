# PUMPLEX phone test, 1 Dec 2026

## 0. The old night app before the new build

Phone: OPPO CPH2781, 1080x2372. App: com.alex.pumplex.night.

Start state (step 1):
- Screen: HOME ("WHAT'S TODAY?"), no workout started (no exercise cards, no FINISH button).
- LVL 2, XP 35/50.
- HOME has 4 cards (swipe left/right):
  1. Tag NEXT UP, title FULL BODY B; exercises: Single-leg Romanian deadlift, Pike push-up, Band-assisted pull-up; buttons: EDIT PLAN (link), START WORKOUT.
  2. Tag OR, title FULL BODY A; exercises: Squat, Knee push-up, Towel row; buttons: EDIT PLAN, START WORKOUT.
  3. Tag NO PLAN, title FREE WORKOUT, text "Pick each exercise yourself."; button: ADD EXERCISE.
  4. Title TODAY IS EMPTY, text "Copy a past day, or add exercises."; day picker with arrows showing MON 30 NOV; lists Squat; button COPY 1 CARD; note "CARDS ONLY, NOT THE SETS."

PROFILE (step 2):
- LAST SESSION tile: MON 30 NOV, 1 SET, +60 XP.
- Tabs BODY / CLASS / AREA; BODY tab showed male selected, EN selected, height 1.75 M, weight 125 KG, muscle slider, DELETE CHARACTER button (not touched).
- PAST SESSIONS screen (header tile text: LIFTER, SCRAPPER, SOFA MODE, RUSTBELT FLATS): 1 row only, no scrolling needed:
  - MON 30 NOV, 1 EX, 1 SET, +60 XP.
- Exercise names inside the row: not seen (row is not expanded).

Backup (step 3 and 4):
- SAVE BACKUP opened the phone's Save screen already in the Download folder; tapped SAVE with the default name.
- Exact file name: `pumplex_backup_2026-12-01.json` (full name read from adb, the input field was truncated on screen).
- App message afterwards: BACKUP SAVED.
- ls line: `-rw-rw---- 1 u0_a262 media_rw     1535 2026-12-01 16:59 pumplex_backup_2026-12-01.json`
- Other pumplex files in Download (older, not made by this test): pumplex_2026-11-11_to_2026-11-21.csv, pumplex_2026-11-11_to_2026-11-29.csv, pumplex_backup_2026-11-29.json, pumplex_new_app_backup_2026-11-29.json, pumplex_old_data_2026-11-22.json.

End: returned to HOME with the small workout tile (card 1, FULL BODY B, NEXT UP). App left open on HOME. No workout started, nothing logged or changed.

Notes: the first tap on the XP bar at y 85 (JPG) did nothing; a tap at y 28 (JPG) on the right side of the top bar opened PROFILE.

## 1. Setup, HOME and the workout (test agent 1)

### State at the start
Fresh install of PUMPLEX TEST (com.alex.pumplex.flowtest), no data, CHARACTER (STEP 1 OF 4).

### Steps
| Step | Result | Note |
|---|---|---|
| 1.1-1.9 | PASS | 1.4 screenshot not read separately, the next step (AREA) came from it. Rows CLASS, GEAR, DIFFICULTY, AREA show. |
| 1.10 | PASS | No pencils. A tap on the CLASS row does nothing (item 1). |
| 1.11, 1.12 | PASS | |
| 1.12a | PASS | Message under the two buttons: "PICK BUILD ME ONE OR I HAVE MY OWN FIRST." READY stays (item 17). |
| 2.1 | PASS | YOUR PLAN, 2 days "FULL BO..." (name cut off), 3 MOVES each. |
| 2.2 | PASS | READY shows, BUILD ME ONE highlighted. |
| 2.3 | PASS | Day 1 only, open, 0 MOVES, template chips (FULL BODY ... LOWER BODY). |
| 2.4-2.12 | PASS | Opening a day collapses the other. REMOVE THIS DAY? has KEEP and REMOVE. Day labels follow the position. |
| 2.13 | PASS | ADD EXERCISE title, nothing picked. |
| 2.14, 2.15, 2.16 | PASS | IN THE DAY shown, CHALK stays on the card. DUMBBELL BENCH PRESS in the day. |
| 2.16a, 2.16b | PASS | Swipe down closes the sheet. Picker clean on reopen. |
| 2.17, 2.18 | PASS | |
| 2.19 | PASS | Paste sheet with a grey hint text. |
| 2.20 | PASS | Preview "PUSH DAY / 1 MOVE FOUND" (move name not listed, only the count), READ IT, USE THIS PLAN, BACK. |
| 2.21 | PASS | EDIT PLAN as it was (day open, move still there). |
| 2.22 | PASS | Screenshot not read; 2.23 shows the same preview plus the extra line. |
| 2.23 | PASS | "1 MOVE FOUND / NOT FOUND: Zzqx blorp 3x5". USE THIS PLAN still shows. |
| 2.24 | PASS | "NOTHING FOUND. CHECK THE TEXT." then "DAY 1 / 0 MOVES FOUND / NOT FOUND: qwerty asdf". No USE THIS PLAN. |
| 2.24a | PASS | Dialog "THIS REPLACES YOUR PLAN." + "The days you have now are overwritten by the pasted ones." Buttons NO and REPLACE. |
| 2.24b | PASS | NO keeps the paste sheet (text and preview still there). |
| 2.24c | PASS | REPLACE: EDIT PLAN shows PUSH DAY, 1 MOVE only. |
| 2.24d | PASS | Same text again: dialog opens again. |
| 2.24e | PASS | NO then BACK: EDIT PLAN with PUSH DAY. |
| 2.25 | PASS | I added a second day first (+ ADD DAY, PULL DAY chip, ADD EXERCISE barbell, ADD TO DAY) so the plan has 2 days. READY then shows "MY PLAN . 2 DAYS" ticked. |
| 2.26, 2.26a | PASS | HOME, NEXT UP PUSH DAY, START WORKOUT, no FINISH/CANCEL, nothing started. |
| 3.1 | PASS | WHAT'S TODAY?, NEXT UP, name, move list, START WORKOUT, EDIT PLAN, LVL 1 0/25 XP, 3 dots. |
| 3.2 | PASS | OR card PULL DAY, then FREE WORKOUT / NO PLAN. No COPY A PAST DAY card, also after sessions exist. |
| 3.3 | PASS | NEXT UP EDIT PLAN: PUSH DAY expanded. |
| 3.4 | PASS | OR card EDIT PLAN: PULL DAY expanded. |
| 3.5 | PASS | |
| 3.6 | PASS | NO PLAN card ADD EXERCISE: picker, nothing picked. |
| 3.7 | PASS | BODYWEIGHT, SQUAT card: IN TODAY, CHALK stays. |
| 3.8, 3.8a | PASS | Same card (NO PLAN tag, FREE WORKOUT) lists SQUAT, only START WORKOUT. Not started. |
| 3.8b | PASS | Opens with SQUAT, "LEG DAY 0/1", no set. |
| 3.8c | PASS | Dialog "CANCEL THE WORKOUT?" KEEP / CANCEL WORKOUT. Cancel: HOME shows the same card with SQUAT. |
| 4.1, 4.2 | PASS | |
| 4.3 | PASS | Second workout: card shows "1 DEC  40x8 . 40x8" above the tags (item 14). After 2 finished workouts two lines, both "1 DEC 40x8 . 40x8". |
| 4.4 | PASS | FINISH and CANCEL both visible at 0 sets, no WORKOUT DONE. |
| 4.5 | PASS | At 0 sets "CANCEL THE WORKOUT?" has no second line. With sets: "CANCEL THE WORKOUT? / 1 SET GOES, WITH ITS XP." Buttons KEEP, CANCEL WORKOUT. |
| 4.5a, 4.5b | PASS | KEEP stays open. Confirm: HOME card as before. |
| 4.6, 4.7 | PASS | Barrel tap: +1 set, "FIRST SET! +60 XP", chip "1 SET / UNDO". |
| 4.7a | PASS | Chip still there after 10+ s. |
| 4.7b | PASS | 2 SETS, one UNDO chip, +10 XP (35/50 -> 45/50). |
| 4.7c | PASS | UNDO: 1 SET, XP back to 35/50. |
| 4.8 | PASS | FINISH and CANCEL show with sets. |
| 4.9-4.13 | PASS | Pencil sheet opens, DONE closes. Star on/off. Trash: "REMOVE? / 2 SETS GO TOO, WITH THEIR XP." KEEP, REMOVE. |
| 4.14 | PASS | Last card ADD EXERCISE: picker, nothing picked. |
| 4.15, 4.15a | PASS | Added a SEATED DUMBBELL SHOULDER PRESS card. FINISH and CANCEL show on the ADD EXERCISE card. |
| 4.16 | PASS | Dialog "FINISH THE WORKOUT?" Buttons BACK, FINISH. |
| 4.16a | PASS | BACK keeps the workout. |
| 4.16b | PASS | "WORKOUT COMPLETE! / 3 SETS . +80 XP". |
| 4.17 | PASS | Card closed by itself. |
| 4.18 | PASS | "KEEP CHANGES FOR NEXT TIME? / PUSH DAY", KEEP and NOPE. |
| 4.19 | PASS | Took KEEP. HOME, not started. |
| 4.19a | PASS | No WORKOUT DONE tag, no FINISH/CANCEL. NEXT UP moved on to PULL DAY. |
| 4.19b | PASS | START WORKOUT on PUSH DAY (OR card): 0 sets, the old sets only as a history line. |
| 4.19c | PASS | LVL 3, 5/75 XP. |
| 4.19d | PASS | First set: +60 XP (5 -> 65/75), "FIRST SET! +60 XP" again (D160). |
| 4.19e | PASS | Second set +10 (LVL 4 0/100 after the level up, 65+10=75). |
| 4.19f | PASS | Third workout (PULL DAY): 2 sets (XP 0 -> 90/100, probably a critical set), CANCEL + confirm: HOME card as before, XP back to LVL 4 0/100. Finished sessions stay. |
| 4.19g | PASS | Level-up check in the first workout: first set took LVL 1 0/25 to LVL 2 35/50 with a LEVEL 2 card ("GAINS ACQUIRED. RECEIPT LOST."). CANCEL + confirm: HOME shows LVL 1 0/25. Level went back. |
| 4.19h | PASS | 0-set workout opens (SQUAT card). |
| 4.19i | PASS | Dialog "FINISH THE WORKOUT? / NO SETS YET. NOTHING IS SAVED." BACK / FINISH. FINISH: no WORKOUT COMPLETE! card, HOME. PROFILE "LAST SESSION NOTHING YET", no new row. |
| 4.19j | PASS | Second workout the same day: FINISH with 2 sets, +70 XP (60+10), HOME. (COMPLETE card text not seen in that run, it closed before my screenshot.) |
| 4.19k, 4.19l | NOT RUN | Optional, phone clock not changed. |
| restart | PASS | Workout started, 1 set, force-stop, start again: the same workout opens with the set and the UNDO chip. |
| 6.6a (seen) | PASS | PAST SESSIONS: two rows "TODAY . TUE 1 DEC" (+80 XP 2 EX 3 SETS; +70 XP 1 EX 2 SETS). A started workout was not in the list (only 1 row while the second was open). |

### Work items
- 1: PASS. No pencils, row tap does nothing.
- 4: PASS. One empty day; paste sheet with READ IT / preview / USE THIS PLAN / BACK; confirm every time; NO keeps the sheet; REPLACE fills EDIT PLAN.
- 5: PASS. LET'S GO after a plan choice: HOME with NEXT UP and START WORKOUT, nothing started.
- 6: PASS. No COPY A PAST DAY / TODAY IS EMPTY card, also after sessions exist.
- 7: PASS. Both EDIT PLAN links open that day expanded.
- 8: PASS. FINISH and CANCEL at 0 sets, with sets and on the ADD EXERCISE card.
- 12: PASS. NO PLAN card turns into a card with the picked exercises and only START WORKOUT; after CANCEL it comes back.
- 14: PASS. History line with date and weight x reps per set.
- 15: PASS. Second workout the same day starts at 0 sets; restart keeps the workout.
- 17: PASS. Text "PICK BUILD ME ONE OR I HAVE MY OWN FIRST."
- 22: PARTLY. The chip has no timer and stays. But the chip shows only on the card of the newest set, not on every card that has a set: the first card (2 sets) showed "2 SETS" without UNDO after a set was logged on another card. flowchart.md item 22 says "every card that has a set" (Q45); the build matches the commit text "newest set of any move". Needs a decision.
- 23: PASS. No WORKOUT DONE tag on HOME.
- D160: PASS. First set of workout 1 and of workout 2 both +60 XP (10 set XP + 50 bonus), later sets +10.

### Other findings
- Level up fires on the very first set of a new character (25 XP for level 1, first set gives 60), so the XP bar jumps at once.
- Set panel label "SET n" shows n = sets already logged (after 1 set it says SET 1, chip "1 . 40x8"). The next set is set 2; may confuse.
- EDIT PLAN collapsed day names "FULL BO..." are cut off (Build me one). Cosmetic.
- Move history with two sessions on one day shows two identical lines "1 DEC 40x8 . 40x8".
- A tap on the top bar (x 380) opened nothing once after a restart; x 300 worked (known quirk).
- No crash, no overflow stripes, no red screen seen.

### State at the end
PUMPLEX TEST open on HOME, first card NEXT UP "PULL DAY" (BARBELL BENCH PRESS) with START WORKOUT. No workout started. LVL 4, 0/100 XP. Plan: PUSH DAY (BARBELL BENCH PRESS, SEATED DUMBBELL SHOULDER PRESS) and PULL DAY (BARBELL BENCH PRESS). OR card PUSH DAY; last card FREE WORKOUT / NO PLAN with SQUAT picked (START WORKOUT only). PAST SESSIONS: 2 finished sessions, both TUE 1 DEC (+80 XP 3 sets, +70 XP 2 sets). Character: Scrapper, SOFA MODE, RUSTBELT FLATS, EN, male. No backup saved by me.


## 2. CHALK, FORGE, the EDIT sheet and EDIT PLAN (test agent 2)

### State at the start
PUMPLEX TEST (build 2005) on HOME, NEXT UP PULL DAY (BARBELL BENCH PRESS), LVL 4 0/100, no workout. Plan PUSH DAY (2 moves) and PULL DAY (1 move). The NO PLAN card showed "Pick each exercise yourself." with ADD EXERCISE (the SQUAT pick from section 1 was no longer there after the update).

### Steps
| Step | Result | Note |
|---|---|---|
| 2.13 | PASS | EDIT PLAN, PULL DAY, ADD EXERCISE: title ADD EXERCISE, nothing picked. |
| 2.14, 2.15, 5.3, 5.6 | PASS | DUMBBELL tool opens the list; ADD TO DAY turns into "IN THE DAY", list stays on the same card. On the NO PLAN card: ADD TO TODAY -> "IN TODAY" plus a REMOVE button. |
| 2.16, 5.7 | PASS | DONE: EDIT PLAN shows, move in day. |
| 2.16a, 5.7a | PASS | Picked CHEST, closed by phone back / swipe down on sheet / tap on dim area above the sheet: reopening shows nothing picked each time. |
| 5.1, 5.2 | PASS | VIBE SELECTION, GEAR RACK, MOVE SELECTION, DONE show. CHEST/LEGS tap only changes the filter. |
| 5.4 | PASS | FILTERS: first screen, nothing selected. |
| 5.5 | PASS | MOVE SELECTION, ROW tile: list opens with only the ROW chip. |
| 5.8, 5.9 | PASS | FORGE IT at the end of the ROW list opens FORGE; BACK TO ADD EXERCISE returns to the list with the ROW filter. |
| 5.10 | PASS | FORGE IT, ANVIL, NEW ITEM! card. |
| 5.10a | PASS | No button, no FORGE ANOTHER (only "ADDED TO ..." text at the bottom). |
| 5.10b | PASS | In a workout: "ADDED TO TODAY". |
| 5.10c | PASS | Timed with frames: anvil till about 1.4 s, card seen at 1.5 s to 4.0 s, picker at 4.7 s. Card closes alone after about 3 s of card time. First CHALK screen, nothing picked, move in Today (LEG DAY 0/2 -> 0/3). |
| 5.12 | NOT RUN | Tap on the card before 3 s not tested. |
| 5.12a-d | PASS | LEGS + PLANK gave no exercise: FORGE IT above DONE appears, FORGE opens with the words. Card text "ADDED TO THE DAY", closes alone, picker clean, new move (PLN) in the day. |
| 5.13 | PASS | EDIT sheet of the forged move (plan pencil and workout pencil): same look, name has an edit icon. Normal moves (SQUAT, BARBELL BENCH PRESS) have no edit icon. |
| 5.14 | PASS | Name tap: FORGE with small label "EDIT MOVE", MELT with trash, BACK, SAVE. Nickname PLN -> PLK, SAVE: back on EDIT sheet with "PLK". Same in workout (TRI -> TRX). |
| 5.14a | PASS | Name tap, BACK: EDIT sheet, no change. |
| 5.14b, 5.14c | PASS | MELT: "MELT THIS MOVE?" KEEP / MELT; KEEP: stays in FORGE, not deleted. |
| 5.15 | PASS | Long press on the forged name on the workout card: nothing opens. |
| 5.15a-e | PASS | Plan move pencil: EDIT sheet; swap icon: CHALK with chips LEGS, BODYWEIGHT, PLANK (forged move) / CHEST, BARBELL, BENCH (bench press); DONE closes; ADD EXERCISE after: nothing picked. |
| MELT in workout | PASS | MELT then confirm MELT on the second forged move (card PLANK): the card is gone (LEG DAY 0/3 -> 0/2), app stays in the workout on the next card, both sheets closed. |
| EDIT PLAN move | PASS | Pencil opens the same EDIT sheet. MOVE EARLIER and MOVE LATER move the move; REMOVE asks "REMOVE FROM THE DAY?" KEEP / REMOVE; REMOVE took it out. |

### Work items
- 2: PASS. Clean first screen from plan day, NO PLAN card, last workout card, after DONE, after back / swipe down / tap outside (each after picking CHEST).
- 3: PASS. IN THE DAY (plan day) and IN TODAY (NO PLAN card), list stays.
- 9: PASS. See steps 5.13 to 5.15; MELT in workout lands on the next workout card (the melted move's card disappears).
- 13: PASS. FILTERS: first screen, nothing selected.
- 18: PASS. Swap icon opens CHALK with body part, tool, move picked: plan day (forged PLN -> picked another SQUAT, it replaced the move in place; BENCH PRESS), workout card (SQUAT: LEGS, BODYWEIGHT, SQUAT; picked PISTOL SQUAT and it replaced SQUAT, 3 cards stayed).
- 19: PASS. No button, closes after about 3 s, first screen with nothing picked.
- 20: PASS. Workout: ADDED TO TODAY. Plan day: ADDED TO THE DAY.
- 22 re-test: PASS. Sets on TRX (XP 0 -> 60, FIRST SET +60) and SQUAT (+10, 70/100), PUSH-UP card with 0 sets. UNDO chip on both cards with a set, none on the 0-set card, still there after 11 s. Tap on the TRX chip: TRX 0 sets, XP 70 -> 60, SQUAT keeps 1 set and its chip. Tap on the SQUAT chip: XP 60 -> 0/100 (the first-set bonus moved to the remaining set, so removing it took 60).

### Other findings
- After forging a PLANK (ARMS) the plain PLANK card in CHALK shows "IN THE DAY"/"IN TODAY" because the forged move has the same base move; a forged move and its base look the same in the list. Also after a swap on a forged move the list showed IN THE DAY for the plain PLANK.
- FORGE (edit) title is the small grey label "EDIT MOVE" above the name, the big header stays "FORGE".
- The in-app keyboard in FORGE shifts the form; the nickname field position differs by layout (adb text does not work, keys tapped by hand).
- XP dropping 60 on one UNDO (see 22) may surprise a user.
- No crash, no overflow stripes, no red screen.

### State at the end
PUMPLEX TEST on HOME, third card FREE WORKOUT / NO PLAN with SQUAT listed and START WORKOUT. No workout started (cancelled). LVL 4, 0/100 XP. Plan: PUSH DAY (2 moves, unchanged) and PULL DAY (BARBELL BENCH PRESS, DUMBBELL BENCH PRESS). Forged moves existing: PLK (PLANK, LEGS, QUADRICEPS) and TRX (PLANK, ARMS, TRICEPS); the ARMS BICEPS plank was melted. Past sessions unchanged (2).


## 3. PROFILE, backups, old-data conversion, DELETE CHARACTER and the setup again (test agent 3)

### State at the start
PUMPLEX TEST on HOME (third card FREE WORKOUT / NO PLAN listing SQUAT), no workout, LVL 4 0/100 XP, plan PUSH DAY + PULL DAY (PULL DAY NEXT UP, 2 moves), 2 past sessions TUE 1 DEC. As section 2 said.

### Steps
| Step | Result | Note |
|---|---|---|
| 6.1, 6.3 | PASS | Top bar right side (x 300) opens PROFILE. |
| 6.4 BODY | PASS | Sex, EN/RO, height 1.75 M, weight 125 KG, muscle, DELETE CHARACTER. No overflow bar, nothing cut off. No BACK/NEXT. |
| 6.4 CLASS | PASS | DIFFICULTY SOFA MODE slider, SCRAPPER NO EQUIPMENT. No overflow bar, nothing cut off. |
| 6.4 AREA | PASS | RUSTBELT FLATS, 5 area tiles, "NATURAL . NEXT: LVL 5". No overflow bar, nothing cut off. |
| YOUR HEAD | PASS | Tap on the head on BODY opens the YOUR HEAD panel (SKIN LIGHT/DEEP, HAIR BROWN/BLONDE, FACIAL HAIR NONE/BEARD, DONE). DONE closes it. No overflow. |
| 6.6, 6.6a | PASS | PAST SESSIONS: two rows "TODAY . TUE 1 DEC": 1 EX 2 SETS +70 XP and 2 EX 3 SETS +80 XP. Header tile LIFTER / SCRAPPER / SOFA MODE / RUSTBELT FLATS. |
| 6.7, 6.8 | PASS | SESSION DETAIL of row 1: 2 SETS, TIME 1:02, BARBELL BENCH PRESS 2, SET 1-2 40 KG x 8 REPS, +70 XP. Row 2: 3 SETS, TIME 1:40, BARBELL BENCH PRESS 2 (40x8) and SEATED DUMBBELL SHOULDER PRESS 1 (20 KG x 8), +80 XP. BACK returns to the list. |
| 6.9 | PASS | BACK on PAST SESSIONS list (and the LIFTER tile) returns to the profile editor. |
| 6.2, 6.10 | PASS | PROFILE has no BACK button; the small workout tile (picture top left) returns to HOME. |
| Started workout not listed | PASS | After the load of step 4 and after the finish of step 5, PAST SESSIONS listed only finished sessions (see also section 1). |
| X1 picked survives restart | PASS | Force-stop + start: FREE WORKOUT / NO PLAN card still lists SQUAT. A plain restart does not lose it. |
| 6.11 SAVE BACKUP | PASS | Save screen opened in Download. Default name pumplex_backup_2026-12-01.json already existed (the old app's file), so the system saved as `pumplex_backup_2026-12-01 (1).json`; the old file was NOT overwritten (still 1535 bytes, 16:59). Message "BACKUP SAVED." ls: `-rw-rw---- 1 u0_a262 media_rw 3012 2026-12-01 17:39 pumplex_backup_2026-12-01 (1).json`. |
| Backup content | PASS | Pulled and read: `"version": 8`; keys app, version, profile_v1, body_history_v1, sessions_v4 (2 sessions), picked_moves_v1 (`{"exercises":["Bodyweight_Squat"]}`), xp_events_v1, favorites_v1, my_gear_v1, custom_exercises_v1, made_variants_v1, plan_v1, plan_asked_v1. No sessions_v3, no quest_days_v1. |
| 6.12 dialog | PASS | "LOAD THIS BACKUP? / IT REPLACES ALL THE DATA ON THIS PHONE: LIFTER, SESSIONS, XP, FAVORITES AND GEAR." Buttons CANCEL, LOAD. |
| 6.13 | PASS | CANCEL: nothing changed (60/100 XP of the open workout still shown). |
| 6.14, 6.14a, item 21 | PASS | Before: workout on PULL DAY open with 1 set, XP 60/100 (LVL 4). LOAD: "BACKUP LOADED.", app stays on PROFILE. After: LVL 4 0/100, HOME card 1 NEXT UP PULL DAY (BARBELL BENCH PRESS, DUMBBELL BENCH PRESS) with START WORKOUT (not started), card 3 FREE WORKOUT / NO PLAN with SQUAT (the backup's pick). The open workout and its set are gone; PAST SESSIONS 2 rows (+70, +80). |
| Item 15: load of old v7 file | PASS | LOAD of `pumplex_backup_2026-12-01.json` (v7, saved by old app, 1535 bytes): message "BACKUP LOADED.". |
| 15 level/XP | PASS | LVL 2, 35/50 XP: equals section 0. LAST SESSION tile MON 30 NOV, 1 SET, +60 XP: equals. |
| 15 HOME | PASS | 3 cards: NEXT UP FULL BODY B (Single-leg Romanian deadlift, Pike push-up, Band-assisted pull-up), OR FULL BODY A (Squat, Knee push-up, Towel row), NO PLAN FREE WORKOUT "Pick each exercise yourself." with ADD EXERCISE. No COPY A PAST DAY / TODAY IS EMPTY card. Not started (START WORKOUT, no FINISH). Equals section 0 cards 1 to 3 (old card 4 gone, as wanted). |
| 15 PAST SESSIONS | PASS | 1 row: MON 30 NOV, 1 EX, 1 SET, +60 XP. SESSION DETAIL: MON 30 NOV, +60 XP, "1 SET . TIME 0:00 . SCRAPPER . RUSTBELT FLATS", SQUAT 1, "SET 1 . -" (no weight/reps: bodyweight). Equals section 0. |
| 15 then a workout | PASS | START WORKOUT on FULL BODY B, one barrel tap: first set +60 XP, LEVEL 3 card ("NEW TITLE: SWEAT ROOKIE"), XP 45/75. FINISH: "FINISH THE WORKOUT?" BACK/FINISH, then "WORKOUT COMPLETE! / 1 SETS . +60 XP". HOME: NEXT UP FULL BODY A, LVL 3 45/75. PAST SESSIONS: TODAY . TUE 1 DEC 1 EX 1 SET +60 XP, then MON 30 NOV 1 EX 1 SET +60 XP. Old session kept. |
| X2 non-backup file | PASS | Picked a non-backup file (the log_list.json tile in Download): "NOT A PUMPLEX BACKUP. NOTHING CHANGED." Data unchanged (LVL 3 45/75). |
| 6.15 | PASS | BODY tab DELETE CHARACTER: "DELETE EVERYTHING? / The character, sets, XP, plan, favorites and forged moves go. This cannot be undone. Save a backup first." Buttons KEEP, DELETE. |
| KEEP | PASS | Dialog closes, data stays. |
| 6.16 | PASS | DELETE: CHARACTER (STEP 1 OF 4), as a new install. |
| 6.16a | PASS | NEXT: CLASS, NEXT: STARTING AREA, NEXT: READY? to READY (STEP 4 OF 4). Rows CLASS SCRAPPER, GEAR NO EQUIPMENT, DIFFICULTY SOFA MODE, AREA RUSTBELT FLATS: no pencils. |
| 1.12a / item 17a | PASS | LET'S GO!!! with no choice: stays on READY, message "PICK BUILD ME ONE OR I HAVE MY OWN FIRST." |
| Item 17b | PASS | I HAVE MY OWN: EDIT PLAN opens (YOUR PLAN, DAY 1, 0 MOVES, template chips). Phone BACK closes it, READY shows with I HAVE MY OWN highlighted. LET'S GO!!!: burst "LET'S GO!!!" with confetti, then HOME, LVL 1 0/25, NO PLAN card FREE WORKOUT with ADD EXERCISE and MAKE A PLAN link, no workout started. |
| Phone back on setup (X3) | PASS | Deleted again, went to READY, BUILD ME ONE, BACK closed the editor, BACK again left the app (the phone then showed another app, com.alex.pumplex.night, that was behind it; I touched nothing there). Starting PUMPLEX TEST again: it resumes at CHARACTER (STEP 1 OF 4), not at READY. |
| 9 Restore | PASS | Went through the setup again (I HAVE MY OWN, BACK, LET'S GO) to HOME, PROFILE, LOAD BACKUP, picked the v8 file (3.01 kB), LOAD: "BACKUP LOADED." LVL 4 0/100, LAST SESSION TUE 1 DEC 2 SETS +70 XP. HOME card 1 NEXT UP PULL DAY (2 moves), card 3 FREE WORKOUT / NO PLAN with SQUAT, not started. Past session rows and PUSH DAY not opened again (the file holds them). |

### Work items
- 21: PASS. LOAD BACKUP wipes the open workout and its set; no old card stays; XP and level are the backup's.
- 15: PASS. Old v7 backup converts: every number equals section 0 (LVL 2, 35/50, MON 30 NOV 1 EX 1 SET +60 XP, SQUAT, plan FULL BODY B next up then FULL BODY A, no COPY A PAST DAY card, nothing started). A new workout the same day adds a second row and keeps the old one.
- 17 (changed point): PASS. I HAVE MY OWN opened and closed with phone BACK, no exercise: LET'S GO!!! goes on, burst, HOME with NO PLAN card, not started.

### Other findings
- A "BACKUP LOADED." message bar was still showing at the bottom of HOME right after the v8 restore (I went to HOME at once). Harmless.
- Saving a backup with the default name when that name exists gives `... (1).json` (system picker); no overwrite.
- WORKOUT COMPLETE! text says "1 SETS" (plural for 1 set); the lists say "1 SET". Cosmetic.
- After DELETE CHARACTER the READY rows still showed SCRAPPER / SOFA MODE / RUSTBELT FLATS (maybe the defaults, maybe kept).
- After phone BACK on READY and a restart the setup resumes at step 1, not step 4.
- No crash, no overflow stripes, no red screen, no cut-off text in PROFILE (BODY, CLASS, AREA, YOUR HEAD, PAST SESSIONS, SESSION DETAIL).

### State at the end
PUMPLEX TEST on HOME, third card FREE WORKOUT / NO PLAN with SQUAT (START WORKOUT), card 1 NEXT UP PULL DAY. No workout started. LVL 4, 0/100 XP. All data is the version 8 backup `pumplex_backup_2026-12-01 (1).json` (plan PUSH DAY + PULL DAY, 2 sessions TUE 1 DEC). Download holds that file too; the old v7 file `pumplex_backup_2026-12-01.json` is unchanged.

