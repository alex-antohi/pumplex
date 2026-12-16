# 05: DONE and delete swipes, set trash goes

**What to build:** The lifter closes an edited set by swiping it right (DONE, D507) and deletes a logged set by swiping it left (D509, D511). The trash on a set goes.

**Blocked by:** 03, 04

**Status:** built 16 Dec 2026 on `claude/swipe-log-05-80a0dc` (train C, pipeline: the orchestrator merges into `swipe-log` after review)

**Spec:** [SPEC.md](SPEC.md)

- [x] A logged set open for edit: right = DONE (blue, DONE ✓ / GATA ✓), left = delete (pink, DELETE). A tap on another row still closes it (D507).
- [x] A closed logged row: left = delete; right does nothing; a tap still opens it for edit (D445).
- [x] DONE and delete call the existing handlers: no question, −1 SET, delete sound, light haptic, XP counted again, draft again on the last set, the row open before opens again (D446, D428, D457, D459).
- [x] The trash on a set goes, with its key and text. The lift trash for cards and days stays (D478, D479).
- [x] Screen reader: a logged set has "Delete set", and "Done" when open (D516).
- [x] Tests that tapped the set trash (about 10 files) or the bar's DONE move to the swipes; the logged-sets flow file is rewritten, with its Romanian 1.6 fit test.
- [x] New flow tests for stories 22–38 of the spec.

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse the existing handlers: the LOG SET path, DONE and the set delete in the workout screen. No new package (D26). No `Dismissible` (it commits on a fling).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `swipe-log` (fetch first, keep both sides' intent), rerun touched tests, push `swipe-log`. Never `main`.

## Built

- `SetLadder` (lib/views/set_rows.dart): `onTrash` and the set trash (key `set-trash`, text `card.trash`) are gone. New `onDelete` / `onDone`. A logged row, closed or open for edit, is a `SwipeRow` (key per exercise and set): left = delete (pink, REMOVE / SCOATE: the existing `today.removeYes`, D414 kept, D635); open for edit, right = DONE (sky blue, DONE ✓ / GATA ✓). A closed row does not move right; a tap still opens it. Copies (held card, peek, Day rail) pass no `onDelete`: no swipe.
- `ExerciseCard` passes `onDelete` / `onDone`; `WorkoutView._plainCard` wires them to the existing `_delete` and `_done` (no new handler).
- `SwipeRow`: a drag cancelled while the row leaves the tree (a held + closes the edited set) now acts on nothing; it read the size of an inactive element before (found by number_inputs_test).
- Texts: `swipe.done`, `a11y.done`, `a11y.removeSet` (en, ro). `card.trash` removed.
- Tests: helpers `swipeDone` (was `tapDone`), `deleteSet` (was `trashSet`: now a swipe left on the closed row), `setSwipe`, `swipeRow` in test/flows/support.dart. logged_sets_test rewritten; ticket 05 group in swipe_log_test (stories 22-38, 51, Romanian). 10 other files moved from the trash to the swipe.
- Not done here (pipeline rules): no merge into `swipe-log`; the bar's DONE button stays until ticket 07. Report: docs/pipeline/reports/swipe-log-05.md.
