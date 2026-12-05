# Round 4: rules keeper (collisions and consistency)

## 1. Is the grouped selection a second CHALK?

Yes, if it is a new screen. No, if it is CHALK itself.

Three facts:
- CHALK search is AND over all picked words (`_has`, `lib/game/chalk.dart`). CHEST + ARMS as picked words gives almost nothing. So FOCUS cannot be picked words.
- The loot card is about 650 dp high (shot 12). It cannot sit in a sideways row.
- CHALK with no word picked shows only a hint line (D86). That place is free.

My rule: **the grouped list is the CHALK results list with no word picked.** One row per body part. Each row holds the MOVE SELECTION tiles (`_MoveTile`, shot 38). A tile opens the existing loot card. FILTERS opens the visual map. No new card, no new sheet.

All three ADD EXERCISE entries (plan day, HOME, workout) call `showChalkSheet`. They must open the same first screen.

## 2. GEAR and FOCUS are hints, never filters

D89: lit tools come first, no lift is hidden. FOCUS gets the same rule: focus rows first, then the other parts. Then:
- **D143 holds.** Nothing is picked. FOCUS is an order.
- **D145 holds.** Back from a card drops the move word.
- **D144 holds.** The card stays after an add. The rows keep their sideways place.
- **D162 holds.** No MODE on the plan screen. Round 2 answer 1 (the builder saves the mode) goes.
- **D158 holds.** The READY GEAR row must show the new value.

## 3. Draft decisions

- **D163.** The YOUR PLAN row has BUILD A PLAN at the right. PASTE MY LIST is removed (D125, D146 marked removed). Under the row: two folded cards, MY GEAR and FOCUS, and the line NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN. No MODE. Changes D123, D134.
- **D164.** The MY GEAR card shows the CHALK rack. A tap lights a tool or puts it out, and saves "my gear". In CHALK a tap still filters and a long-press lights. Changes D89.
- **D165.** FOCUS is 0 to 6 body tags, one value for the app, kept on the phone, not in the backup. It is an order, never a filter.
- **D166.** CHALK with no word picked shows rows by body part: focus parts first, my-gear moves first in a row. Sideways for more, down for the next part. A tile opens the move's card. FILTERS opens the visual map. FORGE IT ends the list once. Same from every entry. Changes D87, D86, D82.
- **D167.** BUILD A PLAN builds from my gear, FOCUS and the profile mode. With days it asks the shared confirm. It is off in a workout. BUILD ME ONE presses it. Changes D141, D122; extends D136.

## 4. One value or two

- **GEAR: one value.** The card writes `my_gear_v1` (`store.toggleGear`). It is in the backup already. The class only gives the start.
- **FOCUS: one value, per app.** Key `plan_focus_v1`, phone only (as D75, D76). The backup version stays.

## 5. FOCUS and the day type chips

They can disagree: LEG DAY with FOCUS CHEST. With the hint rule nothing is hidden, so the harm is small. The type stays a label (D133). Park SUGGEST EXERCISES: the rows do its job.

## 6. Where it goes wrong

Hand builder:
- FOCUS as a filter hides squats from an ARMS user. Hence the hint rule.
- A GEAR or FOCUS change does not change saved days. Test it.
- BUILD A PLAN sits in the title row. A wrong tap must meet KEEP / REPLACE.

I HAVE MY OWN:
- With 0 days the cards show first, and ADD EXERCISE needs ADD DAY. Keep ADD DAY on the first screen.
- BUILD A PLAN with 0 days asks nothing. One wrong tap gives a full plan.
- In the setup, check that `toggleGear` uses the class of step 1, not an old profile.

## 7. Smallest build

1. Builder rules A-C and the focus input. Tests only.
2. Remove PASTE MY LIST (`paste-removal-map.md`).
3. BUILD A PLAN in the title row, the confirm, BUILD ME ONE presses it.
4. MY GEAR and FOCUS cards (`_GearRack`, `_BodyTag` public; a tap-lights flag; the focus key).
5. CHALK no-word rows, for all three entries.

## Questions for the owner

1. FOCUS in ADD EXERCISE: an order (focus rows first, all parts shown) or a filter (only focus rows)? My pick: an order.
2. Do all ADD EXERCISE buttons (plan day, HOME, workout) open the rows first, with the visual map behind FILTERS? My pick: yes, one CHALK.
3. On a typed day (LEG DAY), do the type's parts come before the FOCUS parts? My pick: later, not in this build.
