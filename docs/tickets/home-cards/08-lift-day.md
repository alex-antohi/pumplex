# 08: Lift and remove a day

**What to build:** Whole days lift, reorder sideways and go to the trash (D480, D481, D484).

**Blocked by:** 07

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] A long press on the day name lifts the whole day page at about 85% with a tilt; the other plan days shrink to about 60% in a row and slide aside; the row scrolls near the screen edges.
- [ ] The drop sets the new order; the squares update after the drop; unnamed days take their name from their place (D485).
- [ ] A drop on the trash always asks (REMOVE THIS DAY?); the last plan day ends the plan.
- [ ] Only before the first set; the LAST TIME and + NEW WORKOUT pages cannot be lifted.
- [ ] The DAY sheet keeps only the name (and SAVE AS PLAN DAY on a one-off); MOVE EARLIER, MOVE LATER and REMOVE DAY go.
- [ ] Screen-reader actions Move earlier, Move later and Remove on the day name (D484).

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [ ] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.
