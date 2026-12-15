# 07: The bottom bar goes

**What to build:** Home has no bottom bar (D508). The list runs to the bottom edge and under the system bar (D515). LOG SET is gone; the swipe is the only way to log.

**Blocked by:** 05, 06

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] The workout screen no longer builds the dialogue bar or the stage front.
- [ ] The front height is 0 in every caller of the layout frame (the workout screen and the app shell), so the scene and the shell's lifter agree. The stage front height no longer comes from the bar file.
- [ ] The bar widget, its button sets and its tests go (Home is its only user). The build stays clean.
- [ ] The list's background runs under the bottom inset; the last row scrolls above it; the open set stays fully above it with a margin when the list follows it (D444, D515).
- [ ] The scene keeps its fixed height (D440, D473); FINISH and the add card stay at the end of the list (D451, D504).
- [ ] The LEVEL card burst never covers the open set (D411).
- [ ] Glossary: "Log a set" = a swipe right on the Open set; the Dialogue bar entry says Home has none; "Delete a set" (swipe left) is added.
- [ ] New flow tests for stories 39–43 of the spec. Phone check after the merge on both phones, new character and existing character flows.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse the existing handlers: the LOG SET path, DONE and the set delete in the workout screen. No new package (D26). No `Dismissible` (it commits on a fling).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `swipe-log` (fetch first, keep both sides' intent), rerun touched tests, push `swipe-log`. Never `main`.
