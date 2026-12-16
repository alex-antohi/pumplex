# 06: The nudge

**What to build:** Until the lifter has logged 3 sets in the app, each newly opened set nudges right once (D512, D517). Runs beside ticket 05.

**Blocked by:** 03

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] "Sets logged in the app" is counted from the saved sessions and the open one; no new saved data.
- [ ] Below 3, a newly opened set nudges once; not after DONE or a delete, not with reduced motion; a touch stops it; taps during it hit the button under the finger.
- [ ] A user with 3 or more logged sets before the update never sees it.
- [ ] Test helpers settle the nudge or start as an old user; a test that needs the nudge says so.
- [ ] New flow tests for stories 44–49b of the spec.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse the existing handlers: the LOG SET path, DONE and the set delete in the workout screen. No new package (D26). No `Dismissible` (it commits on a fling).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `swipe-log` (fetch first, keep both sides' intent), rerun touched tests, push `swipe-log`. Never `main`.
