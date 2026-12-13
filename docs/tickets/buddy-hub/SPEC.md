---
title: "Spec: the Buddy hub and a calmer active workout"
labels: [ready-for-agent]
status: open
created: 2026-12-13
---

# Spec: the Buddy hub and a calmer active workout

Date: 13 Dec 2026. Decisions D271–D283. Map: `MAP.md` (7 closed tickets). Constraints: `constraints.md`. Terms: `GLOSSARY.md`. Prototype: branch `prototype/buddy-hub`, `docs/moodboard/buddy-hub/prototype.html` (HOME `A4`, card `B`, bar `B`). Builds on the lifting-buddy spec (`docs/tickets/lifting-buddy/SPEC.md`, D228–D241) and branch `lifting-buddy`.

## Problem Statement

The app feels two-sided. The **Buddy** leads only in the **Active workout**: on HOME he stands in a grey world, the **Coach bubble** is empty and the **Dialogue bar** shows dead buttons. Starting a workout means swiping quest cards and hunting for the right START WORKOUT; it is not clear which day is today's. Making a new workout is hidden behind links on the cards.

In the active workout, the **Exercise card** is crowded: a title, a grid of set rows, a separate dials-and-slider strip, a dots row, and a bar of five small buttons over a big DONE. DONE also reads like "done with the workout", not "this set is done". On a 360 x 780 dp phone, everything fights for the room under the world.

## Solution

The Buddy becomes the lifter's guide before, during and after a workout.

- **Buddy hub on HOME**: a day ladder. Today's day is open as a full card with a TODAY tag; the other days are thin grey rows under it, one tap to open. The Buddy says facts about the open day. The bar has START WORKOUT, NEW WORKOUT, EDIT PLAN and HISTORY; NEW WORKOUT asks "plan day or just today?" in the bar.
- **Active workout**: the exercise card is a ladder of set rows. Only the current set is open, with the dials and the slider inside it. ONE MORE SET is a row at the end; HISTORY is a line in the open row. The bar is one row: NEXT MOVE and a wide **LOG SET**. A tap on the Buddy gives a TIP. The world gets room back.
- **After FINISH**: the Buddy gives the result (sets, new best weights, the next plan day) in a short results state, with BACK HOME and SEE SESSION.

## User Stories

### Buddy hub on HOME

