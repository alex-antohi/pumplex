# 04: Rail polish and removal of the old row

**What to build:** The rail looks and moves like the approved mockup, and the old row-of-pages code is gone.

**Blocked by:** 03

**Status:** built (device check pending)

**Spec:** [SPEC.md](SPEC.md). Mockup: `docs/moodboard/day-strip/index.html`, demo A.

- [x] FIRST (owner feedback, 15 Dec 2026: "the days while dragged should keep more of their original look, like before the change, not just the title and the rest empty"): each rail place and the held day show a scaled-down copy of the REAL day page (the same widget the old row of pages used: its exercise cards, set rows and colours), scaled to the place width and cut at the place height with the fade into the background colour (D522). Reuse the real day page widget; do not build a look-alike. Build only the places on screen (and their neighbours), so a lift with 30 days does not drop frames in a profile run. If the scaled page is unclear at 64 dp, make a quick before/after mockup in `docs/moodboard/day-rail/` and ask the main session (for Mno) before building.
- [ ] Device check after the fix, with before and after screenshots (the main session runs it).
- [x] Names (D536): a day with no name shows DAY n by its place, and in the rail the numbers follow the spot. A long name goes on two lines, then gets smaller; never cut. Rail days are not greyed (D496 does not apply); today's day keeps its lime outline.
- [x] Motion: the rail slides up and the cards fade in 150 ms; on the drop the held day slides into the spot (about 150 ms), then the rail slides down and the cards come back (150 ms). Reduced motion (D207): no slide, no fade, no tilt; everything appears at once.
- [x] Haptics: light on the lift, on each spot move and on the drop.
- [x] The held day stays inside the screen: at the lift it is centred under the finger, but never past the left or right edge (seen on the emulator after ticket 02: a few dp past the left edge).
- [x] Delete the old row mode: the 80 % row, `rowHold`, the sideways edge scroll for days and their tests. Keep `liftTarget`, `edgePull` for cards and every card test.
- [x] Flow tests for the names, the outline and reduced motion.

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [x] The card drag does not change (D518, D519, D522): its tests pass unchanged. Old day tests move to the new behaviour, never weakened.
- [x] Run only the touched test files (repo CLAUDE.md); `flutter analyze lib test` is clean; `graphify.exe update .` after code changes.
- [x] New texts in en and ro. No joke, tagline or flavour lines, and no hint text in the rail.
- [x] Reuse the app's parts: the lift engine (`LiftList`), the trash target and its REMOVE THIS DAY? question, the store's move-day and remove-day changes, `PxIcon`. No look-alikes, no new package (D26).
- [x] `docs/product-rules.md` stays true; a new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number; this work owns D620–D639).
- [x] Work on branch `lift-feel` (or a branch from it); commit and push it. Never `main`, never the main checkout's branch `mockup/set-logging`. Tick the boxes and write a short "Built" section.

## Built (15 Dec 2026, branch claude/day-rail-04-af83bd)

- Mockup with real renders: `docs/moodboard/day-rail/index.html` (before, A whole page, B cut page). Owner picked B; D621 (renumbered at the merge: D620 is "today keeps its place"). Result: `t04_after_B.png`.
- Rail days and the held day: `_railDay` in `workout.dart` scales the real page (the `_peek` cards, not greyed) so 180 dp fill the place (at most 0.5), cut right and bottom, fade (D522). Name: `RailDayName` (day_title.dart), DAY n by the place with the held day in the spot, two lines then smaller. Today: lime outline (`rail-today`). Only on-screen places (and one beside each end) are built.
- Held day: kept inside the screen and above LOG SET, its tilt and size counted (`_Held.keep`). Reduced motion: no tilt.
- Drop in the zone: slides into the spot and lies flat (150 ms), then goes down with the rail while the cards come back (150 ms).
- Haptics: light on the lift, each spot move and the drop.
- Old row mode gone: `rowHold`, the 80 % row, the day edge scroll, `_dayPage` and their tests. `LiftList.view` is for cards; days need `railView(context, index, place)`.
- Tests: `test/flows/day_rail_polish_test.dart` (new), `day_rail_test.dart`, `day_rail_direct_test.dart`, `lift_day_test.dart`, `lift_exercise_test.dart` (unchanged, passes), `lift_test.dart`, `lift_math_test.dart`.
- Not done here: the device check and a profile run with 30 days (the main session runs them).
