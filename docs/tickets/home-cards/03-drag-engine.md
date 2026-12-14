# 03: Drag engine

**What to build:** One reusable lift-and-drag part for cards and days, tested alone, not yet on the Home.

**Blocked by:** 01

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] A long press of about 400 ms lifts a snapshot into an overlay: tilt about 3 degrees and a bigger shadow; reduced motion (D207) gives no tilt animation.
- [ ] Vertical and horizontal modes; the other items animate aside; index maths is pure and unit-tested.
- [ ] Edge scroll near the ends of the scroll area.
- [ ] A trash target can be placed outside the list; only the finger point decides a drop on it (D486).
- [ ] While lifted, every other tap and swipe is blocked.
- [ ] A light haptic on lift and on drop.
- [ ] Callbacks: lifted, moved to index, dropped at index, dropped on trash, cancelled.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [ ] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.