1. As a lifter, I want the app to open on the Buddy hub with today's day already open, so that I can start with one tap.
2. As a lifter, I want today's day to carry a clear TODAY tag and a bright frame, so that I never wonder which quest is next.
3. As a lifter, I want the other plan days as thin grey rows under today's card, so that I see all choices without swiping.
4. As a lifter, I want a tap on a grey row to open that day in place, so that I can train a different day today.
5. As a lifter, I want today's day to stay marked TODAY when it is folded, so that I can find my way back to it.
6. As a lifter, I want LAST TIME as one of the grey rows, so that I can repeat my last workout.
7. As a lifter, I want each row to show the move count and when I last did that day, so that I can choose without opening it.
8. As a lifter, I want the open card to list the day's moves, so that I know what is coming before I start.
9. As a lifter, I want START WORKOUT to start the open day, so that the big button always does what I see.
10. As a lifter, I want the START WORKOUT label to stay the same as today, so that nothing I learned changes.
11. As a lifter, I want the Buddy to say today's day, its move count and when I last did it, so that I get the key facts at a glance.
12. As a lifter, I want the Buddy to say "Today is LEGS. PUSH instead: tap START WORKOUT." when I open another day, so that I know I am leaving the plan.
13. As a lifter, I want the Buddy to speak facts only, with no greeting or remark, so that the hub stays quiet and useful.
14. As a lifter, I want a tap on the Buddy on HOME to give the next fact about the open day (for example last time's top set), so that I can ask him for more.
15. As a lifter, I want EDIT PLAN to open the PLAN sheet on the open day, so that I edit what I am looking at.
16. As a lifter, I want NEW WORKOUT to ask "A new plan day, or just today?" with PLAN DAY, JUST TODAY and BACK in the bar, so that I answer the Buddy in the same place.
17. As a lifter, I want PLAN DAY to open the PLAN sheet for a new **Plan day**, so that it stays in my plan.
18. As a lifter, I want JUST TODAY to open CHALK to pick moves for a **One-off workout**, so that nothing is saved to my plan.
19. As a lifter, I want BACK to bring the normal hub bar back, so that I can change my mind.
20. As a lifter, I want HISTORY on HOME to put a short history line in the bubble, so that I can check my past without leaving.
21. As a lifter with no plan, I want the open card to be NO PLAN with MAKE A PLAN and JUST TODAY, so that I can still train.
22. As a new lifter with no workouts, I want no LAST TIME row, so that I do not see an empty choice.
23. As a lifter with no plan, I want the Buddy to say "No plan yet. Make one, or pick moves for today.", so that I know my two options.
24. As a lifter, I want the world to stay grey with WHAT'S TODAY? until I start, so that the start still feels like the moment the world lights up.
25. As a lifter, I want the level bar at the top to open my profile, so that the profile is still one tap away.

### Active workout: exercise card

26. As a lifter, I want the card's set rows as one ladder, top to bottom, so that I read my sets in order.
27. As a lifter, I want done sets as thin lime rows, so that finished work takes little room.
28. As a lifter, I want planned sets as thin grey dashed rows, so that I see what is still to come.
29. As a lifter, I want only the current set open, with the weight dials, the total and the reps slider inside it, so that the controls sit next to the set they change.
30. As a lifter, I want "2 / 5" in the title row instead of the dots, so that I know where I am with less clutter.
31. As a lifter, I want to keep the EDIT pencil in the title row, so that editing the move works as before.
32. As a lifter, I want to tap a done row to edit it, so that I can fix a typo fast.
33. As a lifter, I want to hold a done row to remove it, after a confirm, so that I never remove a set by accident.
34. As a lifter, I want to tap a grey row to copy its weight and reps to the dials and the slider, so that I can repeat a planned or past set in one tap.
35. As a lifter, I want a "+ ONE MORE SET" row at the end of the ladder, so that I add a set where the sets are.
36. As a lifter, I want ONE MORE SET to add a planned row only, with no log and no XP, so that it works as before.
37. As a lifter, I want a "LAST 60 x 8 · HISTORY" line in the open set row, so that I see last time's numbers next to the dials.
38. As a lifter, I want a tap on that line to put the history line in the bubble (last time, then all-time best), so that HISTORY works as before.
39. As a lifter on a bodyweight move, I want the open row to show only the reps slider, so that I do not see useless dials.
40. As a lifter, I want the keypad to open from a tap on the weight total, so that I can still type a weight.
41. As a lifter, I want the card to fit a 360 x 780 dp phone at text scale 1.6 in Romanian, so that nothing is clipped.
42. As a lifter, I want to still swipe sideways between cards, so that moving between moves stays fast.

### Active workout: bar and world

43. As a lifter, I want the big set button to read LOG SET, so that it never sounds like "finish the workout".
44. As a lifter, I want LOG SET wide and on the right, at the bottom, so that my thumb finds it without looking.
45. As a lifter, I want one tap on LOG SET to log the set with the current weight and reps, so that a set stays one tap.
46. As a lifter, I want the same haptics and sound on LOG SET as on DONE today, so that the feel does not change.
47. As a lifter, I want NEXT MOVE next to LOG SET, so that I can move on without a swipe.
48. As a lifter on the last card, I want NEXT MOVE disabled, so that it never does nothing silently.
49. As a lifter, I want the bar to be one row, so that the world and the card get the room back.
50. As a lifter, I want to tap the Buddy for a TIP, and tap again for the next cue, so that tips come from the coach himself.
51. As a lifter, I want a tap on the Buddy during his lift to stop the animation at once and show the TIP, so that I never wait for him.
52. As a lifter, I want UNDO on its plate under the scene only, so that there is one UNDO, not two.
53. As a lifter, I want the world to be taller than with the five-button bar, so that the Buddy and the bubble have room.
54. As a lifter, I want world taps never to log a set, so that a stray tap does not change my log.

### After FINISH

55. As a lifter, I want the KEEP CHANGES / SAVE AS A PLAN DAY? sheet first after FINISH (when today differs from the plan), so that I answer it while the workout is fresh.
56. As a lifter, I want a short results state after that, so that the Buddy closes the workout with me.
57. As a lifter, I want the Buddy to give the result: sets done and how it compares with last time, so that I see my progress.
58. As a lifter, I want the Buddy to name a new best weight on a move ("New best on bench: 62.5 kg."), one line per move, so that a best does not pass unnoticed.
59. As a lifter, I want the Buddy to name the next plan day, so that I know what comes next time.
60. As a lifter, I want no "missed", "overdue" or "streak" words, so that a gap never feels like a punishment.
61. As a lifter, I want BACK HOME and SEE SESSION in the bar, so that I choose where to go.
62. As a lifter, I want SEE SESSION to open this session in my profile's past sessions, so that I can check every set.
63. As a lifter, I want FINISH with 0 sets to go straight to HOME, so that an empty session leaves no trace.
64. As a lifter, I want the XP numbers in the results to follow the existing XP rules, so that the bubble never disagrees with my level bar.

### Language and texts

65. As a Romanian lifter, I want every new line and label in Romanian, so that the hub reads natural.
66. As the owner, I want new coach lines under `buddy.hub.*` and `buddy.result.*`, drafted by Claude and reviewed by me after, so that I keep control of the voice.
67. As the owner, I want no joke, tagline or flavour lines in any new text, so that the app stays plain.
68. As a lifter, I want every scene change (HOME, workout, results) to animate, so that the app never jumps.

## Implementation Decisions

- **Buddy hub is a state, not a screen** (D271). HOME and the results state are states of the existing workout scene in the one-screen shell. No new route, no new scene in the scene enum unless the results state needs one; prefer a workout-view state flag.
- **HOME day ladder** (D272) replaces the swiped quest cards on HOME. It reuses the existing quest card content (day name, moves, last date) for the open day, and a thin row component for closed days. The thin row shares its look with the ghost set rows of the card ladder (one component or one shared style). Today = the plan pointer (the NEXT UP day); the pointer rules do not change (it moves only when a plan day gets sets).
- **Open day** is a new piece of HOME state: which day is open. It starts on today each time HOME shows. START WORKOUT and EDIT PLAN act on the open day through the existing start and plan-sheet paths (`acceptQuest` / `startLast` / `startPicked`, and the PLAN sheet opened on a day).
- **Dialogue bar** (D273, D276) gets per-state button sets: HOME (START WORKOUT; NEW WORKOUT, EDIT PLAN, HISTORY), NEW WORKOUT choice (PLAN DAY, JUST TODAY, BACK), active workout (NEXT MOVE + wide LOG SET, one row), results (BACK HOME, SEE SESSION). The bar's height becomes state-dependent; the workout layout maths uses the one-row height in the active workout and gives the difference to the world.
- **NEW WORKOUT** reuses the existing sheets only: PLAN DAY opens the PLAN sheet for a new day; JUST TODAY opens CHALK. No look-alike screens.
- **LOG SET** (D275) is the renamed DONE button. It calls the same add-set path with the same haptics and sounds. Label keys change in en and ro.
- **Exercise card ladder** (D277) replaces the row grid and the separate log strip. The open row embeds the existing weight dials (76 dp, D241) and reps slider unchanged; the dials are not rebuilt. The "+ ONE MORE SET" row calls the existing one-more-set action. The HISTORY line in the open row fires the existing history buddy event. The dots row goes; the title row shows "n / m".
- **Row touches** (D278): tap done = the existing set edit; hold done = remove through the existing remove path with a confirm; tap ghost = set the dials' and slider's values (no log).
- **Buddy tap** (D279) is a new world-tap handler on the Buddy's tap zone: in the workout it fires the existing TIP buddy event; during the Buddy's turn it ends the turn animation first; on HOME it fires a new hub-fact event. The lifter tap no longer opens the profile; the level bar still does.
- **UNDO** (D280) leaves the bar; the plate under the scene stays.
- **Results state** (D281) comes after the KEEP CHANGES sheet and before HOME, only after a FINISH with sets. It reads the finished session; it does not log anything.
- **Buddy line picker** gets new events and lines: hub facts (today, another day open, no plan, next fact on tap) and results (sets and comparison, new best weight per move, next plan day). New best weight = the session's top weight on a move is above the all-time best before this session. Bodyweight moves get no best-weight line.
- **Texts** (D283): new keys `buddy.hub.*`, `buddy.result.*` and the new labels (LOG SET, NEW WORKOUT, PLAN DAY, JUST TODAY, BACK HOME, SEE SESSION, + ONE MORE SET, TODAY), en and ro. Facts only; no joke, tagline or flavour lines.
- **Decisions changed**: D2, D12, D49, D59, D100, D134 (fact lines), D148, D152, D156, D164, D181, D220, D228, D229, D230, D235, D239. See D271–D283.

## Testing Decisions

- A good test drives the app the way the lifter does: tap by widget key, read what is on screen, check the store. It does not reach into widget state or private methods.
- **Seam 1, the whole app** (pumped with a test store, as in `workout_flow_test`, `quest_cards_test`, `dialogue_bar_test`, `app_test`): HOME opens on today with the TODAY tag; a row tap opens that day; START WORKOUT starts the open day; NEW WORKOUT → PLAN DAY / JUST TODAY open the right sheets; LOG SET logs one set; tap ghost copies; hold done + confirm removes; "+ ONE MORE SET" adds a ghost row; the HISTORY line and the Buddy tap put the right line in the bubble; FINISH → KEEP CHANGES (when needed) → results → BACK HOME; FINISH with 0 sets → HOME; the lifter tap does not open the profile, the level bar does.
- **Seam 2, the Buddy line picker** (pure, as in `buddy_test`): each new event returns the right key and values; a new best weight is found only when it beats the earlier best; bodyweight moves give no best line; no-plan HOME gives the no-plan line.
- **Checks, not seams**: `workout_layout_test` for 360 x 780 dp and text scale 1.6 in Romanian; the screenshot test and `tools/phone/check.ps1` for the phone check (both flows where a screen exists in both).
- Existing tests that assert the old behaviour (DONE label, five-button bar, dots, swiped quest cards, lifter tap → profile) are updated, not deleted, so each still guards the new rule.

## Out of Scope

- Sports other than lifting (running, climbing and others): a later map. The hub design must not block them.
- The profile screen (history, backups, lifter editor) stays as it is.
- Animations per movement pattern (D233) and the 3D lifter.
- A rest timer, a calendar, streaks (D4, D5, D7).
- Stat tables or charts in the results (D2 stays for tables).

## Further Notes

- Branches: decisions and this spec on `wayfinder/buddy-hub` (from `lifting-buddy` a3c6909); the throwaway prototype on `prototype/buddy-hub`. The owner merges.
- D-numbers start at D271 because another branch already uses up to D270; the owner renumbers on merge if needed.
- The prototype's Buddy sprite, dials and world sizes are stand-ins; the real widgets and the layout maths decide the final sizes.
- Every agent brief that adds text must say: no joke, tagline or flavour lines (owner, 29 Nov 2026). Every brief that adds a control must name the widget to reuse (PLAN sheet, CHALK, EDIT sheet, `PxIcon('trash')`, `PxIcon('edit')`).
