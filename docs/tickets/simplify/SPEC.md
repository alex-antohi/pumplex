---
title: "Spec: a massively simpler PUMPLEX"
labels: [ready-for-agent]
status: open
created: 2026-12-13
---

# Spec: a massively simpler PUMPLEX

Date: 13 Dec 2026. Decisions D374–D435 (D422–D435 from the Fable advisor review, owner "yes to all") (`docs/decisions.md`). Map: [MAP.md](MAP.md) (10 closed tickets).
Baseline: [baseline.md](baseline.md) (section 10 is `main` at `c1f3251`). Terms: `GLOSSARY.md`.
Prototype of the whole app: `docs/moodboard/simplify/new-screen-map.html`. Part prototypes in the same folder:
`one-home.html` (layout A), `one-exercise-editor.html` (layout A), `setup-to-first-set.html`, `profile-shape.html`,
`rules-and-words.html`.

## Problem Statement

PUMPLEX does a lot, and the player pays for it in screens, taps and words. On `main` (`c1f3251`) the app has
17 screens and sheets, 10 confirm dialogs, 71 game rules and about 564 words on screen.

- A new player taps 9 times before the first logged set. A returning player taps 2 or 3 times.
- HOME has three states (hub, active workout, results). START WORKOUT, FINISH and CANCEL each have a job, and two of them ask first.
- Six sheets change exercises: CHALK, FORGE, EDIT, YOUR PLAN, the day-name sheet and KEEP CHANGES / SAVE AS A PLAN DAY?.
  The same job (remove, move, swap) has two or three places.
- Setup has 4 steps, and 2 of them (AREA, READY?) only confirm defaults.
- The profile has a small workout tile, a last-session tile that swaps the editor, tabs and a flick.
- XP has 11 rules. Some are hidden (a score cap, a mode rate), and one breaks a promise on screen (a forged exercise does not pay "like any move").
- Two or more words mean one thing (move / exercise, session / workout, difficulty / mode, lifter / character / body, equipment / gear / tool).
- The save carries old formats, old XP events and an upgrade scene for data that no longer needs to load.

## Solution

One home, three exercise sheets, a 2-step setup, a profile with one tab row, fewer rules and one word for one thing.
Every capability stays. The fun and the character stay: the Buddy, classes, areas, modes, XP bursts, FIRST SET!,
CRITICAL!, levels, titles, mark colours, FORGE with its reveal, the lifter and head editors, and the sound.

| Measure | Before (`c1f3251`) | After |
|---|---|---|
| Screens + sheets | 17 (10 + 7) | 10 (6 + 4) |
| Confirm dialogs | 10 | 7 |
| Taps to the first set: new player | 9 | 3 |
| Taps to the first set: returning, plan / history / nothing | 2 / 3 / 5 | 1 / 1 / 2 |
| Taps to end a workout | 3–4 | 2 |
| Setup steps | 4 | 2 |
| XP rules | 11 | 5 |

- **Home**: the open day card always shows its set ladder and the bar NEXT | LOG SET. The first LOG SET starts the
  workout. FINISH is the only exit, with SAVE / DISCARD / KEEP GOING. The day ladder is the plan.
- **Exercises**: CHALK adds and makes (FORGE is a page in it). EDIT changes one exercise. DAY changes one day.
- **Setup**: CHARACTER, then CLASS with MODE and LET'S GO!!!. LET'S GO builds the plan.
- **Profile**: BACK, then BODY | CLASS | AREA | WORKOUTS.
- **Rules**: 10 XP a set in every mode. The modes shape only the plan.
- **Save**: XP comes from the sets. The backup is complete and loads all or nothing.

## User Stories

### Home and the workout

