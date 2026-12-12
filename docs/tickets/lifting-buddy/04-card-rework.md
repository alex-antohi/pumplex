# 04 Card rework

Status: open. Needs owner: no. Spec rules 4, 8. D235.

## What

- The card: move name; a dark LAST TIME / ALL-TIME BEST box (today's data from D111); set rows: set #, kg, ×, reps.
- Done rows are filled. Planned rows (up to the target) are ghost rows with grey planned values. No ticks.
- ONE MORE SET adds one planned row past the target (state per card for this session; not saved as a set, no XP).
- Style: today's palette and fonts, hard shadow, chunky border, as in the mockup.
- Keep the sideways swipe, dots and x / y counter.

## Done when

- Widget tests: 2 DONE → 2 filled rows and the rest ghost; ONE MORE SET → one extra ghost row; UNDO → the row is ghost again.
- Phone check: the card fits on 360 × 780 dp with the dialogue bar.
