# Baseline: PUMPLEX today

Date: 13 Dec 2026. Code: `origin/lifting-buddy` at `a3c6909`. This is `main` plus the lifting-buddy build
(`main` has 2 newer commits, both only in `CLAUDE.md`). All counts come from the code. Nothing ran on a phone.
Paths are relative to `lib/`.

## 1. Headline numbers

| Measure | Today | Target (map) |
|---|---|---|
| Screens + sheets | **17** (10 screens, 7 sheets) | half: about 8 |
| Confirm dialogs (different questions) | 9 | |
| Overlays that take a tap | 3 | |
| Taps to first set, new player | **9** (4 setup + 5) | |
| Taps to first set, returning, with a plan | **2** (1 if a workout is open) | 1 |
| Taps to first set, returning, no plan, with history | **2** (1 if open) | 1 |
| Taps to first set, returning, no plan, no history | **5** | 1 |
| Setup steps | 4 (no required choice, no typing) | |
| Game rules a player could learn | 63 | |
| Button labels | 54, plus 6 tab labels | |
| Tags and bursts | 31 | |
| Game terms | 36 | |
| Distinct English words on screen (no exercise names) | 556 | |
| i18n keys (en) | 1022, of which 96 are dead | |

Numbers after the Buddy hub build: see section 10.

Counting rule: a screen is a full page or full-screen state with its own controls. A sheet is one bottom-sheet
content. Tabs and modes of one place are one row. HOME and ACTIVE WORKOUT are one widget, so one row (count 18 if
you count them as two). Not counted: snackbars, XP bursts, the welcome burst, the coach bubble, the phone's own
file screens. S1 (old-app upgrade) goes away with the map's decision, which leaves 16.

## 2. Screens, sheets, dialogs, overlays

### Screens

| Id | Screen | Where in code | How the player gets there |
|---|---|---|---|
| S1 | OLD SAVE upgrade | views/setup.dart:1260 | App start with old-app data |
| S2 | CHARACTER (setup step 1) | views/setup.dart:181 | First start, or after DELETE CHARACTER |
| S3 | Head editor (SKIN, HAIR, BEARD) | views/head_editor.dart:326 | Tap the head on S2 or on the profile BODY tab |
| S4 | CLASS and difficulty (step 2) | views/setup.dart:511 | NEXT on S2 |
| S5 | STARTING AREA (step 3) | views/setup.dart:971 | NEXT on S4 |
| S6 | READY? (step 4, read only) | views/setup.dart:1156 | NEXT on S5 |
| S7 | HOME / workout | views/workout.dart:61 | App start with a profile |
| S8 | Profile (tabs BODY, CLASS, AREA) | views/lifter_editor.dart:158 | Level bar, or tap the lifter |
| S9 | Past sessions | views/profile.dart:23 | LAST SESSION tile on S8 |
| S10 | One session | views/profile.dart:119 | A row on S9 |

### Sheets

| Id | Sheet | Where in code | How the player gets there |
|---|---|---|---|
| H1 | ADD EXERCISE (chalk) | views/chalk.dart:52 | HOME cards, plan day, swap on H3, back from FORGE |
| H2 | FORGE / EDIT MOVE | views/forge.dart:50 | FORGE IT on H1; name of a forged move on H3 |
| H3 | Exercise EDIT | views/exercise_edit.dart:24 | Pencil on a move card or a plan move |
| H4 | YOUR PLAN | views/plan_sheet.dart:26 | EDIT PLAN or MAKE A PLAN on HOME |
| H5 | Day name | views/plan_sheet.dart:183 | Tap a day name on H4 |
| H6 | Number keypad | views/set_log.dart:163 | Tap KG or REPS on a move card |
| H7 | KEEP CHANGES? / SAVE AS A PLAN DAY? | views/quest_done.dart:17 | After FINISH |

### Dialogs

D1 finish the workout (main.dart:479). D2 cancel the workout (views/workout.dart:322). D3 remove a move
(views/workout.dart:1096, views/chalk.dart:1141). D4 remove a day (views/plan_sheet.dart:122). D5 remove from a day
(views/plan_sheet.dart:283). D6 replace the plan (views/plan_sheet.dart:160). D7 melt a forged move
(views/forge.dart:601). D8 delete everything (main.dart:230). D9 load a backup (views/profile.dart:303).

