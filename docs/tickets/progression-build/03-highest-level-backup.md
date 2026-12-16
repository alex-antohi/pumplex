# 03: Highest level in the backup

**What to build:** A backup carries the Highest level, so unlocks move to a new phone, and old or bad files still load. (D555, D557, D571, D572)

**Blocked by:** 02

**Status:** done (branch claude/prog-03)

**Spec:** [SPEC.md](../progression/SPEC.md)

- [ ] The backup stays version 9. The field rides inside the profile; the profile read and write both keep it. No new save key.
- [ ] LOAD with the field: Highest = max(field, level counted from the file). LOAD with no field: the counted level. The old phone's number never stays.
- [ ] A field that is not a whole number from 1 up is ignored: the level is counted from the sets, and the file loads.
- [ ] An old file whose area is above its level keeps that area open (kept area field).
- [ ] LOAD opens quietly: no burst.
- [ ] DELETE CHARACTER wipes the Highest level and the kept area: the next character starts in Riptide Shore at level 1.
- [ ] Tests in the backup flow for each case above.

**Common to every ticket**
- [ ] Do not start before day-rail, swipe-log, the tutorial map and the burger-menu map are merged into main (D573).
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse, no look-alikes: `showBrutalSheet`, `Brutal`, `Pressable`, `PxIcon`, `LevelBurst`, `CoachBubble`, `AreaView`, `CarouselDots`. No new package (D26).
- [ ] `docs/product-rules.md` stays true. A new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into the integration branch `progression` (fetch first), rerun touched tests, push it. Never `main`.
