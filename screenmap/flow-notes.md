# PUMPLEX flow notes

Working notes for the wanted flowchart. The owner describes the flow; this file records it, the findings and the open questions.
Status: the owner still describes the flow. Not final. No app code changes in this task.

Later task (after the full flow is in): count the taps on each path to the goal. The goal is "the user has a workout to start". Report the paths with too many taps.

## 1. Flow so far (owner's words, refined)

```
CHARACTER (step 1) -> [NEXT: CLASS] -> CLASS (step 2) -> AREA (step 3) -> READY (step 4)

READY -> [BUILD ME ONE]   -> EDIT PLAN (prefilled)
READY -> [I HAVE MY OWN]  -> EDIT PLAN (empty)
READY -> [LET'S GO!!!]    -> HOME (workout not started)

EDIT PLAN -> [PASTE MY LIST] -> PASTE MY LIST sheet -> [READ IT] -> [USE THIS PLAN] -> EDIT PLAN
EDIT PLAN -> [+ ADD DAY] -> new day (expanded) -> [ADD EXERCISE] -> CHALK
EDIT PLAN -> [DONE] -> READY

HOME (workout not started) -> [START WORKOUT] -> ACTIVE WORKOUT
ACTIVE WORKOUT -> [WORKOUT DONE] -> WORKOUT COMPLETE! card -> HOME (workout not started)

HOME -> [EDIT PLAN] -> EDIT PLAN
HOME -> [ADD EXERCISE] -> CHALK -> [ADD TO TODAY] -> CHALK (stays open) -> [DONE] -> HOME
CHALK -> [FORGE IT] -> FORGE -> [FORGE IT] (the move goes into Today) -> CHALK
```

Note: the owner said "finish workout". The app button is WORKOUT DONE.

### 1a. Inner links the owner gave (30 Nov 2026)

```
Setup BACK:
CLASS -> [BACK] -> CHARACTER
AREA  -> [BACK] -> CLASS
READY -> [BACK] -> AREA
READY rows (CLASS, GEAR, DIFFICULTY, AREA): NO pencil. NEW: remove the pencils; the user changes a value with BACK.

EDIT PLAN, a day row:
tap the day, or tap its pencil -> the day expands
[arrow up] / [arrow down]      -> the day moves up / down
[check]                        -> the day collapses
[trash]                        -> confirm dialog (delete this day)

CHALK:
VIBE SELECTION: tap a body part -> sets the body-part filter
GEAR RACK: tap a tool          -> exercise selection (MOVE SELECTION)
[MOVE SELECTION]               -> exercise selection
[DONE]                         -> back to the opener (EDIT PLAN, or HOME)

Exercise pencil (owner's final word, 30 Nov 2026): keep the EDIT sheet.
ACTIVE WORKOUT, exercise card [pencil]  -> EDIT sheet
EDIT PLAN, a move in a day [pencil]     -> EDIT sheet
```

Both links are as the app works now. R1 stays valid: the EDIT sheet is the one entry to edit an exercise.

```
HOME -> [EDIT PLAN] -> EDIT PLAN, with the NEXT UP day expanded      NEW
```
Now the app opens EDIT PLAN with the day that was open the last time (`_lastOpenDay`, lib/views/plan_sheet.dart), or with all days closed.

### 1b. Wanted changes, approved by the owner (30 Nov 2026): R1 to R4

These links are NEW. They replace what the app does now. Each reuses an existing screen; the screen can get small changes.

```
R1  exercise pencil (workout card or plan-day move) -> EDIT sheet
    EDIT sheet (forged move only) -> [edit forged move button] -> FORGE (edit) -> [SAVE] -> EDIT sheet
    Remove: the long press on the move name that opens FORGE.

R2  COPY A PAST DAY card -> [open] -> PAST SESSIONS -> tap a day -> SESSION DETAIL -> [COPY TO TODAY] -> ACTIVE WORKOUT (moves in Today)
    Remove: the card's own day browser (arrows, date, move names).

R3  EDIT PLAN -> [PASTE MY LIST] -> PASTE MY LIST sheet -> [READ IT] -> EDIT PLAN (filled with the read days)
    Remove: the preview in the paste sheet and the USE THIS PLAN button.
    The lines not found show in EDIT PLAN as a note.

R4  profile -> [LOAD BACKUP] -> pick a file -> shared confirm dialog -> load
    Remove: the separate backup dialog.
```