### Overlays

O1 LEVEL card (views/intro.dart:37). O2 WORKOUT COMPLETE card (main.dart:497). O3 forge reveal (views/forge.dart:624).

## 3. Taps from app open to the first logged set

A logged set is one press of DONE - YOUR TURN. It needs no weight and no reps.

**New player (9).** NEXT: CLASS, NEXT: STARTING AREA, NEXT: READY?, LET'S GO!!!, ADD EXERCISE, ADD TO TODAY, DONE,
START WORKOUT, DONE. A welcome burst (2.6 s) plays after LET'S GO; taps go through it. A plan first
(MAKE A PLAN, BUILD A PLAN, DONE) gives the same count.

**Returning, with a plan.** START WORKOUT, DONE (2). Another day is 1 more tap or swipe. With an open workout the
app opens on it: DONE (1). There is no rest day and no weekday rule.

**Returning, no plan.** With history, HOME shows LAST TIME first: START WORKOUT, DONE (2). Other moves: 6 gestures.
With no history and nothing picked: ADD EXERCISE, ADD TO TODAY, DONE, START WORKOUT, DONE (5).

**Second set.** 1 tap. A new player's first set always raises the level (60 XP, level 2 needs 25). The LEVEL card
covers DONE until a tap or 2.6 s.

**End a workout.** FINISH and confirm (2 taps), then a 3 s card (a tap skips it), then sometimes H7 (1 tap).

**Old-app data** adds 1 tap (NOT NOW) on every app open. The map cuts this.

## 4. Setup steps

| Step | Asks | Default without a tap |
|---|---|---|
| 1 CHARACTER | sex, language, sound, height, weight, muscle, head | male, phone language, 1.75 m, 125 kg, muscle 50, brown crop hair |
| 2 CLASS | class, difficulty (6 stops) | Scrapper, Sofa |
| 3 AREA | area | the area of the class (Rustbelt for Scrapper) |
| 4 READY? | nothing | |

Setup asks for no plan. The profile saves only at LET'S GO. LOAD BACKUP is not reachable from setup.

## 5. Capabilities and where they live

"Ids" refer to section 2. Two or more ids mean two or more places for one job.

### Setup, lifter, character

| Capability | Held by |
|---|---|
| Upgrade or skip old-app data | S1 |
| Pick sex, language, sound, height, weight, muscle | S2, S8 BODY |
| Pick skin, hair, hair colour, facial hair (tap a part, swipe for the next look) | S3 (from S2 or S8) |
| Pick class (sets outfit and gear) | S4, S8 CLASS |
| Pick difficulty | S4, S8 CLASS |
| Pick area | S5, S8 AREA |
| Pick mark colour (locked by level) | S8 AREA; SEE IT on O1 |
| Start the game | S6 |
| Delete the character | S8 BODY, D8 |

### Workout

| Capability | Held by |
|---|---|
| Browse the cards (swipe, dots, NEXT MOVE) | S7 |
| Start a plan day, or repeat the last session | S7 |
| Pick moves and start a free workout | S7, H1 |
| Log a set (DONE - YOUR TURN) | S7 |
| Add a planned set row (ONE MORE SET; no control removes it) | S7 |
| Undo the newest set of the shown move | S7 |
| Read a tip or the history of the move (TIP, HISTORY) | S7 |
| Set weight (two dials) and reps (ruler) | S7 |
| Type weight or reps | H6 |
| Edit a set of today (weighted moves only) | S7 set rows |
| Tap a critter in the scene | S7 |
| Cancel the workout | S7 EXIT, D2 |
| Finish the workout | S7 FINISH, D1 |
| Keep changes in the plan day, or save as a plan day | H7 (only after FINISH) |
| Close the level or finish card | O1, O2 |

### Exercises