1. As a returning lifter with a plan, I want the app to open on today's plan day with its set ladder, so that LOG SET is my first and only tap (D374, D375).
2. As a lifter, I want my first LOG SET to start the workout, so that I never press START first (D374).
3. As a lifter, I want nothing saved before my first set, so that opening the app and looking around leaves no empty workout (D374).
4. As a lifter with an open workout, I want the app to open on it, so that I carry on where I stopped (D375).
5. As a lifter with no plan but a past workout, I want the app to open on LAST TIME with its exercises and last values, so that I log a set in 1 tap (D375).
6. As a lifter with no plan and no history, I want an empty card with BUILD A PLAN and ADD EXERCISE, so that I see my two ways to start (D375, D389).
7. As a lifter, I want the other plan days as thin rows under the open card, so that I can pick another day with one tap before my first set (D375).
8. As a lifter, I want the day rows to fold away after my first set, so that the workout screen stays calm (D375).
9. As a lifter, I want the bar to be NEXT and LOG SET all the time, so that the big button is always in the same place (D379, D413).
10. As a lifter, I want FINISH on the exit sign only while a workout is open, so that I see it only when it has a job (D376).
11. As a lifter, I want FINISH to ask SAVE, DISCARD or KEEP GOING, so that one exit covers both ways to end (D376).
12. As a lifter, I want DISCARD to remove the workout's sets and their XP, so that a mistake leaves no trace (D376).
13. As a lifter, I want a workout with no new set for 4 hours to be saved at the next app open, so that a forgotten FINISH does not block me (D377).
14. As a lifter, I want the Buddy to give my result line once after an auto-save, so that I still see what I did (D377).
15. As a lifter, I want SAVE to take me straight to the next plan day, with the result lines in the bubble, so that I do not tap through a results screen (D378).
16. As a lifter, I want the result lines to name a new best weight, so that a record still feels like a win (D378, D282).
16a. As a lifter, I want the result lines to stay until my next tap on the Buddy or my next set, so that I can read them (D430).
16b. As a lifter with a plan, I want the LAST TIME row to stay on the ladder, so that I can repeat my last workout (D434).
17. As a lifter, I want UNDO of my only set to end the workout with no trace, so that one wrong tap does not leave a workout open (D380).
18. As a lifter, I want a tap on the Buddy to cycle facts, with HISTORY as one of them, so that the past is one tap away without a button (D379).
19. As a lifter, I want my first set to show only its own burst (FIRST SET!), so that no WORKOUT STARTED! burst gets in the way (D381).

### Exercises and the plan

20. As a lifter, I want one ADD EXERCISE sheet (CHALK) that also lets me forge a new exercise, so that adding and making are in one place (D384).
21. As a lifter, I want FORGE IT to play the anvil reveal and then close the sheet with the new exercise on my card, so that I go straight back to training (D385).
22. As a lifter, I want a tap during the reveal to skip it, so that the fun never blocks me (D385).
23. As a lifter, I want the pencil on an exercise to open one EDIT sheet with the variant, SWAP, MOVE EARLIER / LATER and REMOVE, so that every change to one exercise is in one place (D384).
24. As a lifter, I want SWAP to open CHALK with the exercise's words, so that I find a near match quickly (D384).
25. As a lifter, I want to edit a forged exercise, or MELT it, from its EDIT sheet, so that I do not hunt for a forge screen (D384, D392).
26. As a lifter, I want the MELT question to count the sets and the plan days that use the exercise, so that I know what goes (D392).
27. As a lifter, I want the day ladder to be my plan, so that I change a plan day on its own card and need no plan sheet (D386).
28. As a lifter, I want a change on a plan day's card to change the plan day at once, also during a workout, so that there is one rule and no KEEP CHANGES question (D387).
29. As a lifter, I want REMOVE or SWAP of an exercise with sets today to keep its card (NOT IN THE PLAN) with those sets until FINISH, so that the plan change costs me no logged work (D387, D423).
29a. As a lifter, I want an empty plan day to show as a row marked EMPTY, so that I can fill it or remove it (D426).
30. As a lifter, I want DISCARD to keep my plan edits, so that I throw away only the sets (D387).
31. As a lifter, I want a + NEW WORKOUT row at the end of the ladder that asks PLAN DAY, JUST TODAY or BACK in the bar, so that I make a new day or a one-off workout from one door (D388).
32. As a lifter, I want PLAN DAY to add an empty day and open CHALK, so that I fill it at once (D388).
33. As a lifter, I want JUST TODAY to open an empty one-off card and CHALK, so that I train without changing the plan (D388, D391).
34. As a lifter with no plan, I want BUILD A PLAN to build days from my gear, and to open the GEAR rack first when no gear is set, so that the plan fits what I have (D389).
35. As a lifter, I want the pencil on the day line to open one DAY sheet with the name, MOVE EARLIER / LATER and REMOVE DAY, so that every change to a day is in one place (D390).
36. As a lifter on a one-off card, I want the DAY sheet to offer only SAVE AS PLAN DAY, also during a workout, so that a good one-off can join my plan (D390).
37. As a lifter with 7 plan days, I want PLAN DAY and SAVE AS PLAN DAY to be off with PLAN IS FULL in the bubble, so that I know why (D390).
38. As a lifter, I want to rebuild a plan by removing its days and tapping BUILD A PLAN, so that there is no REPLACE YOUR PLAN? question (D389). The rebuild is fresh (D432).

