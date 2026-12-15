# 04: Rail polish and removal of the old row

**What to build:** The rail looks and moves like the approved mockup, and the old row-of-pages code is gone.

**Blocked by:** 03

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md). Mockup: `docs/moodboard/day-strip/index.html`, demo A.

- [ ] The rail's mini day: a light cut day page (not the full day page widget): the day name, the count, each exercise as a small card with its title, cut with a fade at the bottom. A lift with 30 days does not drop frames in a profile run.
- [ ] Names (D536): a day with no name shows DAY n by its place, and in the rail the numbers follow the spot. A long name goes on two lines, then gets smaller; never cut. Rail days are not greyed (D496 does not apply); today's day keeps its lime outline.
- [ ] Motion: the rail slides up and the cards fade in 150 ms; on the drop the held day slides into the spot (about 150 ms), then the rail slides down and the cards come back (150 ms). Reduced motion (D207): no slide, no fade, no tilt; everything appears at once.
- [ ] Haptics: light on the lift, on each spot move and on the drop.
- [ ] The held day stays inside the screen: at the lift it is centred under the finger, but never past the left or right edge (seen on the emulator after ticket 02: a few dp past the left edge).
- [ ] Delete the old row mode: the 80 % row, `rowHold`, the sideways edge scroll for days and their tests. Keep `liftTarget`, `edgePull` for cards and every card test.
- [ ] Flow tests for the names, the outline and reduced motion.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [ ] The card drag does not change (D518, D519, D522): its tests pass unchanged. Old day tests move to the new behaviour, never weakened.
- [ ] Run only the touched test files (repo CLAUDE.md); `flutter analyze lib test` is clean; `graphify.exe update .` after code changes.
- [ ] New texts in en and ro. No joke, tagline or flavour lines, and no hint text in the rail.
- [ ] Reuse the app's parts: the lift engine (`LiftList`), the trash target and its REMOVE THIS DAY? question, the store's move-day and remove-day changes, `PxIcon`. No look-alikes, no new package (D26).
- [ ] `docs/product-rules.md` stays true; a new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number; this work owns D620–D639).
- [ ] Work on branch `lift-feel` (or a branch from it); commit and push it. Never `main`, never the main checkout's branch `mockup/set-logging`. Tick the boxes and write a short "Built" section.
