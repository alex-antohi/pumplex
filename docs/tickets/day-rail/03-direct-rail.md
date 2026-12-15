# 03: The direct rail (5 days or fewer) and 1 day

**What to build:** With 5 plan days or fewer, all days fit in the rail and the spot goes straight to the place under the finger, with no sliding. With 1 day, the day still lifts so the lifter can drop it on the trash.

**Blocked by:** 02

**Status:** built (device check by Day drag strip)

**Spec:** [SPEC.md](SPEC.md). Mockup: `docs/moodboard/day-strip/index.html`, demo A.

- [x] 5 days: 5 places of 64 dp. 2 to 4 days: wider places that fill the rail (D529, D533). The held day is one place wide.
- [x] The spot is the place under the finger, with 8 dp of hysteresis (`railSlots` / the direct rule from 01). No step timer runs in this mode.
- [x] 1 day: the rail shows only its spot; a drop in the rail changes nothing; the trash works (D529).
- [x] Flow tests: 1, 2, 4 and 5 days; the hysteresis (a finger on the line does not flip the spot); drop at each end.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [ ] The card drag does not change (D518, D519, D522): its tests pass unchanged. Old day tests move to the new behaviour, never weakened.
- [ ] Run only the touched test files (repo CLAUDE.md); `flutter analyze lib test` is clean; `graphify.exe update .` after code changes.
- [ ] New texts in en and ro. No joke, tagline or flavour lines, and no hint text in the rail.
- [ ] Reuse the app's parts: the lift engine (`LiftList`), the trash target and its REMOVE THIS DAY? question, the store's move-day and remove-day changes, `PxIcon`. No look-alikes, no new package (D26).
- [ ] `docs/product-rules.md` stays true; a new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number; this work owns D620–D639).
- [ ] Work on branch `lift-feel` (or a branch from it); commit and push it. Never `main`, never the main checkout's branch `mockup/set-logging`. Tick the boxes and write a short "Built" section.

## Built

- `DayRail` has a `direct` mode (5 days or fewer): the spot comes from `railDirect` (8 dp hysteresis) on each finger move, no timer. `spotX` gives the spot's place; the drop slides the page there.
- `DayRailView` puts each day at its own place in a direct rail; the spot sits at its place. Only the sliding rail uses slot 2.
- `lift.dart`: every day list with a `railView` uses the rail (1 to any number of days). The held day is one place wide (64 dp, wider with 4 days or fewer). The old row mode stays only for lists without `railView` (`test/lift_test.dart`).
- Tests: new `test/flows/day_rail_direct_test.dart` (1, 2, 4, 5 days, hysteresis, both ends, drop above, trash). `lift_day_test.dart` moved from the row to the rail; its D520 "half page" check became the 64 x 140 cut page.
- No new decision. Not checked on a device (Day drag strip does that).
