# 06: Day swipe

**What to build:** The day pages follow the finger (D482, D485).

**Blocked by:** 05

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] The pages follow the finger; release snaps to the page more than half in view, or one page on after a fast flick.
- [ ] No wrap-around: a pull past the first day or + NEW WORKOUT bounces back.
- [ ] Pages follow the plan order, then + NEW WORKOUT; the Home opens on today's page; today stays the day after the last trained one (D124).
- [ ] A day opens only when the swipe settles; a half swipe keeps the draft. Neighbour pages take no taps.
- [ ] The lock from the first set to SAVE or DISCARD stays (D448). A sideways slip on a held +/- button does not drag the page.
- [ ] The title row's name slides with its page; the squares stay.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines. On-screen word REMOVE (D414).
- [ ] Reuse: `showChalkSheet`, the DAY sheet, `PxIcon('trash')`, the shared confirm dialog. No new package (D26).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `home-cards` (fetch first, keep both sides' intent), rerun touched tests, push `home-cards`. Never `main`.
