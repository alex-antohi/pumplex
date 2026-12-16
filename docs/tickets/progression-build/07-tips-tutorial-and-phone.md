# 07: Coach line with Tips and the Tutorial, and the phone check

**What to build:** The new-area coach line lives beside Tips and the Tutorial without a clash. Then the whole feature is checked on both phones. (D567, D573)

**Blocked by:** 06, and the tutorial map merged into main

**Status:** ready-for-agent

**Spec:** [SPEC.md](../progression/SPEC.md)

- [ ] The new-area line is not a Tip: it is not in the D601 cap, and TIPS OFF does not stop it.
- [ ] A Tip that comes at the same time waits for its next trigger.
- [ ] During a Tutorial step the line waits until the step ends.
- [ ] Tests for the three cases above.
- [ ] Phone check (CLAUDE.md): on the OPPO (`com.alex.pumplex`, release build, test data), the old test character opens its areas quietly on the first start, and keeps its area. On the Samsung (`tools/phone/check.ps1`), a new character starts in Riptide Shore with 4 locked areas, and the level button sits right of the camera hole. Screens: Home, the Level menu, the AREA tab with a locked area, the LEVEL burst with NEW AREA.
- [ ] Run the whole `flutter test` once, only if the owner wants it.

**Common to every ticket**
- [ ] Do not start before day-rail, swipe-log, the tutorial map and the burger-menu map are merged into main (D573).
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse, no look-alikes: `showBrutalSheet`, `Brutal`, `Pressable`, `PxIcon`, `LevelBurst`, `CoachBubble`, `AreaView`, `CarouselDots`. No new package (D26).
- [ ] `docs/product-rules.md` stays true. A new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into the integration branch `progression` (fetch first), rerun touched tests, push it. Never `main`.