| Capability | Held by |
|---|---|
| Add a move to the workout or picked list | H1 |
| Add a move to a plan day | H1 from H4 |
| Filter by body part (FOCUS) | H1, H4 |
| Filter by word chips (drop a word; words come from swap or FORGE) | H1 |
| Set my gear | H1, H4 |
| Pick a variation | H1, H3 |
| Swap a move | H3, then H1 |
| Reorder moves | H3 (today, plan), H4 arrows (plan) |
| Remove a move | H3, H1 card (no sets yet), H4 trash |
| Forge a new move (own words, tool, nickname, body, muscle) | H2 |
| Edit or melt a forged move | H2 (from H3), D7 |

### Plan

| Capability | Held by |
|---|---|
| Open the plan (only with no open workout; not from setup or profile) | S7, H4 |
| Build a plan | H4, D6 |
| Add, delete, reorder, open a day | H4, D4 |
| Rename a day | H5 |
| Add, remove, reorder, edit a plan move | H4, H1, H3 |

### Profile, history, data

| Capability | Held by |
|---|---|
| Open the profile, switch tabs | S8 |
| See past sessions and one session (read only) | S9, S10 |
| Save a backup | S8, S1 |
| Load a backup | S8, D9 |
| Phone back (one step up; leaves the app from setup and workout) | all |

### Passive features (no control)

XP, critical sets, levels and titles, area stamps, the buddy coach lines, scenes and critters, sound.

### Not in the app

Rest timer, text search, favorites in the UI (store code only), edit or delete a past session, delete one chosen set,
rest days, streaks, achievements.

## 6. Rules

The 63 rules group like this. File: `game/rules.dart` unless named.

| Group | Count | Content |
|---|---|---|
| XP | 11 | See the list below |
| Levels, titles, colours | 4 | XP curve; 10 titles at levels 1, 3, 6, 10, 15, 20, 25, 30, 40, 50; 5 mark colours at 1, 5, 10, 15, 20; level-up card |
| Modes, classes, areas | 8 | 6 modes; 4 classes; 5 areas |
| Streaks, rest days, day rule | 3 | No streak; no rest day; a session belongs to its start day |
| Session open and close | 7 | Only START WORKOUT opens; FINISH and EXIT ask; 0 sets are not saved |
| Logging | 8 | DONE is the only way to log; prefill from last time; UNDO; ONE MORE SET |
| Plans | 10 | 7 days, 12 moves a day; next day follows the last finished one; BUILD A PLAN |
| Coach lines | 6 | `game/buddy.dart` |
| Forge and data | 6 | Move word needed; MELT deletes sets and XP; backup replaces data |

**XP rules** (the core of ticket 06):

1. A set gives 10 XP before the mode rate.
2. Mode rate: Sofa 1.0, Warm-up 1.2, Sweat 1.4, Pain 1.6, Brutal 1.8, Nightmare 2.0.
3. An unloaded move pays at most the rate of its hidden score (1 to 6). No screen says this.
4. A loaded move pays the full mode rate.
5. Only the first 10 sets of one move in a session give XP. All variations share this cap.
6. A set past the cap shows "+1 SET / 0 XP".
7. The first set of each session gives +50 XP.
8. Critical set: 8% chance, 3 times the XP.
9. A session keeps its mode. A later change does not change old XP.
10. Removed, undone or cancelled sets take their XP back. The level can fall.
11. Each old-app day gives 150 XP (cut with the upgrade).

**The mode also changes the plan:** moves per day (3, 3, 4, 5, 6, 8), the split (A/B, upper/lower, push/pull/legs;
Scrapper is always A/B) and the variations (`game/plan.dart`).

## 7. Words

**Button labels (54).**
- Setup: BACK, NEXT, NEXT: CLASS, NEXT: STARTING AREA, NEXT: READY?, SAVE, LET'S GO!!!, NOT NOW, SAVE BACKUP & UPGRADE, DELETE CHARACTER.
- Backup and confirms: DELETE, SAVE BACKUP, LOAD BACKUP, LOAD, CANCEL, REMOVE, REPLACE, KEEP.
- Sound: SOUND ON, SOUND OFF.
- Home and plan: START WORKOUT, ADD EXERCISE, EDIT PLAN, MAKE A PLAN, BUILD A PLAN, + ADD DAY.
- Workout: DONE - YOUR TURN, UNDO, TIP, HISTORY, NEXT MOVE, ONE MORE SET, EXIT, FINISH.
- After workout and level: CANCEL WORKOUT, NOPE, SAVE AS {kind}, SEE IT.
- Edit and search: MOVE EARLIER, MOVE LATER, DONE, ADD TO TODAY, IN TODAY, ADD TO DAY, IN THE DAY.
- Forge and keyboard: FORGE IT, MELT, + TYPE THE MOVE, + TYPE THE TOOL, + TYPE THE PATTERN, BACK TO ADD EXERCISE, OK, DEL, SPACE.

