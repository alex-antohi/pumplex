# 02: Tracer: the sliding Day rail (6 or more days)

**What to build:** With 6 or 7 plan days, the lifter holds the day name, and the day pops up as a narrow cut page under the finger with the held card's look. The **Day rail** slides up into the lower half of the free space. The lifter drags into the rail, holds over a side day to move the spot, and drops: the day goes to its new place. This replaces the row of pages at 80 % (D521, D523) for 6 or more days.

**Blocked by:** 01

**Status:** built (branch claude/day-rail-02-40b181)

**Spec:** [SPEC.md](SPEC.md). Mockup: `docs/moodboard/day-strip/index.html`, demo A.

- [x] The rail is its own module. The lift engine hands it only the finger point, the lift, the drop and the cancel; the vertical (card) paths do not change.
- [x] Lift: 400 ms on the day name, before the first set only (D480). The held day is a narrow cut page: one rail place wide (64 dp), 140 dp high, a fade into the background colour (not see-through, D522). The pink 3 dp border, 3 degree tilt and 1.03 size of a held card. Held at its top edge, centred, so the name shows below the finger (D534). It keeps that shape until the drop.
- [x] The day title row stays, with the day name dimmed; only the cards fade out (D535). The trash shows at the top right as now.
- [x] The rail: the lower half of the space between the scene and LOG SET, with a top border; the days fill its height (6 dp margins). The spot is in the middle with 2 days on each side (D528). The rail's days can be simple in this ticket (name and count); ticket 04 makes the full mini day.
- [x] In the zone (the finger point from 30 dp above the rail), the spot steps by `railStep`. The first step comes after one full period; a change between inner and outer starts the period again (D534). A short haptic on each step. Leaving the zone sets the spot back to the day's own place.
- [x] Drop in the zone: the store's move-day change runs; the moved day is the open day; the squares show the new order. Drop above the zone: nothing changes. Drop on the trash: REMOVE THIS DAY? as now (D480, D486).
- [x] The step timer stops on drop, cancel, system back, app pause and dispose: no pending timer in tests.
- [x] Flow tests: lift with 7 days, check the rail, the held view and the dimmed name; step at 380 and 200 ms; the first step waits; drop and check the order and the open day; cancel above; trash. Rewrite the day-lift flow tests for the rail.

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [x] The card drag does not change (D518, D519, D522): its tests pass unchanged. Old day tests move to the new behaviour, never weakened.
- [x] Run only the touched test files (repo CLAUDE.md); `flutter analyze lib test` is clean; `graphify.exe update .` after code changes.
- [x] New texts in en and ro. No joke, tagline or flavour lines, and no hint text in the rail.
- [x] Reuse the app's parts: the lift engine (`LiftList`), the trash target and its REMOVE THIS DAY? question, the store's move-day and remove-day changes, `PxIcon`. No look-alikes, no new package (D26).
- [x] `docs/product-rules.md` stays true; no new decision was needed.
- [x] Work on branch `lift-feel` (or a branch from it); commit and push it. Never `main`, never the main checkout's branch `mockup/set-logging`. Tick the boxes and write a short "Built" section.

## Built

- `lib/views/day_rail.dart`: `DayRail` (spot, step timer, zone; the engine hands it only the finger point, the drop, the cancel) and `DayRailView` (the look). `railSlotAt` joins the rail math in `lift.dart`.
- `LiftList.railView` (new): a day as one narrow place. The engine uses the rail when a day is lifted and the plan has 6 or more days; 5 or fewer still use the old row (ticket 03 replaces it). The card paths did not change.
- The drop slides the held page into the spot (or back to where it was lifted) with the same 150 ms rise, which also fades the cover and slides the rail down. Reduced motion: no animation.
- The rail day is simple (name that shrinks, count, fade); ticket 04 makes the full mini day, names on two lines, today's outline and DAY n that follows the spot.
- Tests: `test/flows/day_rail_test.dart` uses 6 days, not 7: with 7 plan days the title row has 8 squares and the day name is crushed to 4 dp (ticket 06 fixes this). EN and RO 1.6 at 360 x 780 and 360 x 791 for the lift and drop; the step timing, trash, back, app pause and the 5-day fallback at EN 360 x 780.