### Setup

39. As a new player, I want setup to be CHARACTER and then CLASS, so that I reach my first set fast (D400).
40. As a new player, I want CHARACTER to show only sex, the head, HEIGHT and MUSCLE, so that I make my lifter in a few touches (D401).
41. As a new player, I want my area to be my class's home area, so that I do not pick it now; I can change it in the profile (D400).
42. As a new player, I want LET'S GO!!! to build my first plan from my class gear and mode, and open on plan day 1, so that my first set is 1 tap away (D402).
43. As a new player, I want the LET'S GO!!! burst to stay, so that the start still feels like an event (D403).
44. As a player on a new phone, I want to load my backup from the profile after the 2 setup steps, so that setup stays short (D404).

### Profile

45. As a lifter, I want the level bar to be the only door to my profile, so that a tap on the Buddy stays for tips and facts (D394).
46. As a lifter, I want the profile full height with BACK on top, so that I do not need to learn a small workout tile (D394).
47. As a lifter, I want one tab row, BODY | CLASS | AREA | WORKOUTS, as the only way to switch, so that there is one way to do one job (D394, D414).
48. As a lifter, I want my past workouts as the WORKOUTS tab, with a row that opens one workout (read only), so that my history has a fixed home (D395).
49. As a lifter, I want SAVE BACKUP, LOAD BACKUP and DELETE CHARACTER together under the list, so that the data buttons are in one place (D396).
50. As a lifter, I want BACK and the phone back to do the same thing, so that I always know where back goes (D397).
51. As a lifter, I want WEIGHT, the language and the sound on the BODY tab, so that setup does not ask for them (D401).

### Rules, bursts and words

52. As a lifter, I want 10 XP for every set in every mode, so that the mode is an honest choice and not an XP trick (D406, D409).
53. As a lifter, I want a forged exercise to pay like any exercise, so that the forge card tells the truth (D406).
54. As a lifter, I want sets past the 10th of one exercise to show only "+1 SET", so that I see no "0 XP" text (D407).
55. As a lifter, I want FIRST SET! (+50), CRITICAL! (8%, ×3) and the XP take-back to stay, so that the game keeps its surprises and stays honest (D408).
56. As a lifter, I want the 6 modes to shape only my plan (size, split, variants), so that a mode means one thing (D409).
57. As a lifter, I want a new mark colour only on a title level, so that I learn one schedule (D410).
58. As a lifter, I want the level-up to be a burst that needs no tap and does not cover LOG SET, so that I keep training (D411).
59. As a lifter, I want one word for one thing (exercise, variant, workout, gear, mode, character, forge), so that I learn fewer words (D413–D415).
60. As a lifter, I want REMOVE, DELETE, MELT and UNDO to each mean one job, so that a delete word tells me what goes (D414).

### Save and backup

