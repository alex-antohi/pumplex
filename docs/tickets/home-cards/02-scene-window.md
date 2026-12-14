# 02: Scene window

**What to build:** The scene shows a window of about half the screen (D473).

**Blocked by:** 01

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] The scene keeps its whole-number scale; its shown height is cut from the top to about 230 dp on 360 x 780 and 360 x 791.
- [ ] The full character and the floor are in view; the Buddy bubble, the scene marks (D461), the counter and the set badge are not cut.
- [ ] Header + scene end near the middle so the day title row (ticket 05) fits under it; a test checks they end between 45% and 55% of the screen with the 44 dp title row reserved.
- [ ] The scene keeps one height with any number of sets (D440).

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [ ] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.
