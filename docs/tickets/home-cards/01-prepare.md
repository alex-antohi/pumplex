# 01: Prepare the Home code

**What to build:** Nothing changes on screen. The Home list code is split so later tickets do not collide, and the store gets the functions the later tickets need.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] The Home list is split into separate files: the exercise card, the day title area, and the day pager. The old widget keys stay.
- [ ] The store can give the cards of any day page without opening it (for the peek and the day row).
- [ ] The store can move an exercise in a plan day to an index, and move a plan day to an index (the old one-step moves use these).
- [ ] The store can remove an exercise with its logged sets, with the XP counted again (D479), and say if it was the day's only exercise.
- [ ] The store can make a new plan day with its first exercise in one step (D483).
- [ ] Test helpers for a long press, a move and a release exist in the flow test support.
- [ ] All flow files and the touched tests pass unchanged; no screen change.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [ ] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.
