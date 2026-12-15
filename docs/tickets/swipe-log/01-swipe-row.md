# 01: Swipe row and phone edge test

**What to build:** A set row can be swiped. A new swipe row wraps any set row: it follows the finger sideways, paints a colour and a word under the row, and acts only on release past half the row width (D513). It is not used on Home yet. A phone spike answers one question for the owner: does a swipe near the screen edges trigger a system gesture?

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] The row follows a horizontal drag; a vertical drag is not claimed, so a list around it still scrolls.
- [ ] Each side (right, left) has its own optional action, colour and word. A side with no action does not move.
- [ ] Release at half the width or more acts; earlier, the row springs back. A fast flick that ends before half never acts (D513).
- [ ] A light haptic tick when the row crosses half (D513).
- [ ] A "can act" check per side: when it says no, the row moves only a little, shows no colour, springs back and gives a short reject haptic (D514).
- [ ] Hold latch: if a step button repeated during this pointer, the row ignores the drag until the pointer is up (a cancelled tap clears `StepButton.held` too early).
- [ ] A nudge option: one slide right and back that moves only the look (hit tests do not move), stopped by any touch (D517). Off with reduced motion (D207).
- [ ] The row's state is keyed per set (exercise id + set index), so a drag or a nudge never passes to the next row.
- [ ] Widget tests for every point above.
- [ ] Phone spike on the Samsung and the OPPO (`com.alex.pumplex` only, test data): a demo row near the left edge and near the bottom edge. Does a right swipe from the left edge go back or show the system bars? Does a swipe near the bottom hit the home gesture? Write the answer and screenshots under `docs/moodboard/set-logging/spike/`. If yes, the owner decides the 24 dp edge inset before ticket 02 is merged.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse the existing handlers: the LOG SET path, DONE and the set delete in the workout screen. No new package (D26). No `Dismissible` (it commits on a fling).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `swipe-log` (fetch first, keep both sides' intent), rerun touched tests, push `swipe-log`. Never `main`.
