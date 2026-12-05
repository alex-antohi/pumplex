# Round 3: concept B, "Suggest per day"

## The idea
The plan screen gets two controls. They are always there, with fixed labels. So the screen has no variant.
- **BUILD A PLAN** in the title row, in the place of PASTE MY LIST. It builds every day.
- **SUGGEST EXERCISES** in each open day, under ADD EXERCISE. It builds that one day.

## Gear, focus, difficulty: one place
The **BUILD A PLAN sheet**. It opens on top of the plan sheet, as CHALK does. It is the same in the setup and later.

```
BUILD A PLAN
MY GEAR       (CHALK gear rack; a tap lights a tool)
FOCUS         (six body tags; 0 to 2)
DIFFICULTY    (setup DifficultyCard; saves the profile mode)
NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN.
[ BUILD ]  [ BACK ]
```

It opens with "my gear", the last focus and the profile mode. SUGGEST EXERCISES reads the same values and asks nothing.

## Flow in the setup
1. READY: tap **BUILD ME ONE**.
2. The plan sheet opens. The app presses BUILD A PLAN. The BUILD A PLAN sheet shows.
3. Tap **BUILD**. The days fill. DAY 1 is open.
4. **DONE**, then **LET'S GO!!!**

That is 4 taps. A close with no BUILD gives the default plan (D141).

## Flow later
1. EDIT PLAN: tap **BUILD A PLAN** (off while a workout is open).
2. Tap **BUILD**.
3. If a day has moves, the shared dialog asks: **REPLACE YOUR PLAN? ALL DAYS GO.** KEEP / REPLACE.
4. The new plan shows (the MAKE ME ANOTHER variety rule).

## SUGGEST EXERCISES on one day
- **Empty day:** it fills the day at once. No question.
- **Day with moves:** the shared dialog asks first: **REPLACE THIS DAY'S MOVES?** KEEP / REPLACE. The first move stays; the others change.
- It never uses a move of another day.

## How the day kind feeds it
The kind chip (PUSH, PULL, LEG DAY...) picks the pattern list (`dayPatterns[kind]`). No kind = FULL BODY, as `buildDay` does now. The mode gives the day size, "my gear" the tools, the focus 1 more move.

Today a kind chip is a label only. With B it gets a job: ADD DAY, PULL, SUGGEST EXERCISES.

## New code and reused code
- **Reused:** the plan sheet and its chips, `buildDay` with `avoid`, `store.fitsMyGear`, `toggleGear`, the CHALK rack and body tags, `DifficultyCard`, the shared confirm dialog.
- **New:** the BUILD A PLAN sheet, one `suggestDay` function, one chip per day, a phone-only key for the last focus, about 6 texts (EN, RO). The CHALK rack and tags become shared widgets.
- **Same for A, B, C:** builder rules A-C; the removal of PASTE MY LIST.

## The honest case
- It is the owner's idea: a suggest button that is always there, and BUILD ME ONE presses it.
- The plan screen gets two chips. It has no panel, no strip and no mode.
- A user with an own plan gets help for one day. A and C only replace the whole plan.

## Where B is weak
- Gear and focus still need a home. My sheet is a third surface. It shows the rack and tags outside CHALK: close to a look-alike.
- Two verbs (BUILD, SUGGEST) for the user to learn.
- An open day has two wide buttons.
- With little gear, a repeated SUGGEST changes little.
- B is not a full answer alone. The per-day control also fits on top of A or C.

## Critique of A, "CHALK asks"
- Strength: no new picker.
- The variant moves into CHALK. There a tap filters and a long-press lights gear (D89). The build entry needs the opposite.
- CHALK has no difficulty control.
- The new user's first tap opens the densest screen.

## Critique of C, "Plan header"
- Strength: one screen, always the same; the answers are visible.
- It is the round 2 panel, folded and permanent. It takes height on every visit.
- Three parts open three controls: three trips before BUILD.

## Scores (1-10; build cost: 10 = cheapest)

| | A | B | C |
|---|---|---|---|
| Owner fit (one screen, no variant) | 6 | 8 | 7 |
| Ease for a new user | 5 | 8 | 7 |
| Build cost | 6 | 6 | 5 |
