# Day rail and unlimited plan days: spec

**Labels:** ready-for-agent
**Status:** written 15 Dec 2026 from the owner's grill answers. Next: Fable advisor review, then to-tickets.
**Branch:** `lift-feel` (holds the card drag that the owner likes, the decisions and the mockup).
**Prototype:** `docs/moodboard/day-strip/index.html`, demo A (owner pick, 15 Dec 2026).
**Decisions:** D528–D532 in `docs/decisions.md`. Rules in force: `docs/product-rules.md`.
**Glossary:** **Day rail** (new), **Lift** (changed) in `GLOSSARY.md`.
**Not built yet.**

## Problem Statement

The lifter changes the order of the plan days with a long press on the day name. On `lift-feel` the
held day lifts in place, and the other days show in a row of pages at 80 % of the screen width. The
owner says the exercise card drag feels great, but the day drag still feels bad:

- Only one 80 % page is on the screen. The lifter cannot see where the day will go.
- A move of one place needs about 224 dp of a 360 dp screen.
- For two or more places the lifter must wait at the screen edge, and the edge scroll is slow.
- The lifter cannot see all the days at once, so the first or the last day hides the others.

Also, a plan has at most 7 days. The owner wants no limit.

## Solution

**The Day rail.** The lifter holds the day name for 400 ms. The day pops up as a narrow cut page
under the finger, and the **Day rail** slides up into the lower half of the free space. The rail is a
row of narrow cut pages of the plan days, with an empty spot for the held day in the middle and two
days on each side. The lifter drags the day down into the rail. Over a day on the left or right, the
rail slides one day at a time, so the spot moves. Over the spot, the rail stops. The lifter lets go,
and the day goes into the spot. The rail goes down, and the moved day's page shows again.

**No limit on plan days.** The lifter can add as many plan days as they want. The day squares show 7
at a time and keep the open day's square in view.

## User Stories

### Lift a day

1. As a lifter, I want to hold the day name for 400 ms to lift the day, so that I can change the order of my plan days.
2. As a lifter, I want the lifted day to pop up under my finger, so that I feel I hold it.
3. As a lifter, I want the lifted day to look like a small version of its page (name, count, exercise cards), so that I know which day I hold.
4. As a lifter, I want the lifted day to keep the same shape and size while I drag it, so that nothing jumps under my finger.
5. As a lifter, I want the lifted day to be cut at the bottom with a fade into the background colour, so that it is not too tall and nothing shows through it.
6. As a lifter, I want a short haptic on the lift, so that I feel the lift happened.
7. As a lifter, I want the lift to work only before the first set, so that I cannot change the plan order in the middle of a workout.
8. As a lifter, I want LAST TIME and + NEW WORKOUT to stay where they are, so that only real plan days move.

### The Day rail

9. As a lifter, I want a row of my plan days to slide up when I lift a day, so that I can see where the day can go.
10. As a lifter, I want the rail to fill the lower half of the space between the scene and LOG SET, so that the days in it are big enough to read.
11. As a lifter, I want each day in the rail to be a narrow cut page with its name, count and exercise cards, so that I can tell the days apart.
12. As a lifter, I want the days in the rail to fill the rail with no empty space, so that the screen is used well.
13. As a lifter, I want the held day's empty spot in the middle of the rail with two days on each side, so that I always see the neighbours of the place where the day will go.
14. As a lifter, I want the rail to slide one day at a time while I hold the day over a day on the left or right, so that I can move the spot to any place.
15. As a lifter, I want the rail to slide faster over the outer day than over the inner day, so that I can travel far quickly and still stop exactly.
16. As a lifter, I want the rail to stop when I hold the day over the spot, so that I can choose the place calmly.
17. As a lifter, I want a short haptic each time the spot moves one place, so that I can count the places without looking.
18. As a lifter, I want only plan days in the rail, so that LAST TIME and + NEW WORKOUT are never targets.
19. As a lifter with 4 plan days or fewer, I want all my days to fit in the rail in wider places, so that I do not need to slide.
20. As a lifter with 4 plan days or fewer, I want the spot to go to the place under my finger, so that the move is direct.
21. As a lifter with only one plan day, I want the day to still lift, so that I can drop it on the trash.
22. As a lifter with many plan days, I want the rail to work the same way with any number of days, so that a long plan is still easy to order.

### Drop

23. As a lifter, I want to let go with the day in the rail (from 30 dp above it) to put the day in the spot, so that the new order is saved.
24. As a lifter, I want a drop above the rail to change nothing, so that I can cancel by letting go high up.
25. As a lifter, I want the day to slide into the spot on the drop, so that I see where it went.
26. As a lifter, I want the rail to slide down and the moved day's page to show after the drop, so that I am back on the normal screen.
27. As a lifter, I want the moved day to stay the open day, so that I do not lose my place.
28. As a lifter, I want the day squares to show the new order at once, so that the order is clear.

