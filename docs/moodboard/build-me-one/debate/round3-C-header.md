# Round 3: concept C, the plan header

## The idea
The plan sheet always has a header strip with the three builder answers. The PASTE MY LIST chip becomes **BUILD A PLAN**. The sheet is the same from every entry.

## The screen (360 x 790 dp)
```
[YOUR PLAN]                 [BUILD A PLAN]
[GEAR 2 TOOLS][FOCUS NONE][MODE SOFA]
NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN.
FULL A   4 MOVES            ^ v edit trash
```
- Folded: three cells in one row, 44 dp high. Texts: `GEAR 2 TOOLS`, `FOCUS NONE`, `FOCUS ARMS + CORE`, `MODE SOFA`.
- A tap on a cell opens its control **inline** under the strip. One cell is open at a time. No small sheet: a sheet on a sheet is a new screen.
  - GEAR: the CHALK gear rack. `MY GEAR`, small text `TAP TO LIGHT WHAT YOU HAVE.`
  - FOCUS: the six CHALK body tags. `FOCUS`, small text `PICK UP TO 2. PICK NONE FOR A BALANCED PLAN.`
  - MODE: the setup `DifficultyCard` (`DIFFICULTY`, the mode name, its line, the slider).
- The cells show the saved values: my gear, the profile mode, the last focus. A change saves at once. Only BUILD A PLAN changes the plan (D162 holds).

## Height
The sheet is 82% of 790 = 648 dp.
- Title row 58, strip 52, fixed line 22 = 132 dp: 74 dp more than today, at all times.
- Folded: 516 dp stay. An open day with 4 moves (about 330 dp) and two folded days fit.
- Rack open (about 195 dp): 320 dp stay. Tags about 110, difficulty about 130. The sheet scrolls as one.

## Flow in the setup
1. READY: tap `BUILD ME ONE`.
2. The plan sheet opens. The app presses BUILD A PLAN. No dialog: there are no days. DAY 1 is open.
3. Optional: tap FOCUS, pick ARMS, tap `BUILD A PLAN`, then `REPLACE`.
4. `DONE`, then `LET'S GO!!!`. Shortest path: 3 taps, as today.

`I HAVE MY OWN` opens the same sheet. Nothing is pressed.

## Flow later
1. EDIT PLAN: change a cell or not. Tap `BUILD A PLAN`.
2. The plan has days: the shared dialog (D136). `REPLACE YOUR PLAN?` / `ALL DAYS GO.` / `KEEP` / `REPLACE`.
3. `REPLACE`: the new plan, DAY 1 open. In an open workout the chip is off.

One dialog rule: the plan has days = ask. One label: no MAKE ME ANOTHER, a second label is a variant.

## New and reused code
- Reused: `PlanSheet`, `_Chip`, `confirmRemove`, the `summary.planReplace*` keys, `DifficultyCard` (public), `store.toggleGear`, `store.litTools`.
- Small change: `_GearRack` and `_BodyTag` become public. The rack gets a mode where a tap lights a tool.
- New: the strip, the focus key on the phone, the auto-press flag, the mode passed in and out of the sheet in the setup (no profile is saved yet there).
- Removed: `_PasteSheet`, `paste.dart`.

## Why it is ONE screen
The strip is there at every open. It has no state made for BUILD ME ONE. The setup only presses a button that is always there.

## Where C is weak
- The new user gets a balanced plan and is never asked for a focus. A user can miss that the cells take a tap.
- A focus change in the setup needs the REPLACE dialog for a plan the user did not make.
- A mode change in the strip changes the XP rate from the plan sheet.

## Concept A (CHALK asks)
- CHALK gets a build action for one entry only. That is a CHALK variant.
- A tap in the CHALK rack is a filter; the builder needs a tap that lights.
- CHALK has no difficulty control. The new user lands in CHALK, not on the plan screen.

## Concept B (suggest per day)
- Good: close to the owner's words. A user can refresh one day.
- "Gear and focus set once in one place" still needs a place. That place is C's strip.
- A one-day build cannot balance the cycle. Each refresh also needs a dialog.

## Scores (1-10; build cost: 10 = cheap)
| | Owner fit | New user | Build cost |
|---|---|---|---|
| A | 4 | 5 | 6 |
| B | 7 | 6 | 4 |
| C | 8 | 7 | 6 |