**Tabs (6).** BODY, CLASS, AREA, SKIN, HAIR, BEARD.

**Tags and bursts (31).** Level: LVL n, LEVEL n, NEW TITLE, NEW MARK COLOUR. Set: +n XP, FIRST SET!, CRITICAL!,
+1 SET / 0 XP, -1 SET, and 5 area stamps. Workout: WORKOUT STARTED!, WORKOUT COMPLETE!, NEXT UP, OR, LAST TIME,
NO PLAN. Forge: NEW ITEM!, RARE · NEW WORD, COMMON · MIX, FORGED BY YOU, TYPED, EDIT MOVE. Setup and history:
Your path's home, Step 4 of 4, Old save found, YOUR PLAN, BETA.

**Names.** 6 modes, 10 titles, 4 classes, 5 areas, 5 mark colours, 2 forge rarities, 8 plan day kinds, 6 body parts,
16 muscles, 10 modifier rows with 91 chips. Exercises: 144 moves, 533 variants.

**Game terms (36).** XP, level, title, critical, first set, mode, difficulty, class, path, gear, loadout, tool, area,
mark colour, set, working set, rep, workout, session, plan, day, move, exercise, variation, focus, forge, melt,
carve, anvil, typed, rare, common, history, tip, backup, lifter/character.

**Joke and flavour keys:** 25, of which 6 show (`levelup.1-5`, `sessions.empty2`) and 19 are dead.

### Two words for one thing

| Idea | Words in use |
|---|---|
| One training | workout, session, "quest" (code) |
| Delete | REMOVE, DELETE, MELT, trash, CANCEL (deletes a session), UNDO |
| Leave a workout | EXIT (sign), CANCEL (dialog) |
| A movement | exercise, move, variation |
| Equipment | gear, equipment, tool, loadout, load |
| Hardness | mode, difficulty |
| Character | character, lifter, body |
| Make a move | forge, carve, anvil, mix |

One word, two meanings: DONE (close a sheet, and log a set), DAY (plan day, calendar day), LOAD (backup, modifier),
SAVE (body, backup, plan day, forged move), BODY (editor tab, body part), Sweat (mode, and a title).

## 8. Defects found (not fixed here)

1. The forge card says "XP PER SET: LIKE ANY MOVE" (views/forge.dart:1034). A forged move pays at most 1.2
   (game/forge.dart:345). The text is false from Sweat up.
2. A forged move with a typed tool logs weight, but never gets the loaded XP rate (store.dart:1695). Intent unknown.
3. The default body weight is 125 kg (game/rules.dart:144).
4. ONE MORE SET adds a row that no control removes (from code, not tried).
5. Dead code: favorites, `selectExercise`, `undoNewestSet`, the `sideQuest` code, 96 i18n keys.
6. `screenmap/flowchart.md` is older than the code (for example, READY has no plan buttons now).

## 9. Limits

- No phone run. Not checked: if ADD TO TODAY shows without a scroll at 360 x 780 dp (if not, add 1 gesture).
- "Dead" means a code search found no use.
- The counts of rules and terms depend on judgement. Use the same lists to measure the new design.

## 10. Buddy hub delta (main c1f3251)

Source: `git diff a3c6909 c1f3251 -- lib assets/i18n` and D271-D283, D373 in `docs/decisions.md`. Same counting rules
as sections 1 to 9. Nothing ran on a phone. Paths are relative to `lib/`.

### Headline numbers

