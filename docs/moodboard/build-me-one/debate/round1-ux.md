# Round 1: onboarding / UX position (the flow)

## Position in one line
Put the questions inside the EDIT PLAN sheet as one BUILD panel. The same panel is BUILD ME ONE in the setup and MAKE ME ANOTHER later.

## Why not new setup steps
- The setup has 4 steps (BODY, CLASS + DIFFICULTY, AREA, READY). It stays at 4.
- The READY rows have no pencils (D158). Answers given in a setup step can only change with BACK.
- A panel in the plan sheet is easy to find again later.

## The BUILD panel (top of the plan sheet)
Three rows on one screen, all with defaults.

1. **MY GEAR.** The CHALK gear rack, the same widget, 11 slots. The class tools are lit (`MyGear.lit`). A tap lights a tool or puts it out. It saves to `MyGear`, so CHALK shows the same lit tools later (D89).
2. **MUSCLES.** The 6 CHALK body tags: CHEST, BACK, SHOULDERS, ARMS, LEGS, CORE. Multi-pick. Nothing picked means all, the same rule as CHALK (D143). Small text: "PICK NONE FOR THE WHOLE BODY."
3. **DIFFICULTY.** The setup slider (`DifficultyCard`, compact). It starts on the profile mode.

Then one button: **BUILD**.

No question about days per week. One fixed line under BUILD: "NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN. NEXT UP TAKES THE NEXT DAY."

## Flow A: first setup
1. READY screen. The user taps BUILD ME ONE. (tap 1)
2. The plan sheet opens. The BUILD panel is open. No days show yet.
3. The user changes gear, muscles or difficulty, or changes nothing.
4. The user taps BUILD. (tap 2)
5. The panel folds to one summary line: "DUMBBELL, BANDS, BODYWEIGHT / CHEST, BACK / SWEAT". The MAKE ME ANOTHER chip is next to it.
6. The days come in under it, in the real sheet. DAY 1 is open. The user sees the real rows: arrows, EDIT, trash, ADD EXERCISE, ADD DAY.
7. Three plain hint lines show, on the first build only, next to the real controls:
   - First move: "EDIT CHANGES THE VARIATION. THE TRASH REMOVES THE MOVE."
   - "ADD EXERCISE OPENS CHALK."
   - "ADD DAY ADDS AN EMPTY DAY."
8. The user taps DONE. (tap 3) Then LET'S GO!!! (tap 4)

The shortest path is 4 taps (3 today). The hints sit on real controls, so there is no look-alike tutorial screen (D133).

ADD EXERCISE from a built day opens CHALK with the day's muscle tags already picked (`showChalkSheet(words:)`).

I HAVE MY OWN stays as it is. Its sheet shows the same chip, with the label BUILD ME ONE while the plan is empty.

## Flow B: MAKE ME ANOTHER on EDIT PLAN
1. The user opens EDIT PLAN. The chip MAKE ME ANOTHER is in the title row, next to PASTE MY LIST.
2. A tap opens the BUILD panel with the last answers: the saved gear, the last muscle picks, the profile difficulty.
3. The user changes what they want and taps BUILD.
4. If the plan has days, the shared dialog asks (D136): "REPLACE YOUR PLAN? ALL DAYS AND YOUR CHANGES GO." Buttons: KEEP / REPLACE.
5. REPLACE: the whole plan is new. NEXT UP starts at DAY 1. The panel folds.
6. KEEP: nothing changes.

Rules:
- The build replaces the whole plan. It never merges with the user's edits.
- Past sessions, sets and XP do not change. A workout that is open now keeps its Today moves.
- The same answers give a different plan. The builder avoids the moves of the current plan (`buildDay` has `avoid`).
- No dialog in the setup while the built plan has no user edits.

## Difficulty in the panel
The app keeps one difficulty value. A change in the panel saves to the profile on BUILD. D162 stays true: only BUILD touches the plan.

## My 3 strongest claims
1. One BUILD panel in the plan sheet serves both requests. BUILD ME ONE and MAKE ME ANOTHER are the same control.
2. Every question has a default, so the questions cost one tap at most. The setup stays at 4 steps.
3. The user learns the plan sheet on the real sheet with real controls. Three hint lines replace a tutorial, and CHALK opens with the same tags.

## 3 open questions for the owner
1. In the panel, a tap lights a tool. In CHALK, a tap filters and a long-press lights. Is a plain tap correct in the panel?
2. Does a difficulty change in the panel change the profile mode (and the XP multiplier), or only the size of the built plan?
3. Does MAKE ME ANOTHER replace the whole plan, or do you want a "rebuild this day" control on each day too?
