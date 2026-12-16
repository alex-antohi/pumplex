# 01: Swipe row and phone edge test

**What to build:** A set row can be swiped. A new swipe row wraps any set row: it follows the finger sideways, paints a colour and a word under the row, and acts only on release past half the row width (D513). It is not used on Home yet. A phone spike answers one question for the owner: does a swipe near the screen edges trigger a system gesture?

**Blocked by:** None (can start immediately)

**Status:** built (spike open, see below)

**Spec:** [SPEC.md](SPEC.md)

- [x] The row follows a horizontal drag; a vertical drag is not claimed, so a list around it still scrolls.
- [x] Each side (right, left) has its own optional action, colour and word. A side with no action does not move.
- [x] Release at half the width or more acts; earlier, the row springs back. A fast flick that ends before half never acts (D513).
- [x] A light haptic tick when the row crosses half (D513).
- [x] A "can act" check per side: when it says no, the row moves only a little, shows no colour, springs back and gives a short reject haptic (D514).
- [x] Hold latch: if a step button repeated during this pointer, the row ignores the drag until the pointer is up (a cancelled tap clears `StepButton.held` too early).
- [x] A nudge option: one slide right and back that moves only the look (hit tests do not move), stopped by any touch (D517). Off with reduced motion (D207).
- [x] The row's state is keyed per set (exercise id + set index), so a drag or a nudge never passes to the next row.
- [x] Widget tests for every point above.
- [ ] Phone spike on the Samsung and the OPPO (`com.alex.pumplex` only, test data): a demo row near the left edge and near the bottom edge. Does a right swipe from the left edge go back or show the system bars? Does a swipe near the bottom hit the home gesture? Write the answer and screenshots under `docs/moodboard/set-logging/spike/`. If yes, the owner decides the 24 dp edge inset before ticket 02 is merged.

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse the existing handlers: the LOG SET path, DONE and the set delete in the workout screen. No new package (D26). No `Dismissible` (it commits on a fling).
- [x] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into `swipe-log` (fetch first, keep both sides' intent), rerun touched tests, push `swipe-log`. Never `main`.

## Built (15 Dec 2026)

- `lib/views/swipe_row.dart`: `SwipeRow` and `SwipeRow.keyOf(id, set)`. Not used on Home yet (ticket 02).
- `test/swipe_row_test.dart`: 13 widget tests, one per point above, plus the gesture order (a swipe on the row never changes the page of a `PageView` around it; a swipe beside it does).
- Choices inside the D-rules, no new decision: a side that cannot act moves at most 16 dp (`SwipeRow.resist`); the reject haptic is `heavyImpact` on release; the tick at half is `lightImpact` on each crossing, out and back; the nudge waits 400 ms, slides 24 dp out in 350 ms and back in 350 ms; the spring back is 180 ms (none with reduced motion); the word under the row is Anton 18 in the dark ink, scaled down to fit.
- A row with no action on either side has no drag recognizer. A row with an action on one side claims every sideways drag that starts on it, so a left swipe on the open set does nothing and never changes the day (story 18).
- The new texts (DONE ✓, DELETE) come with tickets 02 and 05: the row takes its words from the caller.
- **Phone spike not done:** no phone could be used for this ticket (the day-rail-fix session held the OPPO). It runs in the swipe-log phone check before ticket 02 merges: a demo row near the left edge and near the bottom edge, on both phones. If an edge swipe triggers a system gesture, the owner decides the 24 dp edge inset.
- For ticket 02: the Day rail copies (`_railDay`) and the held card copy (`LiftList.view`) build the open row too, inside `IgnorePointer`. Give their rows `nudge: false` (or no `SwipeRow`), so a copy never nudges.
