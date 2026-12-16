# 07: The bottom bar goes

**What to build:** Home has no bottom bar (D508). The list runs to the bottom edge and under the system bar (D515). LOG SET is gone; the swipe is the only way to log.

**Blocked by:** 05, 06

**Status:** built (train D, waits for review and the phone)

**Spec:** [SPEC.md](SPEC.md)

- [x] The workout screen no longer builds the dialogue bar or the stage front.
- [x] The front height is 0 in every caller of the layout frame (the workout screen and the app shell), so the scene and the shell's lifter agree. The stage front height no longer comes from the bar file.
- [x] The bar widget, its button sets and its tests go (Home is its only user). The build stays clean.
- [x] The list's background runs under the bottom inset; the last row scrolls above it; the open set stays fully above it with a margin when the list follows it (D444, D515).
- [x] The scene keeps its fixed height (D440, D473); FINISH and the add card stay at the end of the list (D451, D504).
- [x] The LEVEL card burst never covers the open set (D411).
- [x] Glossary: "Log a set" = a swipe right on the Open set; the Dialogue bar entry says Home has none; "Delete a set" (swipe left) is added.
- [x] New flow tests for stories 39–43 of the spec. Phone check after the merge on both phones, new character and existing character flows.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse the existing handlers: the LOG SET path, DONE and the set delete in the workout screen. No new package (D26). No `Dismissible` (it commits on a fling).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `swipe-log` (fetch first, keep both sides' intent), rerun touched tests, push `swipe-log`. Never `main`.

## Built

- `dialogue_bar.dart`, `BarSet`, the stage front and `stageFrontHeight` are gone. `workoutFrame` and the layout functions take no `front` any more: the scene keeps its height (D440, D473) and the list gets the room.
- The workout screen's list panel runs to the bottom edge (its background is under the inset). Its scroll area ends `inset + 8 dp` above the bottom edge, so FINISH, + ADD EXERCISE, the last row and the open set stay above the system bar. `_follow` needs no change.
- The i18n keys `dialogue.done` and `dialogue.editDone` are gone (en, ro). Glossary: Home has no bar, "Log a set" is the swipe, "Delete a set" added.
- New flow file `test/flows/bar_goes_test.dart` (stories 39–43; 360 x 780 and 360 x 791, EN 1.0 and RO 1.6). Old tests moved to the swipe or to the bottom edge; `dialogue_bar_test.dart` removed with the bar.
- Report for the orchestrator: `docs/pipeline/reports/swipe-log-07.md`.