Open points for R1 to R4: see N3, N4, N5 in section 1c.

## 1c. Status on 30 Nov 2026 (after the owner's answers)

Closed by the owner:
- U1. Yes: the EDIT PLAN link on a HOME card expands the day of that card.
- U2. ADD EXERCISE on HOME is the button of the NO PLAN card (as the app has it, D142). No button on the first page.
- U3. The WORKOUT COMPLETE! card closes by itself (now: 3 seconds).
- U5. The profile edit has no READY screen. Confirmed in code: the edit mode of the summary is never opened (`_editing` is never set true in lib/main.dart). Dead code; agents can remove it.
- U6. A body part only filters. A tool (or a move word) opens the exercise selection. Confirmed in code (lib/views/chalk.dart header).
- Unlinked flows: draw them as the app has them now (section 6).

Verified for the owner:
- U7. FORGE IT in FORGE does not go to CHALK now. It plays the ANVIL reveal, then shows the NEW ITEM! card with two exits: FORGE ANOTHER -> CHALK (words kept), or TO TODAY / a tap on the card -> ACTIVE WORKOUT on the new card (CHALK words cleared) (D83).
- U8. D78 (23 Nov) and D83 (24 Nov): "a long-press on a forged card's title edits it (SAVE) or melts it (MELT)". Built. R1 replaces the long press with a button in the EDIT sheet, so R1 changes D83. It needs a new D-number from the owner.