61. As a lifter, I want my XP and level to come from my sets, so that UNDO, REMOVE, DISCARD and MELT always give the right XP back (D416). The total is a fresh count of the sets that are left (D428).
62. As a lifter, I want SAVE BACKUP to save everything I made, including my chosen variants, so that LOAD BACKUP brings all of it back (D419).
63. As a lifter, I want LOAD BACKUP to load a whole file or nothing, and to refuse a bad or old file with NOT A PUMPLEX BACKUP, so that a load never breaks my phone's data (D421).

## Implementation Decisions

Reuse the app's own screens and controls (`CLAUDE.md`): CHALK is `showChalkSheet`, EDIT is `showExerciseEdit`,
remove is `PxIcon('trash')` (now only inside EDIT), the pencil is `PxIcon('edit')`, the gear rack is `GearRack`.
No joke, tagline or flavour lines in new text (owner, 29 Nov 2026). The 5 `levelup.*` lines stay (D411, D412).

**Data can be lost.** All data in `com.alex.pumplex` can be lost (owner, 13 Dec 2026). No old save must load.
`com.alex.gym_app` and `com.alex.gym_app.anca` are other apps: never touch them.

### Modules

- **Store and save** (`lib/store.dart`, `lib/game/model.dart`, `lib/game/rules.dart`): keep the separate save keys; the backup
  file uses the same key names (D424, changes D420). XP and the level are computed from the sets (D416). The workout record is
  smaller (D418). All old-save code goes: legacy sessions and XP events, `oldSetXp`, the old and `*_v0_backup`
  keys, `recapSeen`, the original-app import (D417). `importBackup` has one path: check all, then load all (D421).
  The XP rules are 10 a set, the 10-set cap, FIRST SET! +50, CRITICAL! (seed as today) (D406–D408).
  A plan-day workout reads its cards from the plan day plus every exercise with sets today, so an edit writes only
  the plan day (D423). The open workout also saves its last-set time, its card list and its set order (D427).
  `questOptions` and `nextPlanDay` no longer skip empty days (D426). A removed plan day with history falls back
  to a one-off for that workout (advisor note).
  "Last time" follows the exercise id after a SWAP (advisor note).
- **Home** (`lib/views/workout.dart`, `day_ladder.dart`, `dialogue_bar.dart`, `coach_bubble.dart`, `set_rows.dart`,
  `workout_layout.dart`, `lib/main.dart`): one state. The open card is a draft workout in memory,
  saved at the first set; UNDO of the only set returns to the draft (D422). The workout is open from the first logged set to SAVE, DISCARD
  or auto-save (D374, D377). Opening order (D375). Bar NEXT | LOG SET (D379). Exit sign FINISH with one dialog
  (D376). No results state (D378); the result lines stay until the next Buddy tap or set (D430). Auto-save runs at open and on resume (`AppLifecycleListener.onResume`), and ends at the last-set time (D427, D430). One-off picks before the first set are phone state (D429). The LAST TIME row stays with a plan (D434). Burst order: LET'S GO!!!, FIRST SET!, LEVEL (D431). HISTORY in the Buddy fact cycle (D379). The ladder with the + NEW WORKOUT row and
  the chooser PLAN DAY | JUST TODAY | BACK in the bar (D388). The day-line pencil opens DAY; it hides on a plan day
  during a workout (D390). WORKOUT STARTED! goes (D381). `quest_done.dart` (H7) goes (D387).
- **Exercise sheets** (`lib/views/chalk.dart`, `forge.dart`, `exercise_edit.dart`, `plan_sheet.dart`): FORGE stays
  its own route (`showForge`) with the look of a CHALK page (D425); phone back goes FORGE page → CHALK list → closed, and back during the reveal skips it (D384,
  D385, advisor note). EDIT holds variant, SWAP, MOVE EARLIER / LATER, REMOVE, and the FORGE page in edit mode with
  SAVE and MELT (D384, D392). The YOUR PLAN sheet goes; its day-name field becomes the DAY sheet (D386, D390).
  CHALK loses REMOVE; the card loses its trash; the plan loses its arrows (D384). REPLACE YOUR PLAN? goes (D389).
