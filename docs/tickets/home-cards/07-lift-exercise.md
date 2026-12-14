# 07: Lift and remove an exercise

**What to build:** Exercise cards lift, reorder and go to the trash (D477–D479, D484, D486).

**Blocked by:** 03, 06

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] A long press on a card title lifts it, collapsed to its title, first set row and "..". Drag up or down; others make room; the list scrolls near its edges.
- [ ] The drop writes the order to the plan day; it works during a workout; the open set stays on its exercise; the list does not jump unless the open row is hidden (D444).
- [ ] While lifted, the trash shows at the top right over the scene.
- [ ] A drop on the trash removes the exercise with its sets and XP, with the four questions (none / ITS N SETS GO TOO / <DAY> GOES TOO / both), buttons REMOVE and KEEP.
- [ ] The only exercise takes its day too; the view goes to + NEW WORKOUT; the last plan day ends the plan. No logged set left: the workout is a draft again and the swipe unlocks.
- [ ] On the LAST TIME page the trash is off for its only card. Old empty days still show (D486).
- [ ] Screen-reader actions Move up, Move down and Remove on each card title (D484).

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [ ] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.