Still unclear (needs the owner's answer):
- N1. Wrong day started. HOME and ACTIVE WORKOUT are one screen: Today empty = HOME, Today with moves = ACTIVE WORKOUT. START WORKOUT puts the day's moves in Today. WORKOUT DONE shows only after the first set. With 0 sets, the only way back to HOME is the trash on each move (one confirm each). Does the owner want one link back (for example a CANCEL button), or is this OK?
- N2. FORGE exit: keep the two exits of the NEW ITEM! card (FORGE ANOTHER -> CHALK, TO TODAY -> workout), or always go to CHALK as the owner said?
- N3. R1 changes D83 (the long press). OK to record a new decision?
- N4. R2: PAST SESSIONS opens in the profile, or as a sheet on HOME? Where does BACK go?
- N5. R3: READ IT finds nothing: the paste sheet stays open with a "nothing found" line? Ask first before READ IT replaces days?

## 1d. Owner's answers, second round (30 Nov 2026)

- History on the workout card: when the exercise has history, the card shows the last session (number of sets, weight and reps) above the SET panel. EXISTS: the card shows the past days of the exercise, one line per day with every set, newest first, at most 5 days (D111, D116).
- N1 closed: NEW button CANCEL in ACTIVE WORKOUT -> HOME (workout not started). My assumption, not the owner's words: it shows while the workout has 0 sets (WORKOUT DONE takes over after the first set), it asks nothing, and the moves leave Today.
- N2 closed: keep the app's exits. FORGE ANOTHER -> CHALK. A tap on the NEW ITEM! card -> back to the opener.
- N3: the owner asked what R1 is. Explained; R1 stays approved. It changes D83 (long press), so the build needs a new D-number.
- N5 closed: READ IT asks first when it overwrites days (confirm dialog). Nothing found: the paste sheet stays open with a "nothing found" line.
- N4 still open: R2, where PAST SESSIONS opens and where BACK goes.
- N6 new: HOME -> NO PLAN card -> ADD EXERCISE -> CHALK -> ADD TO TODAY -> DONE. The owner said this ends on HOME. In the app a Today with moves IS the active workout, so DONE lands on the workout cards. Which one does the owner want?

Phone check (30 Nov 2026): the phone was in use. The app was mid-workout with CHALK open. I sent one tap (DONE in CHALK); then another app was in front, so I stopped. No more taps. The two places are settled from the code: DELETE CHARACTER is on the BODY tab of the profile (`CreateView`, `onDelete`); the NEW ITEM! card has the FORGE ANOTHER button and closes on a tap (hint ADDED TO TODAY).

The flowchart is in screenmap/flowchart.md (source for agents) and screenmap/flowchart.html (view). The check plan is in screenmap/flow-check-plan.md.

## 2. Rules the owner gave

- EDIT PLAN is one screen. Both directions open the same screen. Only the entry state differs.
  - BUILD ME ONE: the days are prefilled with exercises from class and difficulty.
  - I HAVE MY OWN: day 1 only, expanded, with no exercises.
- DONE on EDIT PLAN goes back to READY (not to HOME).

## 3. Findings from the app (code and screenmap/shots)

- All screens and buttons of section 1 exist in the app now.
- READY shows four rows: CLASS, GEAR, DIFFICULTY, AREA. Each row has a pencil. READY also has BACK.
- Gear is not a setup choice. The class sets it (`classGear`, lib/game/chalk.dart, D50). The user can change it later in CHALK with a long press in the gear rack (D89).
- The starter plan uses class, difficulty and gear (`starterCycle`, lib/main.dart). Only exercises that fit the gear go in.
- The profile is saved only on LET'S GO (lib/main.dart).
- An own plan with no moves gives an empty Today (D138).
- The paste sheet has a READ IT button before USE THIS PLAN. The owner did not name it; added as a step.
- ADD EXERCISE is on each expanded day, not only on a new day.
- The plan screen in setup shows the title YOUR PLAN. The flowchart name is EDIT PLAN.
- CHALK (title ADD EXERCISE) has VIBE SELECTION, GEAR RACK, MOVE SELECTION and DONE.
- HOME (workout not started) shows: WHAT'S TODAY?, NEXT UP, the day name, the list of moves, START WORKOUT, an EDIT PLAN link, the XP bar with an arrow (top), and page dots (bottom).
- ACTIVE WORKOUT shows one move per page: the scene, the move name, pencil, trash, star, the tool and muscle tags, the SET panel (KG and REPS with - and +), the day tag (for example FULL BODY A 0/3), and page dots.
- WORKOUT DONE shows in the bottom right corner after the first logged set (shots 54, 55). It is not on the screen before that (shots 20, 43).
- After WORKOUT DONE the app shows a WORKOUT COMPLETE! card (sets and XP) on top of the workout, then HOME. The owner did not name this card; added as a step.
- HOME has no ADD EXERCISE button on its first page. ADD EXERCISE is the last card of the carousel (swipe), and the button of the NO PLAN card on an empty Today (D142, lib/views/workout.dart).
- CHALK has two contexts. From HOME the button is ADD TO TODAY (IN TODAY when the move is there, D82). From EDIT PLAN the move goes into the open day (the card shows IN THE DAY). DONE only closes CHALK.
- FORGE IT is at the end of the CHALK list (also NO SUCH MOVE. FORGE IT? on an empty result). FORGE is a sheet on top of CHALK, with BACK TO ADD EXERCISE and FORGE IT. A forge is 2 taps (lib/views/forge.dart).
- FORGE IT in FORGE needs a MOVE word or a typed move (D83). From HOME it adds the move to Today (D79). From EDIT PLAN the plan day takes the move (lib/store.dart).
- Not checked in code yet: where the app goes after FORGE IT in FORGE (the owner wants CHALK).
- BUILD ME ONE opens EDIT PLAN with the built plan now (D141, `_pickBuilt` in lib/views/setup.dart). I HAVE MY OWN opens the same sheet; an empty plan starts with one open, empty day (`PlanSheet.initState`). So section 2 is how the app works now.

## 3b. Reuse audit (code, 30 Nov 2026)

Goal of the owner: reuse screens as components. One intention = one screen.

Already one screen (keep):
- EDIT PLAN: one `PlanSheet` for BUILD ME ONE, I HAVE MY OWN, HOME's EDIT PLAN link, and the PLAN row of the profile summary.
- EDIT exercise: one `ExerciseEditSheet` for a Today card and for a plan-day move.
- CHALK: one `ChalkSheet` for Today, for a plan day, and for SWAP.
- FORGE: one `ForgeScreen` for a new move and for the edit of a forged move.
- Profile edit: `LifterEditor` reuses the setup views (`CreateView`, `ClassView`, `AreaView`).
- Delete confirm: one `confirmRemove` dialog for move, day, Today card, forged move, delete character.

Reuse candidates (same intention, a second screen):
- R1. Edit of a forged move. On a workout card the pencil opens the EDIT sheet, and a long press on the name opens FORGE (edit). A plan-day move has only the EDIT sheet, with no way to FORGE. Idea: the EDIT sheet is the one entry; for a forged move it has a button to FORGE (edit). Check D78 first.
- R2. COPY A PAST DAY card (`_CopyDay`, lib/views/workout.dart). It has its own browser of past days (arrows, date, move names, COPY). PAST SESSIONS and SESSION DETAIL in the profile show the same days. Idea: one past-day view; SESSION DETAIL gets a COPY TO TODAY button, or the card opens PAST SESSIONS.
- R3. Paste preview (`_PasteSheet`, lib/views/plan_sheet.dart). After READ IT the sheet shows its own preview of the days, then USE THIS PLAN. EDIT PLAN shows days too. Idea: READ IT fills EDIT PLAN directly; the lines not found show there as a note. One tap less.
- R4. LOAD BACKUP confirm (`confirmReplaceBackup`, lib/views/profile.dart). It is its own dialog with the same shape as `confirmRemove` (title, detail, two buttons). Idea: use `confirmRemove`.
- R5 (small). After WORKOUT DONE: the KEEP CHANGES / SAVE AS A PLAN DAY sheet (`showQuestDoneSheet`) is its own two-button sheet. It could be the shared confirm dialog.
- R6 (code only). `PlanSheet` and `_PasteSheet` call `showModalBottomSheet` directly; the other sheets use `showBrutalSheet`.

Not a candidate: the number keypad of the set panel and the letter keyboard of FORGE (different input).

Answers the code gave to open questions:
- Q1: LET'S GO with no plan choice gives the built starter plan.
- Q5: USE THIS PLAN replaces all days.
- Q6: a closed paste sheet changes nothing.
- Q7: CHALK DONE only closes; the move is in the day already.
- Q8: BUILD ME ONE opens the edited built plan again.
- Q9: I HAVE MY OWN keeps its own plan, apart from the built plan. LET'S GO uses the choice tapped last.
- Q16: from HOME, EDIT PLAN closes back to HOME and saves.
- Q17: a move forged from a plan day goes into the plan day.

## 4. Open questions for the owner

Setup:
1. LET'S GO with no plan choice: which plan does HOME get (built plan, or empty Today)?
2. Is difficulty a part of the CLASS screen?
3. Pencils on READY: does each go to its step and then come back to READY?
4. BACK: does it go to the step before on each step?

EDIT PLAN:
5. USE THIS PLAN: does it replace all days, or add the pasted days?
6. Paste sheet closed with no USE THIS PLAN: back to EDIT PLAN with no change?
7. CHALK DONE: back to EDIT PLAN with the exercise in that day?
8. READY, second visit: after an edit, does BUILD ME ONE open the edited plan or a new starter plan?
9. Switch of direction: after an edit of a built plan, does I HAVE MY OWN open empty or keep the edited plan?

Workout:
10. START WORKOUT: is it one tap to the first move, with no other step between?
11. WORKOUT COMPLETE! card: does it close by itself, or with a tap?
12. HOME after the workout: does it show the next day of the plan (NEXT UP), ready to start?
13. Can the user leave ACTIVE WORKOUT with no finish (back to HOME, workout kept)?
14. HOME with an empty Today (own plan, no moves, D138): what does the user see and tap?

HOME, CHALK, FORGE:
15. ADD EXERCISE on HOME: does it stay the last carousel card (swipe), or does the owner want a button on the first page?
16. HOME -> EDIT PLAN -> [DONE]: back to HOME? (From setup, DONE goes to READY.)
17. FORGE opened from EDIT PLAN's CHALK: does the forged move go into the plan day, not into Today?
18. Are ADD EXERCISE, CHALK and FORGE also open from ACTIVE WORKOUT, with the same links?

Latest:
19. Closed: the rule is for the EDIT PLAN link on HOME (NEXT UP day expanded).
Closed by the code or the owner: 2 (difficulty is in the CLASS step), 3, 4, 14 (NO PLAN card), 18 ("+ CHALK" is in the workout).
20-22. Closed: the pencils open the EDIT sheet.
23. READY pencils removed: also in the profile summary (same screen, edit mode), or only in the first setup?
24. CHALK: does a tap on a body part also open the exercise selection, or only a tap on a tool?

## 5. Flows the owner did not present yet

Presented on 30 Nov 2026 (see 1a): F1, F5, and a part of F18.

From the code and screenmap/shots. "Named" = the owner named the screen, but not its inner links.

Setup:
- F1. BACK on each setup step; the pencils on READY (jump to a step and return).
- F2. CHARACTER controls: body type, language EN / RO, the sliders.
- F3. CLASS step: the class cards and the difficulty choice (same step).
- F4. MIGRATE screen (an old save, `MigrateView` in lib/views/setup.dart).

EDIT PLAN (named):
- F5. Open or close a day; day arrows; day name tiles; day trash -> confirm dialog.
- F6. Move pencil -> EDIT sheet; move trash -> confirm dialog; move arrows.

EDIT sheet:
- F7. Variation chips; MOVE EARLIER / MOVE LATER; SWAP -> CHALK; REMOVE -> confirm dialog; DONE.

HOME (named):
- F8. The other HOME cards (swipe): the other plan days, the last day again, COPY A PAST DAY.
- F9. NO PLAN card: its button -> CHALK; MAKE A PLAN -> EDIT PLAN.
- F10. The recap card of the last session (on app start and resume).
- F11. App start for a user with a profile: direct to HOME, no setup.

ACTIVE WORKOUT (named):
- F12. Log a set: the - and + buttons, tap on a number -> keypad sheet, the hit in the scene, XP, level up.
- F13. Swipe between moves; the page dots; "+ CHALK" at the end.
- F14. Move pencil -> EDIT sheet; move trash -> confirm dialog; star (favorite).
- F15. Day tag tap -> REMOVE TODAY dialog.
- F16. Leave the workout with no finish (back, app closed) and come back.
- F17. After WORKOUT DONE: the KEEP CHANGES / SAVE AS A PLAN DAY sheet.

CHALK (named):
- F18. VIBE SELECTION; GEAR RACK (tap a tool, long press turns a tool on or off); MOVE SELECTION and its edit mode; FILTERS; variation chips; REMOVE of a move in Today.

FORGE (named):
- F19. The MOVE / TOOL / PATTERN words, body and muscle, the nickname keyboard; BACK TO ADD EXERCISE; MELT (delete) -> confirm dialog.

Profile (not named at all):
- F20. XP bar arrow -> profile.
- F21. Profile tabs: body, class, area; the summary with SAVE; the PLAN row -> EDIT PLAN.
- F22. PAST SESSIONS -> SESSION DETAIL -> back.
- F23. SAVE BACKUP; LOAD BACKUP (R4).
- F24. DELETE CHARACTER -> confirm dialog -> setup (as a new install).

## 6. As-is links for the flows the owner did not describe (draw them like this)

Source: the code on main (94ffec5) and docs/app-flow.md (v11; older than the plan and quest work, the code wins).
The whole app is one screen with scenes; sheets and dialogs open on top.

```
App start:
open the app -> old-app data?  yes -> UPGRADE scene -> [SAVE BACKUP & UPGRADE] or [NOT NOW] -> next check
             -> profile?       no  -> CHARACTER (setup)
                               yes -> HOME (Today empty) or ACTIVE WORKOUT (Today has moves, same day)
HOME, first open after a training day -> LAST TIME recap card (closes on a tap or after 4 s)

CHARACTER (step 1):
[male] / [female], [EN] / [RO], sliders HEIGHT / WEIGHT / MUSCLE -> the lifter changes live
tap the head -> head panel (SKIN, HAIR, FACIAL HAIR) -> [DONE] -> CHARACTER
[NEXT: CLASS] -> CLASS

CLASS (step 2):
swipe the card or tap a dot -> another class (sets the gear and the default area)
DIFFICULTY slider (6 stops) -> the mode
[NEXT] -> AREA

AREA (step 3):
swipe the card or tap a dot -> another area
[NEXT] -> READY

HOME (Today empty) - a carousel of cards, swipe left / right:
card NEXT UP (next plan day)  -> [START WORKOUT] -> ACTIVE WORKOUT ; [EDIT PLAN] -> EDIT PLAN
cards OR (other plan days)    -> the same two links
card LAST TIME, "... AGAIN?"  (only with no plan) -> [START WORKOUT] ; [MAKE A PLAN] -> EDIT PLAN
card NO PLAN / FREE WORKOUT   -> [ADD EXERCISE] -> CHALK ; [MAKE A PLAN] (no plan) -> EDIT PLAN
card COPY A PAST DAY (only with past days) -> [arrows] another day ; [COPY] -> ACTIVE WORKOUT   (R2 changes this card)
tap the lifter, or the XP bar -> PROFILE

ACTIVE WORKOUT (Today has moves) - one card per move, swipe left / right:
SET panel: [-] [+] KG and REPS ; tap a number -> keypad sheet -> [OK]
tap the object in the scene -> +1 set (XP burst; level up -> LEVEL card, closes by itself) ; hold the object -> -1 set
card [pencil] -> EDIT sheet
card [trash]  -> confirm dialog -> the move leaves Today (last move gone -> HOME)
card [star]   -> favorite on / off
last card ADD EXERCISE, and "+ CHALK" in the dots row -> CHALK
[WORKOUT DONE] (after the first set) -> WORKOUT COMPLETE! card (closes by itself)
     -> Today differs from the plan day: sheet KEEP CHANGES FOR NEXT TIME? [KEEP] / [NOPE]
     -> no plan day:                     sheet SAVE AS A PLAN DAY? [SAVE AS ...] / [NOPE]
     -> HOME
tap the lifter, or the XP bar -> PROFILE (the workout stays, small)
The day tag in the scene (for example PUSH DAY 0/1) has no tap.
Phone back button -> leaves the app. The sets are saved; the same day the app opens on ACTIVE WORKOUT again.

EDIT sheet (from a workout card or a plan-day move):
variation chip        -> changes the variation, the sheet stays
[MOVE EARLIER] / [MOVE LATER] -> changes the order, the sheet stays
[SWAP]                -> (with sets: confirm dialog) -> CHALK; the first pick takes the place
[REMOVE]              -> confirm dialog -> the move goes
[DONE]                -> closes

EDIT PLAN, an open day:
name tiles (FULL BODY, PUSH DAY ...) -> sets the day name; the same tile again clears it
move [arrow up] / [arrow down] -> changes the order
move [pencil] -> EDIT sheet ; move [trash] -> confirm dialog
[ADD EXERCISE] -> CHALK (adds to this day)
close with no DONE (back, swipe down) -> keeps the changes (D137)

CHALK:
body part / WHOLE BODY word -> filter only
tool (tap) -> results ; tool (long press) -> my gear on / off
[MOVE SELECTION] -> move tiles ; a tile -> results ; its [pencil] -> EDIT TILES (hide or show tiles) -> [check]
results: [FILTERS] -> back to the picker ; a word [x] -> drops the word
         variation chips on a card ; [ADD TO TODAY] (or to the day) -> IN TODAY / IN THE DAY, CHALK stays
         [REMOVE] on a card in Today -> confirm dialog
         [FORGE IT] at the end, or NO SUCH MOVE. [FORGE IT] -> FORGE
[DONE] -> back to the opener

FORGE:
MOVE / TOOL / PATTERN slots -> a row of words, or type a word (arcade keyboard)
BODY and MUSCLE chips ; NICKNAME -> arcade keyboard
[BACK TO ADD EXERCISE] -> CHALK
[FORGE IT] (needs a move) -> ANVIL reveal -> NEW ITEM! card -> [FORGE ANOTHER] -> CHALK ; tap / TO TODAY -> ACTIVE WORKOUT
edit mode: [SAVE] -> closes ; [BACK] -> closes ; [MELT] -> confirm dialog -> the move is deleted   (R1 changes the entry)

PROFILE (the workout shrinks to a small tile at the top left):
tabs [BODY] / [CLASS] / [AREA], or swipe up / down -> the setup screen of that property, no BACK / NEXT, saves at once
AREA tab: mark colour buttons
BODY tab: [DELETE CHARACTER] -> confirm dialog -> CHARACTER (setup, as a new install)
[SAVE BACKUP] -> the phone's "Save as"
[LOAD BACKUP] -> pick a file -> confirm dialog -> the data is replaced          (R4 changes the dialog)
session tile -> PAST SESSIONS (list, newest first) -> tap a day -> SESSION DETAIL
[BACK] or phone back: SESSION DETAIL -> PAST SESSIONS -> editor -> HOME / ACTIVE WORKOUT
tap the small workout tile -> HOME / ACTIVE WORKOUT
```

Not opened on a phone for this list. Two places to check on the phone before the final draw: where DELETE CHARACTER sits, and the label of the TO TODAY exit of the NEW ITEM! card.
