# 02: Swipe to log the open set

**What to build:** The lifter logs the open set by swiping it to the right (D506). LOG SET in the bottom bar still works, so nothing else breaks yet.

**Blocked by:** 01

**Status:** built (edge check on the phone still owed, see below)

**Spec:** [SPEC.md](SPEC.md)

- [x] The open set is a swipe row: right = log, with lime under it and no word. Left does nothing.
- [x] The swipe calls the same path as LOG SET: the set, XP, burst, FIRST SET!, CRITICAL!, haptic, sound, the Buddy's lift, the next open row (D443, D454, D229, D188, D94, D232). The first swipe starts the workout (D374).
- [x] With no reps the row resists and logs nothing (D468, D514); a set with no reps input logs.
- [x] The + and − buttons keep taps and hold-to-repeat; a drifting hold never logs. A tap on a number opens the keypad (D463).
- [x] A swipe that starts on the open set never changes the day page; a swipe elsewhere still does before the first set (D448, D482).
- [x] A greyed plan day logs by swipe after its row is tapped open (D501).
- [ ] The edge inset from ticket 01, if the owner asked for one.
- [x] Screen reader: the open set is a container node with a "Log set" action (D516); its buttons stay their own nodes.
- [x] New flow tests for stories 1–21d of the spec, in a new flow file for this feature.

**Common to every ticket**
- [x] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [x] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [x] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse the existing handlers: the LOG SET path, DONE and the set delete in the workout screen. No new package (D26). No `Dismissible` (it commits on a fling).
- [x] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [x] Tick the boxes, write a short "Built" section, merge into `swipe-log` (fetch first, keep both sides' intent), rerun touched tests, push `swipe-log`. Never `main`.

## Built (15 Dec 2026)

- `SetLadder` wraps the open coming set in a `SwipeRow` (key `SwipeRow.keyOf(id, set)`): right = log, lime under it, no word; no left side, so a left swipe does nothing and never changes the day. A logged set open for edit gets no swipe yet (ticket 05).
- `ExerciseCard` takes `onLog` and `canLog`. Only the real list card (`_plainCard` in `workout.dart`) passes them: `onLog` is `_hit`, the LOG SET path (D443, D454, D229, D188, D94, D232, D374). The copies (held card `LiftList.view`, the peek and the Day rail `_railDay`, D621) pass none, so they have no `SwipeRow`, never nudge and never act.
- `canLog` is `_ready()`, the check the LOG SET button used (D468): 1 rep or more, or no reps input (cardio). With no reps the row resists (D514).
- Screen reader (D516): `SwipeRow` takes `rightAction` / `leftAction` words. The row is one container node with a custom action for each side; the right action is left out while the right side cannot act (no reps). Its drag recognizer is excluded from semantics, so the swipe is no scroll action. The + and − buttons stay their own nodes. New text `a11y.logSet`: "Log set" / "Notează seria".
- Tests: `test/flows/swipe_log_test.dart` (19 tests: stories 1–19, 21c, D516, both phone sizes with real insets, RO at 1.6); one new semantics test in `test/swipe_row_test.dart` (14 tests). New helpers in `test/flows/support.dart`: `openSwipe` and `swipeOpenSet()` (ticket 03 builds `logSet()` on them).
- Old tests moved to the new rule (story 18: a swipe on the open set never changes the day): the day swipes in `day_pages_test`, `day_swipe_test`, `other_days_test`, `phone_r3_test` and `title_row_test` start at `dayPoint()` (support.dart: a point of the list off the open set) instead of the list's middle, which is now often on the open set. `day_pages_test` "the swipe works on ... the open row's buttons" now checks that a sideways swipe on the open set's + button keeps the day and logs nothing.
- `StepButton._stop` sets `StepButton.held` after the frame when it runs while the tree is locked: the open row is keyed per set, so a row that closes under a held + button unmounts it (`number_inputs_test` "a held step on a done set ...").
- Not this ticket: `phone_r3_test` "with no plan, a pick on LAST TIME makes DAY 1 ..." fails at its `openExercise` check before any swipe, on the merge of `lift-feel` (ea650e96) too.
- Stories 20 and 21 (the open set kept in view, D444; the LEVEL burst never over it, D411) keep their LOG SET tests; ticket 03/04 move them to the swipe, ticket 07 checks them without the bar.
- No new decision (D625–D639 still free). No edge inset: the owner has not asked for one yet.

### Owed on the phone (after the merge, both phones, `com.alex.pumplex` only)

The edge-gesture spike of ticket 01 (story 21d) was not run: no phone for this ticket. Check on the Samsung (360 x 780) and the OPPO release build (360 x 791), in both flows that reach the list (first setup, and profile -> BODY then Home):

1. Start a swipe on the open set with the thumb at the very left screen edge (first 0–24 dp), drag right past half, let go. Does the system back gesture or the system bars show, or the app leave? Does the set log?
2. The same with the open set scrolled down to the bottom of the list, near the bottom edge (home gesture bar): does a sideways swipe there trigger the home or app-switch gesture?
3. A normal swipe from the set number (about 22 dp from the left edge) past half: the set logs once, the next row opens, the burst, haptic and sound come.
4. A short swipe springs back; a fast short flick logs nothing; a hold on + that drifts right never logs.
5. With TalkBack: the open set reads as one item with the action "Log set"; the action logs.
If 1 or 2 triggers a system gesture, the owner decides the 24 dp edge inset (a new D-number from D625–D639) before ticket 07.