| Measure | Before (7fa417a + lifting-buddy) | Now (c1f3251) |
|---|---|---|
| Screens + sheets | 17 (10 screens, 7 sheets) | **17** (10 screens, 7 sheets). S7 has 3 states now (see below) |
| Confirm dialogs (different questions) | 9 | **10** (+ REMOVE SET n?) |
| Overlays that take a tap | 3 | **2** (WORKOUT COMPLETE card is gone) |
| Taps to first set, new player | 9 (4 setup + 5) | **9** (4 setup + 5) |
| Taps to first set, returning, with a plan | 2 (1 if a workout is open) | **2** (1 if a workout is open) |
| Taps to first set, returning, no plan, with history | 2 (1 if open) | **3** (1 if open) |
| Taps to first set, returning, no plan, no history | 5 | **5** |
| Setup steps | 4 | **4** (no change) |
| Game rules a player could learn | 63 | **71** (judgement) |
| Button labels | 54, plus 6 tab labels | **58**, plus 6 tab labels |
| Tags and bursts | 31 | **30** |
| Game terms | 36 | **38** (judgement) |
| Distinct English words on screen (no exercise names) | 556 | **564** (about) |
| i18n keys (en) | 1022, of which 96 are dead | **1065**, of which **97** are dead (about) |

Count rule for S7: HOME, ACTIVE WORKOUT and the new results state are one widget (`WorkoutView`), so one row. Count
18 if you count HOME and workout as two, 19 if you count the results state as a third.

### Screens, sheets, dialogs, overlays

- S7 has a third state: the results state after FINISH with sets (D281; views/workout.dart:63, `resultId`; set in
  main.dart:268 and main.dart:519). It is not a new screen. It shows the world lit, the bubble lines, a result card
  (day, sets, moves, XP) and the bar BACK HOME / SEE SESSION. It stays until BACK HOME, SEE SESSION, phone back
  (main.dart:722) or another scene.
- S7 HOME is now a day ladder (D272; views/day_ladder.dart:26): one open card, other days as thin rows. It is not
  a swipe carousel any more. The workout card has no dots (a "n / m" counter, D277).
- SEE SESSION opens the profile (S8) on one session (S10) at once (main.dart:285). A new way to S10. S9 is skipped.
- The lifter no longer opens S8 (D279). Only the level bar does (main.dart:752). Before: level bar or lifter tap.
- New dialog D10: REMOVE SET n? (views/workout.dart:285, the shared `confirmRemove`). It asks after a hold on a done
  set row (D278).
- Gone: O2 WORKOUT COMPLETE card (3 s, tap skips; was main.dart:497). Its title now shows in the sign strip of the
  results state (views/workout.dart:908), which takes no tap.
- H4 YOUR PLAN has a new door: PLAN DAY on the NEW WORKOUT bar opens it on an empty or new day (D273;
  views/plan_sheet.dart:26, 106). H1 ADD EXERCISE has a new door: JUST TODAY (bar and NO PLAN card). The HOME
  ADD EXERCISE button is gone.
- H7 is now before the results state, not after a 3 s card (main.dart:514).
- Line moves in section 2: S7 workout.dart:63. D1 main.dart:497. D2 workout.dart:404. D3 workout.dart:1361
  (chalk.dart:1141 same). D4 plan_sheet.dart:141. D5 plan_sheet.dart:302. D6 plan_sheet.dart:179. D7 forge.dart:575.
  D8 main.dart:231. O3 forge.dart:598. H5 plan_sheet.dart:202. H6 set_log.dart:173. Others same.

### Taps from app open to the first logged set

A logged set is one press of LOG SET (was DONE - YOUR TURN). Needs no weight and no reps.

- **New player (9).** NEXT: CLASS, NEXT: STARTING AREA, NEXT: READY?, LET'S GO!!!, JUST TODAY (was ADD EXERCISE;
  the NO PLAN card, workout.dart:623), ADD TO TODAY, DONE (closes H1), START WORKOUT, LOG SET. Same count.
  A plan first (MAKE A PLAN, BUILD A PLAN, DONE) then START WORKOUT, LOG SET: same count.
- **Returning, with a plan (2).** START WORKOUT, LOG SET. Today's day is open (D272). Another day is 1 tap on its
  row (before: 1 tap or swipe). Open workout: LOG SET (1).