### Trash

29. As a lifter, I want the trash at the top right to stay while a day is lifted, so that I can still remove a day.
30. As a lifter, I want a drop on the trash to always ask REMOVE THIS DAY?, so that I do not lose a day by mistake.
31. As a lifter, I want only my finger point to decide if the drop is on the trash, so that the big lifted page does not delete by accident.

### Access and motion

32. As a lifter who uses a screen reader, I want Move earlier and Move later on the day name to stay, so that I can order days without a drag.
33. As a lifter with reduced motion, I want the rail and the page to appear at once with no slide or fade, so that nothing moves that I do not need.

### Unlimited plan days

34. As a lifter, I want to add as many plan days as I want, so that my plan fits my training.
35. As a lifter, I want + NEW WORKOUT to show with any number of plan days, so that I can always add a day.
36. As a lifter, I want SAVE AS PLAN DAY and PLAN DAY to work with any number of plan days, so that I am never told the plan is full.
37. As a lifter, I want a backup with any number of plan days to load, so that a long plan is safe.
38. As a lifter, I want the day squares to show 7 at a time, so that the day name in the title row is never crushed.
39. As a lifter, I want the open day's square to stay in view, so that I always see where I am.
40. As a lifter, I want the squares to slide when the open day changes, so that I see the move.
41. As a lifter, I want a tap on a square to still open that day's page, so that the squares stay useful.
42. As a lifter in a workout, I want the squares to stay and a tap on them to do nothing, as now, so that the workout day does not change.

### Things that do not change

43. As a lifter, I want the exercise card drag to stay exactly as it is now, so that the part that feels great is not broken.
44. As a lifter, I want the sideways swipe between day pages to stay as it is, so that I still browse days the same way.

## Implementation Decisions

### The Day rail replaces the row mode of the lift engine

- The lift engine has two modes: the vertical mode (exercise cards) and a sideways row mode (days).
  The vertical mode does not change. The row mode is replaced by the Day rail.
- The row mode parts that go: the row of pages at 80 %, the 0.75-step swap with hysteresis, and the
  sideways edge scroll for days. The trash check, the long-press timing, the haptics and the
  reduced-motion switch stay shared.
- The held view of a day is a narrow cut day page: 64 dp wide, 140 dp high, a fade into the
  background colour at the bottom (not see-through, D522). It is tilted by about 2 degrees and is
  about 6 % bigger while held. It keeps this size from the lift to the drop. Its top centre stays at
  the finger point where the finger holds it (on the name).
- The rail geometry, from the mockup:
  - The free space is from the bottom of the scene to the top of LOG SET (about 438 dp on a
    360 x 780 dp phone). The rail takes the lower half (about 219 dp) and has a top border.
  - Each place is 64 dp wide with 6 dp gaps and 8 dp side padding: 5 places on a 360 dp screen.
    Each day fills the rail's height, less a 6 dp margin at the top and bottom.
  - 5 or more plan days: the spot is in the middle place. Place `p` of the order shows at slot
    `2 + (p - spot)`. Days that do not fit are outside the screen.
  - 4 plan days or fewer: the places widen to fill the rail. There is no sliding. The spot is the
    place under the finger.
- The rail's mini day is a cut day page: the day name (Anton), the count, and each exercise as a
  small card with its title. It is cut at the rail's height with a fade at the bottom.
- The rail zone starts 30 dp above the rail's top. The finger point (not the held view) decides if
  the finger is in the zone.
- Spot movement with 5 or more days, while the finger is in the zone:
  - The slot under the finger decides: over the middle slot, no move. Over an inner side slot, the
    spot moves one place toward that side every 380 ms. Over an outer side slot, every 200 ms.
  - The spot stops at the first and the last place.
  - Each move gives a short haptic.
  - When the finger leaves the zone, the spot goes back to the day's own place.
- The drop: in the zone, the day moves to the spot's place. The held view slides into the spot in
  about 150 ms, then the rail slides down and the page fades in (150 ms). Out of the zone, nothing
  changes. On the trash, the existing REMOVE THIS DAY? flow runs.
- Timing: the rail slides up and the page fades out in 150 ms. Reduced motion: no slide, no fade, no
  tilt.