- **Setup** (`lib/views/setup.dart`, `lib/main.dart`): 2 steps (D400). CHARACTER controls (D401). LET'S GO runs
  BUILD A PLAN with the class gear, whole body, the mode's size and split, with no GEAR rack (D402). The STARTING
  AREA step, READY? and the UPGRADE scene go (D400, D417).
- **Profile** (`lib/views/lifter_editor.dart`, `profile.dart`, `head_editor.dart`): full height, BACK, tabs BODY |
  CLASS | AREA | WORKOUTS, no flick, opens on BODY (D394). WORKOUTS holds PAST WORKOUTS and, under it, SAVE BACKUP,
  LOAD BACKUP and DELETE CHARACTER (D395, D396, D414). The back rules (D397). WEIGHT, EN / RO and SOUND on BODY (D401).
- **Bursts** (`lib/views/play.dart`, `intro.dart`): the LEVEL burst (LEVEL n, NEW TITLE, NEW MARK COLOUR, or a
  `levelup.*` line), no tap, does not cover LOG SET; SEE IT goes (D411). "+1 SET" past the cap (D407). Mark colours
  open only on title levels: SKY at 6 (D410).
- **Words** (`assets/i18n/en.json`, `ro.json`): the word changes of D413–D415 in both languages (NEXT MOVE → NEXT,
  SESSIONS → WORKOUTS, DIFFICULTY → MODE, + TYPE THE TOOL → + TYPE THE GEAR, "Sweat Rookie" → "Gym Rookie").
  The 19 dead joke keys go (D412). Keys that the cuts make dead go too. `buddy.hub.other` no longer names
  START WORKOUT (baseline section 10).

### Build order (for `/to-tickets`, D435)

Nine tracer-bullet tickets. Each ships something the player sees and the final words of its own screens.
Parallel tickets each get their own worktree; expect small merges in `lib/main.dart`, `assets/i18n/*.json` and
`test/app_test.dart`.

| Ticket | Ships | Decisions | Main files | Blocked by |
|---|---|---|---|---|
| T1 Rules and bursts | 10 XP a set, "+1 SET", the LEVEL burst, SKY at 6, the middle-set test | D406–D411, D428, D381 | `lib/game/rules.dart`, XP part of `store.dart`, `intro.dart`, `play.dart` | – |
| T2 Home A | the first LOG SET starts the workout (draft), opening order, bar NEXT \| LOG SET, rows fold, UNDO of the only set | D374, D375, D379, D380, D422, D426, D434 | `workout.dart`, `day_ladder.dart`, `dialogue_bar.dart`, session part of `store.dart` | T1 |
| T3 Home B | FINISH with SAVE / DISCARD / KEEP GOING, no results state, result lines, auto-save, HISTORY fact | D376–D378, D427, D430, D431 | `main.dart`, `workout.dart`, `buddy.dart`, `coach_bubble.dart`, `quest_done.dart` | T2 |
| T4 The card is the plan day | EDIT holds REMOVE and MOVE, no trash, no CHALK REMOVE, NOT IN THE PLAN cards, H7 goes | D384 (EDIT part), D386, D387, D423, D433 | `store.dart`, `exercise_edit.dart`, `workout.dart` | T3 |
| T5 DAY sheet and + NEW WORKOUT | DAY sheet, + NEW WORKOUT row and chooser, BUILD A PLAN on the empty card, `plan_sheet.dart` goes | D388–D391, D432 | `plan_sheet.dart`, `day_ladder.dart`, `workout.dart` | T4 |
| T6 Setup in 2 steps | CHARACTER, CLASS + MODE, LET'S GO builds the plan; AREA, READY? and the UPGRADE scene go | D400–D405 | `setup.dart`, scene part of `main.dart` | T2 |
| T7 Profile | full height, BACK, 4 tabs, WORKOUTS tab with the data buttons, no workout tile | D394–D399, D414 (tab) | `lifter_editor.dart`, `profile.dart`, `mini` in `workout.dart` and `main.dart` | T3 |
| T8 FORGE in CHALK | close after the reveal, edit and MELT from EDIT, the MELT count, back order | D384 (FORGE part), D385, D392, D425 | `chalk.dart`, `forge.dart` | T4 |
| T9 Save and backup | migration code goes, chosen variants in the backup, safe LOAD, smaller record, dead keys | D412 (dead keys), D416–D419, D421, D424 | `store.dart`, `profile.dart`, `assets/i18n/*.json` | T5 |

