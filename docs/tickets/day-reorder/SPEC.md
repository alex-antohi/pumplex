# Day order list: spec

**Labels:** ready-for-agent
**Status:** written 16 Dec 2026. Owner chose option B of the mockup (16 Dec 2026).
**Branch:** `claude/day-drag-explore-a806be` (mockup and these tickets).
**Prototype:** `docs/moodboard/day-reorder/index.html`, option B.
**Decisions:** proposed D660–D664 (in the mockup page). Ticket 01 writes them into `docs/decisions.md` and `docs/product-rules.md`.
**Not built yet.**

## Problem Statement

Today a 400 ms long press on the day name lifts the day, and a day grid 3 wide comes up to drop it in
(D528–D538, D620–D624, D650, D655–D658). The owner does not like it after several rounds:

- The day name also takes a tap (the DAY sheet), and it sits on the sideways day pager. On the phone,
  one long press did not lift the day.
- At the lift the cards fade and the grid slides up: the target is in a new picture while the finger holds.
- The grid has about 420 dp. A held day near the bottom is cut by the screen edge. 7 days already
  need scroll zones; 15 days need a long scroll while held.
- Each round added tuned numbers (12 dp hysteresis, 60 dp exit, 56 dp zones, 840 dp a second).

## Solution

The order of the plan days goes into the DAY sheet that a tap on the day name already opens
(`showDaySheet`, `showBrutalSheet`).

- Under the day name button, a label ORDER and one row for each plan day: the place number, the
  day name (or DAY n by its place), and `PxIcon('trash')`.
- The place numbers do not move. A lime TODAY tag stays on today's place (D620): the day that lands
  there is today.
- A long press on a row lifts it with the held-card look (pink 3 dp border, 1.03 size, no tilt,
  D518). The other rows slide. While a row is held, the list scrolls at its top and bottom edges.
  The drop sets the order (`LogStore.moveDayTo`). The open day stays open.
- The trash on a row asks REMOVE THIS DAY? (the same question and path as now, D480).
- With 1 plan day: one row, no drag, only the trash.
- Only before the first set. After the first set the sheet shows no ORDER. LAST TIME and
  + NEW WORKOUT are not in the list.
- The lift on the day name and the day grid go. A long press on the day name does the same as a tap.

## User Stories

1. As a lifter, I tap the day name and see all my plan days in order, with their place numbers.
2. As a lifter, I see which place is TODAY, so I know which day will be today after a move.
3. As a lifter, I hold a day row and move it up or down; the other rows make room; I lift the finger
   and the order is saved. The day squares on Home show the new order.
4. As a lifter with 15 days, I scroll the list with one finger; while I hold a row near the list's
   top or bottom edge, the list scrolls.
5. As a lifter, I tap the trash on a row, answer REMOVE THIS DAY?, and that day goes.
6. As a lifter, I long-press the day name and the DAY sheet opens, as with a tap.
7. As a lifter after the first set, I see no ORDER list: the order does not change during a workout.
8. As a screen-reader user, each row reads its place, TODAY if it is today's place, and its name,
   with the actions Move up, Move down and Remove (labels of D484).
9. With reduced motion, rows do not slide; the drop changes the order at once.

## Implementation Decisions

- Use Flutter's `ReorderableListView` (or `SliverReorderableList`) with
  `ReorderableDelayedDragStartListener`, inside the existing DAY sheet. No new package (D26).
  Its `proxyDecorator` gives the held-card look; its auto-scroll gives the edge scroll.
- Reuse: `showDaySheet` / `DaySheet` (`lib/views/day_sheet.dart`), `PxIcon('trash')`, the existing
  `_removeDay` question path in `lib/views/workout.dart` (move it so the sheet can call it, or pass a
  callback), `LogStore.moveDayTo`, `dayPageName` for DAY n names. No look-alike controls.
- New texts: ORDER and TODAY only (en and ro). No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Remove: `LiftHandle` on the day name (`day_title.dart` `_handle`), the day part of the lift and the
  Day rail / grid (`lib/views/day_rail.dart`, day code in `lib/views/lift.dart`), and their tests.
  The card drag (D518–D522) stays.

## Testing Decisions

- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real
  insets, EN 1.0 and RO 1.6. Cases: 2, 7 and 15 days; TODAY tag after a move; trash with the
  question; 1 day; after the first set; the semantics actions; reduced motion.
- Old day-lift and day-grid tests are moved to the list or removed with the code, never weakened.
- Phone check on both phones (`com.alex.pumplex` only): 7 and 15 days, a drag to the list's bottom
  edge, the trash.

## Out of Scope

- Moving an exercise to another day.
- Renaming (it stays as now in the DAY sheet).
- The card drag on Home.
