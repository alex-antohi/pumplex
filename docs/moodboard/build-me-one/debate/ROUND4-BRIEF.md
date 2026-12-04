# Round 4 brief: GEAR and FOCUS cards, grouped ADD EXERCISE (4 Dec 2026)

Read first: ../DESIGN.md (sections 7 and 8), ROUND3-BRIEF.md, ../03-plan-strip.html, ../04-build-and-suggest.html.
Real screenshots (open with the Read tool): C:\Users\Alex\sources\repos\pumplex\screenmap\shots\09_chalk_add_exercise.png (CHALK ADD EXERCISE: VIBE SELECTION header with the six body tags + WHOLE BODY: JUMP, CARRY, CARDIO, then GEAR RACK, then MOVE SELECTION, DONE), 13_chalk_filters.png (CHEST and DUMBBELL picked), 12_chalk_results.png (a move card with its variation chips), 11_chalk_chest_moves.png, 38_chalk_move_grid.png, 14_plan_with_move.png and 18_plan_two_days.png (YOUR PLAN today, PASTE MY LIST top right).
Code: lib/views/chalk.dart, lib/views/plan_sheet.dart, lib/game/chalk.dart (MyGear, lit, body parts), lib/game/plan.dart.

## Why round 4
The owner asked: "if i want to build my own plan, the your plan screen opens, why would i pick gear focus and mode, what does it influence on that screen if i dont tap build me one?" Answer: in round 3, FOCUS did nothing for a hand-built plan, and GEAR and MODE already had homes (CHALK, PROFILE).

## The owner's new ideas (verbatim)
"move build a plan button on the same row as your plan, where paste my list used to be.
remove mode from plan, use selected from user settings.
the 2 cards gear and focus are like the two options from vibe selection, when you click the cards, the vibe selection sections of each opens, the change being you can select multiple of each.
then you clcik add exercise and it already opens exercise selection, grouped by focus.
horizontal scroll for more exercise of the same focus, vertical scroll for next focus.
debate this ideas and create mockups"

## In short
- YOUR PLAN title row: BUILD A PLAN at the right (where PASTE MY LIST was). PASTE MY LIST is removed.
- No MODE on the plan screen. The builder uses the profile mode.
- Two collapsed cards on the plan screen, GEAR and FOCUS, styled like CHALK's VIBE SELECTION header. A tap opens that CHALK section (the gear rack, or the body tags). Multi-select in both.
- ADD EXERCISE (in a plan day) skips the CHALK filter screen and opens the exercise selection at once, grouped by focus: one row per focus body part, scroll sideways for more moves of that part, scroll down for the next part.
- So GEAR and FOCUS now matter for a hand-built plan too: they shape ADD EXERCISE. BUILD A PLAN (and BUILD ME ONE, which presses it) uses the same values.

## Settled before (owner said yes)
Builder rules A-C, focus +1 move per day, a tap lights a tool, Sofa + focus = 4 moves, the line "NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN.", PASTE MY LIST removed, SUGGEST EXERCISES per day (round 3; check if it still fits). Never add joke or flavour lines. Reuse existing mechanics; no look-alike screens.