- **Returning, no plan, with history (3, was 2).** HOME opens on the NO PLAN card and START WORKOUT is off there
  (workout.dart:568: `onStart` is null with no picked moves). The player taps the LAST TIME row, then START
  WORKOUT, then LOG SET. D274 says "LAST TIME under it" on purpose. It is 1 tap worse than before. Open workout:
  LOG SET (1).
- **Returning, no plan, no history (5).** JUST TODAY, ADD TO TODAY, DONE, START WORKOUT, LOG SET. Same count.
- **Second set.** 1 tap, as before. O1 LEVEL card still covers the button until a tap or 2.6 s.
- **End a workout.** FINISH and confirm (2 taps), then H7 (1 tap, sometimes), then the results state. Then 1 more
  tap (BACK HOME) or phone back to reach HOME. Before: 2 taps, a 3 s card, H7. So 3 taps now (4 with H7), before 2
  (3 with H7). FINISH with 0 sets goes to HOME at once (D281).
- Not checked: if JUST TODAY and ADD TO TODAY show at 360 x 780 dp without a scroll (as in section 9).

### Capabilities that moved, were added, or were removed

Moved:
- Log a set: the big button reads LOG SET (D275; dialogue_bar.dart:81). "Done" now means only closing a sheet.
- Undo the newest set: UNDO plate under the scene (D280; workout.dart:854), not in the bar.
- TIP: no button. A tap on the Buddy gives the next TIP and ends the lift animation (D279; workout.dart:341).
- HISTORY of a move: a tap on the "LAST ... · HISTORY" line in the open set row (set_rows.dart:55; D277). The word
  HISTORY is also a HOME bar button now, for the day (see added).
- ONE MORE SET: the "+ ONE MORE SET" row at the end of the ladder (set_rows.dart:304; D277).
- NEXT MOVE: still in the bar. The bar is one row, NEXT MOVE left and LOG SET right (D276).
- Start a plan day, or repeat the last session: the day ladder rows and START WORKOUT (workout.dart:568). LAST TIME is
  a day row, not a button (D273).
- Pick moves and start a free workout: NEW WORKOUT then JUST TODAY, or JUST TODAY on the NO PLAN card, then START
  WORKOUT. The picked moves show on the NO PLAN card (free card, "FREE WORKOUT").
- Open the plan: EDIT PLAN (opens the open day), MAKE A PLAN (NO PLAN card), PLAN DAY (new day). 3 doors, was 2.

Added:
- Open any day in place on HOME (tap a row; the open card folds the others) (D272).
- Facts from the Buddy on HOME: next day, move count, time since last, last sets, last top set per move. A tap on the
  Buddy gives the next fact (D271, D279; buddy.dart:174 `hubFacts`).
- HISTORY on HOME bar: a bubble line with the count and last date of the open day (D273; buddy.dart:215).
- NEW WORKOUT on HOME bar: a question (PLAN DAY / JUST TODAY / BACK) (D273; dialogue_bar.dart:59).
- Results state after FINISH: sets against last time, new best weights, next plan day, XP (D281, D282;
  buddy.dart:232, coach_bubble.dart `resultLinesFor`). BACK HOME and SEE SESSION.
- Remove one chosen set: hold a done row, confirm (D278; workout.dart:284, store.dart:1708). Section 5 said this
  was not in the app.
- Copy a planned set: tap a ghost row, the dials take its values (D278; workout.dart:324).
- A bodyweight move shows only the reps slider, unless Weighted or a weight was logged (D373; set_log.dart:39).

Removed:
- The lifter tap to the profile (D279).
- The card dots and a tap on a dot to jump (D277). Swipe and NEXT MOVE stay.
- The O2 card and the NEXT UP and OR tags on HOME (the cards no longer swipe side by side).
- The HOME ADD EXERCISE button (JUST TODAY replaces it).
- Not changed: "Tap a critter in the scene" and "Edit a set of today" (still for weighted moves).

### Rules

71 rules (was 63; judgement, same style as section 6).

