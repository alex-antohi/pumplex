# 05: DONE and delete swipes, set trash goes

**What to build:** The lifter closes an edited set by swiping it right (DONE, D507) and deletes a logged set by swiping it left (D509, D511). The trash on a set goes.

**Blocked by:** 03, 04

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] A logged set open for edit: right = DONE (blue, DONE ✓ / GATA ✓), left = delete (pink, DELETE). A tap on another row still closes it (D507).
- [ ] A closed logged row: left = delete; right does nothing; a tap still opens it for edit (D445).
- [ ] DONE and delete call the existing handlers: no question, −1 SET, delete sound, light haptic, XP counted again, draft again on the last set, the row open before opens again (D446, D428, D457, D459).
- [ ] The trash on a set goes, with its key and text. The lift trash for cards and days stays (D478, D479).
- [ ] Screen reader: a logged set has "Delete set", and "Done" when open (D516).
- [ ] Tests that tapped the set trash (about 10 files) or the bar's DONE move to the swipes; the logged-sets flow file is rewritten, with its Romanian 1.6 fit test.
- [ ] New flow tests for stories 22–38 of the spec.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse the existing handlers: the LOG SET path, DONE and the set delete in the workout screen. No new package (D26). No `Dismissible` (it commits on a fling).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `swipe-log` (fetch first, keep both sides' intent), rerun touched tests, push `swipe-log`. Never `main`.
