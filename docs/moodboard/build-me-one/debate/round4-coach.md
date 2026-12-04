# Round 4: the strength coach

Checked with a node copy of `rackDefault`, `dayVariant` and `isHardFor` over `exercises.json` (144 cards).

## 1. Rows: FOCUS and the day type

- **FOCUS is per plan.** It says "more of this in the whole cycle" (+1 move per day in the builder).
- **The day type is per day.** It picks the rows. FOCUS adds rows and moves them up. There is no focus per day.

| Day type | Rows, in order (from `dayPatterns`) |
|---|---|
| FULL BODY, A, B, no type | LEGS, CHEST, BACK, SHOULDERS, CORE, ARMS |
| PUSH DAY | CHEST, SHOULDERS, ARMS, CORE |
| PULL DAY | BACK, ARMS, SHOULDERS, CORE |
| LEG DAY, LOWER BODY | LEGS, CORE |
| UPPER BODY | CHEST, BACK, SHOULDERS, ARMS, CORE |

1. A PUSH, PULL, LEG, UPPER or LOWER day: its parts first, then the FOCUS parts not shown yet, then the rest.
2. A FULL BODY day, or no type: the FOCUS parts first, then the rest in the table order. All six parts are always there.

The day type also orders a row. On a PUSH DAY, ARMS starts with Dip. On a PULL DAY, it starts with EZ Bar Bicep Curl.

## 2. Inside a row

- **Cards:** the shown variant has a muscle of that part.
- **Variant:** the `dayVariant` rule. It is the rack default, but when that is HARD it takes the easiest variant that fits. A Scrapper on Sofa gets Bench Dip (score 2), not Dip (score 4).
- **Moves in the day:** their cards are left out. A pattern the day already has goes last.
- **Order:**
  1. The builder's pick of each main pattern (`corePatterns`, rules A and B).
  2. The other common cards (rank up to 60). Patterns take turns.
  3. The rest, by rank.
  4. Last: cards more than one step HARD (score above mode + 2).
- **HARD is never a filter.** It orders, and the badge shows. A Scrapper on Sofa has 0 arm cards and 2 core cards that are not HARD.
- **6 cards, then a MORE tile.** MORE opens CHALK's MOVE SELECTION with that body word.

## 3. GEAR

- It is MyGear, one value (`my_gear_v1`). A tap lights a tool.
- **Rows show only cards that fit.** The others stay behind MORE (CHALK shows all, lit first).
- Fit / all cards, chest, back, shoulders, arms, legs, core:
  - Scrapper: 4/9, 7/21, 7/25, 5/22, 15/31, 20/23.
  - Plate Paladin: 7/9, 15/21, 22/25, 19/22, 24/31, 21/23.
- The smallest class row has 4 cards. With all tools out, a row shows only MORE.

## 4. JUMP, CARRY, CARDIO

- **Not FOCUS options.** The FOCUS card shows the six body tags only. There are 13 such cards (10 jump, 1 carry, 2 cardio), all HARD on Sofa.
- In ADD EXERCISE they are one last row, WHOLE BODY. The body rows leave them out.

## 5. How BUILD A PLAN reads the cards

- GEAR gives `fits`. FOCUS gives +1 move per day (parts take turns). The mode comes from the profile.
- It uses the same pick as the rows: the first card of a FOCUS row is the move the builder adds.
- SUGGEST EXERCISES still fits: it takes the first cards of that day's rows.
- With 3 FOCUS parts and a 2-day cycle, the third part gets no builder move.

## Worked examples (from the run)

**Scrapper, Sofa, FOCUS ARMS + CORE.** Day: FULL BODY A with Squat, Knee Push-Up, Inverted Row, Bench Dip.
- ARMS (4 cards, all HARD; Bench Dip is in the day): Doorframe Curl, Support Hold, Dead Hang, Chin-Up Hold. MORE.
- CORE (20 fit): Crunch, Dead Bug, Plank, Sit-Up, Russian Twist, Bicycle Crunch. MORE.
- Then LEGS (Calf Raise, Lunge, Glute Bridge...), CHEST (3 cards: Push-Up is in the day), BACK, SHOULDERS.

**Plate Paladin, Brutal, FOCUS empty, LEG DAY.**
- Empty day, LEGS (24 fit): Barbell Squat, Barbell Romanian Deadlift, Barbell Calf Raise, Barbell Lunge, Flutter Kicks, Barbell Hip Thrust. MORE.
- Built day (Squat, Romanian Deadlift, Lunge, Calf Raise, Nordic Curl, Crunch), LEGS: Barbell Hip Thrust, Dumbbell Goblet Squat, Dumbbell Step-Up, Pogo Hops, Flutter Kicks, Glute Bridge.
- Then CORE (Plank, Hanging Leg Raise, Ab Wheel Rollout...), CHEST, BACK, SHOULDERS, ARMS. Nothing is HARD on Brutal.
- Data note: Flutter Kicks has a core pattern and a leg muscle, so it comes early in LEGS.

## Open for the owner

1. On a LEG DAY with FOCUS ARMS, which row is first: LEGS (my pick) or ARMS?
2. FOCUS is now multi-select. Keep the limit of 2 parts, or no limit?
3. Rows show only the moves that fit the gear; the others are behind MORE. OK, or show them dim at the end of the row?