| Group | Before | Now | What changed |
|---|---|---|---|
| Session open and close | 7 | 7 | The 3 s card rule goes. A results state rule comes: it follows FINISH with sets and ends on BACK HOME (D281) |
| Logging | 8 | 11 | "DONE is the only way" is now LOG SET. New: hold a done row removes it (D278); tap a ghost row copies it (D278); a bodyweight move has only reps (D373) |
| Plans | 10 | 11 | PLAN DAY adds or opens an empty day, with the 7-day limit (D273) |
| Coach lines | 6 | 10 | HOME facts only, no remark (D271); a Buddy tap steps the fact (D279); HISTORY line on HOME (D273); results line with a count against last time and a new best weight (D282) |
| XP, levels, modes, streaks, forge | unchanged | unchanged | `game/rules.dart` and `game/forge.dart` have no diff |

### Words

- Button labels 58 (was 54). Gone: TIP (as a button), DONE - YOUR TURN (now LOG SET), ONE MORE SET (now + ONE MORE
  SET). New: NEW WORKOUT, PLAN DAY, JUST TODAY, BACK HOME, SEE SESSION (en.json:708-724). HISTORY moves from the
  workout bar to the HOME bar. BACK is reused in NEW WORKOUT's question. The LAST ... · HISTORY line and
  the + ONE MORE SET row are taps on rows; counted as the renamed HISTORY and ONE MORE SET.
- Tags and bursts 30 (was 31). Gone: NEXT UP, OR (en.json keys removed). New: TODAY (pink tag, workout.dart:655).
  WORKOUT COMPLETE! stays, now the strip title of the results state. Not counted: the card meta lines "n MOVES" and
  "LAST {date}" (buddy.hub.moves, buddy.hub.last), and "+n XP" in the result card meta.
- Game terms 38 (was 36). New: log (LOG SET), best (the new best weight line). "tip" now shows only as the Buddy
  tap label for screen readers and in cue text.
- Distinct English words about 564 (was 556). New: ago, far, fewer, instead, log, so, than, yesterday. None lost.
  This is a delta on live en.json values; the baseline method of 556 is not repeatable by code, so +8 is firmer
  than 564.
- i18n keys en 1065 (was 1022; +53 added, 10 removed). Dead keys: `recap.line` is newly dead (the O2 card line).
  With the same code search that gave 96 the count is 97. Same for ro.json (same key lists).
- Two words for one thing, new: FREE WORKOUT (card title), NO PLAN (tag) and JUST TODAY (button) are the same idea.
  LOG SET against "+1 SET" and "SET" in the rows. WORKOUT COMPLETE! and SEE SESSION: workout and session again.
  TODAY (plan pointer tag) against JUST TODAY, ADD TO TODAY, "Today" (the picked list). HISTORY (HOME day line),
  HISTORY (move line), and past sessions in the profile: three things with one word.
- One word, two meanings: DONE no longer logs a set. Only closes a sheet. HISTORY gained a second meaning (see above).

### New defects (not fixed here)

1. Returning with no plan: HOME opens on NO PLAN with START WORKOUT off. LAST TIME is under it as a thin row. The
   dimmed button gives no hint. One more tap than before (workout.dart:568; D274).
2. Hold on a done row (remove one set) has no visible control or hint. Only the dialog shows after it. Section 5
   says this could be found only by trying (workout.dart:984).
3. Stale doc text: the header of `views/workout.dart` (lines 1-26) still says "TAP THE OBJECT = one working set",
   dots and "+ CHALK". `views/dialogue_bar.dart` and `views/set_rows.dart` headers say DONE and ONE MORE SET. The
   `SetLadder` comment in set_rows.dart (about line 160) has a literal `\n` in it. `quest_done.dart` header says
   "after the card". `screenmap/flowchart.md` is older still (defect 6 above).
4. The bubble text of `buddy.hub.other` hard-codes "START WORKOUT" (en.json:686). A change to that label would
   leave the text wrong. Same in ro.json.
5. Defect 1 in section 8 moved to views/forge.dart:1008 (text and fact unchanged). Defect 4 (ONE MORE SET row has no
   remove control) holds. Defect 5 gains `recap.line`.
6. Not traced: how XP is taken back when a set in the middle is removed (store.dart:1708). Rule 10 says removed sets
   take their XP back. Check with a test before the new design relies on it.
