# Round 3, concept A: CHALK asks

## The idea
The plan screen gets one chip and nothing more. The chip opens the real CHALK. Its body tags and gear rack are the questions.

## Flow in the setup
1. READY: tap `BUILD ME ONE`.
2. The plan sheet opens (no days). The app presses `BUILD A PLAN` for the user. CHALK opens on top.
3. CHALK, build entry:
   - Title: `BUILD A PLAN`
   - The lifter and the six tags: `FOCUS. PICK UP TO 2. PICK NONE FOR A BALANCED PLAN.`
   - `GEAR RACK`: `TAP TO LIGHT WHAT YOU HAVE.`
   - `DIFFICULTY`: the setup control, on the profile mode.
   - `NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN.`
   - Buttons: `BUILD MY PLAN`, `BACK`.
4. `BUILD MY PLAN`: CHALK closes. The plan sheet shows the days, DAY 1 open.
5. `DONE`, then `LET'S GO!!!`. Shortest path: 4 taps.
6. `BACK` with no build: the default plan is built (D147).

## Flow later
1. EDIT PLAN: the chip `BUILD A PLAN` replaces `PASTE MY LIST`. It is off while a workout is open.
2. The same CHALK entry opens. No tag is picked. The rack shows my gear.
3. `BUILD MY PLAN`. If the plan has days, the shared dialog shows over CHALK: `REPLACE YOUR PLAN?` / `ALL DAYS GO.` / `KEEP` / `REPLACE`.
4. `KEEP`: back in CHALK, the answers stay. `REPLACE`: the new plan, DAY 1 open, NEXT UP at DAY 1.

## Difficulty
One row in the CHALK build entry, the same in the setup and later. `BUILD MY PLAN` saves it as the profile mode.

## The plan screen: the result, and why it is ONE screen
The result is only the days, with the real controls. There is no header, no summary line and no folded panel. The sheet has the same widgets in every state, in the setup and in EDIT PLAN. The only change against today is one chip label.

## D143, D87, D89
- **D143: kept, with no exception.** No tag is picked at each open. The last focus is not stored, so draft "New E" goes. The lit rack is my gear, not a picked word.
- **D87: changed for this entry.** The MOVE SELECTION fold, the WHOLE BODY words, the LOADOUT bar and the loot cards do not show.
- **D89: changed for this entry.** A tap lights a tool (owner's answer).

## New and reused
- **Reused:** `showChalkSheet`, `_LifterPanel`, `_BodyTag`, `_GearRack`, `store.toggleGear`, the setup difficulty control, `confirmRemove`, the full plan sheet.
- **New:** a build entry flag in `chalk.dart` (tap = light, max 2 tags, hidden parts, own tag state so `store.chalk` stays empty), two buttons, the chip, about 8 texts (EN, RO).
- **Removed:** `_PasteSheet`, `parsePlanText`, the paste texts.

## Where A is weak
1. **The variant moves to CHALK.** The plan screen is clean, but CHALK gets a second mode.
2. **A tool tap has two meanings.** It lights in the build entry. It filters in ADD EXERCISE.
3. **A new user sees CHALK before the plan.** Two sheets are stacked.
4. **A changed plan needs the focus again.** D143 keeps none.
5. **Risk.** `chalk.dart` is the largest view (59 KB). A flag there can break ADD EXERCISE.

## Concept B
- It is the nearest to the owner's words "suggest exercises".
- "Set once in one place": the place has no name. It becomes a panel again, or goes to PROFILE.
- A day with no type (D133) gives SUGGEST nothing to use.
- Each day row gets a fifth control, and each SUGGEST on a filled day needs a confirm.

## Concept C
- The strip is always there, so it is no variant by the letter.
- A tap on GEAR or FOCUS opens CHALK parts: A's mode problem, in three entries.
- A FOCUS shown as picked breaks D143.

## Scores (1-10)

| | Owner fit | Ease for a new user | Build cost (10 = cheap) |
|---|---|---|---|
| A | 8 | 6 | 5 |
| B | 6 | 7 | 4 |
| C | 6 | 7 | 6 |
