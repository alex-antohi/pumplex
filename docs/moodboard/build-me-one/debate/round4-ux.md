# Round 4, UX designer: the screens

Sizes are from the real shots (1080 px = 360 dp). The sheet starts at 143 dp. Today the plan ends at 670 dp of 790, so 120 dp are free.

## 1. YOUR PLAN

**Title row.** `YOUR PLAN` at the left. The chip `BUILD A PLAN` at the right, violet, as PASTE MY LIST was.

**The cards.** Put GEAR and FOCUS side by side in one row, 44 dp high. Two full-width cards cost 110 dp and push DONE off the screen. One row costs 52 dp.

Collapsed look (the VIBE SELECTION header style, with the small arrow):

- `GEAR` + the icons of the lit tools, max 3, then `+2`.
- `FOCUS` + the part names: `ARMS`, or `ARMS, CORE`. Empty: `FOCUS · NONE`.

Open look. A tap opens the section under the card row, full width.

- GEAR open: the real GEAR RACK, with `TAP A TOOL`. A tap lights a tool or puts it out. BODY WEIGHT stays lit. It writes to my gear (D89).
- FOCUS open: the real lifter panel with the six body tags, and `PICK UP TO 2`. No WHOLE BODY row: JUMP, CARRY and CARDIO are not a focus.

**One open at a time.** The rack is about 150 dp, the lifter panel about 180 dp. Both open hide all the days. ADD EXERCISE and BUILD A PLAN close both.

**The line.** `NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN.` sits under the card row, directly above DAY 1. It is about the days. One line, small, grey.

## 2. ADD EXERCISE, grouped

**Header.** `ADD EXERCISE` at the left, `< FILTERS` at the right (the existing link). Under it: the day and its count, for example `PUSH DAY · 3 MOVES`. The count changes at each add.

**Row header.** The part name (`ARMS`), a lime `FOCUS` tag on a focus part, and `SEE ALL >` at the right. `SEE ALL >` opens the existing CHALK results with that part picked: the full move cards with chips.

**One item = one move, not one variant.** The existing move card (12_chalk_results) is about 440 dp high. It cannot sit in a sideways row. So the item is that card, folded: the move name (`BENCH PRESS`), the variant (`DUMBBELL`), and `ADD TO DAY`. Size 140 x 88 dp. Two cards show, plus a part of the third.

**The variant.** The card shows the rack default (as on main). The user changes it with the pencil on the plan row (the existing EDIT sheet), or picks a different one through `SEE ALL >`.

**A tap adds.** The move goes into the day. The screen stays. The card turns lime and shows `IN THE DAY`. A second tap removes it (existing rule).

**How many.** Max 12 cards per row, in the builder order. The last tile is `SEE ALL >`. A row shows only moves that fit the lit gear.

**Row order.** Focus parts first. Then the parts of the day type (PUSH DAY: CHEST, SHOULDERS, ARMS). Then the rest: CHEST, BACK, LEGS, SHOULDERS, ARMS, CORE. With FOCUS empty: all 6 parts, day type first. Four rows fit on the screen (128 dp each).

**End.** `FORGE IT` after the last row. `DONE` fixed at the bottom, as in CHALK.

**`< FILTERS`** opens the existing CHALK picker (09), with nothing picked (D143).

## 3. SUGGEST EXERCISES per day

Remove it. The rows are the suggestion: the first cards of each row are the moves the builder picks. An empty day now takes 3 or 4 taps.

## 4. Weak points and fixes

1. **Rows for focus parts only.** With FOCUS = ARMS, a PUSH DAY shows no chest. Fix: focus sets the order, not the list. All 6 parts always show.
2. **Multi-select focus.** Six picked parts equal no focus. Fix: keep the max of 2 from round 3. At 2, the other tags are grey.
3. **The move card in a sideways row.** It does not fit. Fix: the folded card.
4. **Two ADD EXERCISE screens.** The plan opens the rows, Today opens the picker. That is a variant. Fix: the rows open everywhere; the picker is behind `< FILTERS`.
5. **A gear tap has two meanings.** In CHALK it picks a filter word. On the plan it lights a tool. The owner accepted this, so `TAP A TOOL` must show on the plan rack.

## Open questions for the owner

1. Do the rows show only moves that fit the lit gear, or all moves with the lit ones first (D89 style)?
2. Does ADD EXERCISE open the rows in Today too, or only in the plan?
3. SUGGEST EXERCISES per day: remove it, as proposed?