Order: T1 → T2 → T3 → T4 → T5 → T9. T6 runs after T2, in parallel with T3–T5. T7 runs after T3, in parallel
with T4, T5 and T8. T8 runs after T4, in parallel with T5 and T7.

## Testing Decisions

- Test what the player sees and does, through the widgets, with the store in memory. Do not test private helpers.
- Find the test files by the widget keys and names a ticket changes (`grep` the `test/` folder). Run only those
  while working, plus any that fail (`CLAUDE.md`). Run `flutter analyze lib test` before each report.
- Tests that must exist:
  - The first LOG SET starts a workout; before it, nothing is saved (D374).
  - The opening order for each of the 4 start cases (D375).
  - FINISH: SAVE, DISCARD and KEEP GOING; DISCARD removes sets and XP and keeps plan edits (D376, D387).
  - Auto-save after 4 hours with no set, at the next open (D377).
  - UNDO of the only set ends the workout (D380).
  - A plan-day edit during a workout changes both the workout and the plan day in one step (D387).
  - XP computed from sets: the cap, FIRST SET!, CRITICAL!, and the take-back for a set removed **in the middle** of an
    exercise (D408, baseline defect 6) **before** the save change relies on it.
  - LOAD BACKUP: a good file loads in full; a bad file and a version-8 file change nothing (D421).
  - The tap counts of the destination: new player 3, returning with a plan 1, with history 1.
- Screenshot tests (`test/shots_test.dart`) only with `SHOTS_DIR` set.
- Phone checks: `tools/phone/check.ps1` on the Samsung; the OPPO has a release build with test data (`CLAUDE.md`).
  Check the CLASS step fits at 360 x 780 dp with the mode card and LET'S GO in the bar (ticket 04 note).

## Out of Scope

- The more-sports and multiplayer maps. The new design must not block them.
- The original (Anca) app: a separate app, never merged with main.
- New features. This effort only simplifies.
- `tools/import_original.mjs` on `main` (uncommitted edits there): the owner decides (D417).

## Further Notes

- **Known losses** (D433): "change only today" on a plan day is gone (D387), and BUILD A PLAN no longer offers a
  focus choice first (it uses the last CHALK gear and focus). A rebuild is fresh (D432).

- **The number keypad** (H6, `ArcadeKeypad` in `lib/views/set_log.dart`) is still reachable: a tap on the total
  or the reps opens it to type an exact number. No ticket reviewed it. It stays, because removing it would remove a
  capability (typing an exact weight). Without it the count would be 9 screens and sheets. The owner may still cut it.
- **The target** was "about 8" screens and sheets; this spec reaches 10 (with the keypad and the head editor).
- **Code clean-up** (map fog): `workout.dart`, `chalk.dart`, `setup.dart` and `head_editor.dart` are each above
  1,000 lines. The build tickets will remove a lot of code (about 600 lines of migration in `store.dart` alone).
  A separate clean-up, after the build, can merge what is left.
- **Baseline defects** in section 8 and 10 of [baseline.md](baseline.md): D406 fixes defects 1 and 2. The others
  (the dimmed START WORKOUT with no hint, the hidden hold-to-remove) are gone with START WORKOUT or stay as they are.
  Give the hold-to-remove a visible hint if a build ticket touches set rows.
- **Counts** come from the code (baseline sections 1 and 10), not from a phone run. The rules and word counts need some judgement.