- The rail is a pure layout plus a small state machine. Put the slot geometry and the spot rule in
  pure functions next to the existing lift math (like `liftTarget` and `edgePull` now), so they can
  be unit tested without widgets. For example:
  - `railSlots(count, width)`: the place width and the slot x positions for a plan of `count` days.
  - `railStep(slotUnderFinger, spot, count)`: the direction and the period of the next spot move
    (none, inner 380 ms, outer 200 ms), and the place under the finger for 4 days or fewer.
- The day list callbacks stay: the drop calls the existing "move day to place" store change, and the
  trash calls the existing day removal with its question. The rail adds no new store change.
- The page under the held day fades out while the rail is up. The day title row and the scene stay.
  The trash shows at the top right over the scene, as now.

### Unlimited plan days

- The plan's day cap goes. The plan keeps a list of only its real days (no fixed slots), so the
  saved data does not change.
- The plan constructor stops cutting the list to 7 days.
- The backup check stops refusing a backup with more than 7 days. The other checks (unique day ids)
  stay. An older app version refuses such a backup; that is accepted (D531).
- The "plan is full" state goes from the store. Every place that used it changes: + NEW WORKOUT and
  its square always show; PLAN DAY and SAVE AS PLAN DAY always work; the PLAN IS FULL bubble goes,
  with its strings in both languages.
- New day ids stay unique for any number of days.

### Day squares

- The day title row shows at most 7 squares at a time; the + square counts as one of the 7.
- The squares sit in a clipped, sideways window. The window keeps the open day's square in view: it
  moves only when the open square would leave the window, and then just enough to show it.
- The fill already slides from square to square with the page (D502). The window slide follows the
  same page position, so the fill and the window move together.
- Today's lime outline, the tap targets, the screen-reader labels and the workout rule (a tap does
  nothing) stay.

## Testing Decisions

- A good test checks what the lifter sees and what is saved, not how the widgets are built. Drive
  the app with a long press and moves, then check the order of the days, the open day and the
  squares. Use the widget keys the tests already use for the held view (`lift-float`) and add keys
  for the rail, its days and the spot.
- **Seam 1, pure rail math** (new functions next to the lift math): slot positions for 1, 2, 4, 5 and
  12 days; the spot rule for each slot (none, inner, outer); the stop at both ends; the place under
  the finger for 4 days or fewer. Prior art: the lift math tests for `liftTarget`, `rowHold` and
  `edgePull`.
- **Seam 2, the Home flow** (the highest seam, through the app): lift a day, check the rail and the
  held view; move into the rail and hold over a side day, check that the spot moves at 380 ms and
  200 ms steps; drop, check the new order, the open day and the squares; drop above the rail, check
  that nothing changed; drop on the trash, check REMOVE THIS DAY?; 1 day and 4 days; reduced motion.
  Prior art: the day lift flow tests and the lift widget tests. Rewrite the row-mode tests (80 %
  row, 0.75 step, edge scroll) for the rail; delete the ones that test only the old row.
- **Seam 3, the plan and the store**: a plan with 12 days keeps all 12; + NEW WORKOUT, PLAN DAY and
  SAVE AS PLAN DAY work at 8 or more days; no PLAN IS FULL; a backup with 12 days loads; day ids stay
  unique. Prior art: the plan tests, the home cards store tests and the backup tests. Change the tests
  that hard-code 7 as a limit.
- **Day squares**: with 12 days, the title row shows 7 squares, the open day's square shows for the
  first, a middle and the last day, and the day name keeps its width. Prior art: the title row flow
  tests.
- The card drag tests must pass unchanged. They prove that the card drag did not change.
- Run only the touched test files while working (repo CLAUDE.md). Check the feel on the OPPO with a
  release build at the end; feel cannot be judged from screenshots, so ask the owner to try it.

## Out of Scope

- Moving an exercise to another day (owner, 15 Dec 2026: later).
- A copy of a day or an exercise.
- Any change to the exercise card drag (D518, D519, D522).
- Any change to the sideways swipe between day pages.
- NOT IN THE PLAN: it is already gone (D489). Its repair for old saves (D493) stays.
- A cap or a warning for very many days.

## Further Notes

- Branch `lift-feel` is not merged into `main`. `main` has D526 (one dark theme) and D527 (no LAST
  line, no card counter) since 15 Dec 2026. Both branches add rows at the end of `docs/decisions.md`,
  so a merge has a small conflict there: keep all rows in number order.
- On `lift-feel` the held day lifts in place with the 80 % row (D521, D523). The first ticket can
  start from that code: the vertical mode and the trash stay, and the row mode is replaced.
- The mockup's demo B (up and down list) is not chosen. It stays on the page as a record.
- With very many days (for example 30), the fastest slide from one end to the other takes about 6 s.
  The owner accepted this (no cap).
- No joke, tagline or flavour text in any new UI (owner rule). The rail has no hint text.
