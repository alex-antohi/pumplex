# 02: Swipe to log the open set

**What to build:** The lifter logs the open set by swiping it to the right (D506). LOG SET in the bottom bar still works, so nothing else breaks yet.

**Blocked by:** 01

**Status:** ready-for-agent

**Spec:** [SPEC.md](SPEC.md)

- [ ] The open set is a swipe row: right = log, with lime under it and no word. Left does nothing.
- [ ] The swipe calls the same path as LOG SET: the set, XP, burst, FIRST SET!, CRITICAL!, haptic, sound, the Buddy's lift, the next open row (D443, D454, D229, D188, D94, D232). The first swipe starts the workout (D374).
- [ ] With no reps the row resists and logs nothing (D468, D514); a set with no reps input logs.
- [ ] The + and − buttons keep taps and hold-to-repeat; a drifting hold never logs. A tap on a number opens the keypad (D463).
- [ ] A swipe that starts on the open set never changes the day page; a swipe elsewhere still does before the first set (D448, D482).
- [ ] A greyed plan day logs by swipe after its row is tapped open (D501).
- [ ] The edge inset from ticket 01, if the owner asked for one.
- [ ] Screen reader: the open set is a container node with a "Log set" action (D516); its buttons stay their own nodes.
- [ ] New flow tests for stories 1–21d of the spec, in a new flow file for this feature.

**Common to every ticket**
- [ ] Tests first (tdd). Flow tests in `test/flows/` by widget key and visible text, at 360 x 780 and 360 x 791 with real insets (top about 36 dp plus a bottom inset), EN 1.0 and RO 1.6.
- [ ] Old tests are moved to the new behaviour, never weakened. Run touched test files and each flow file one at a time; `flutter analyze lib test` is clean.
- [ ] New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse the existing handlers: the LOG SET path, DONE and the set delete in the workout screen. No new package (D26). No `Dismissible` (it commits on a fling).
- [ ] `docs/product-rules.md` stays true; any new decision goes into `docs/decisions.md` and `product-rules.md` in the same commit (ask the main session for the D-number).
- [ ] Tick the boxes, write a short "Built" section, merge into `swipe-log` (fetch first, keep both sides' intent), rerun touched tests, push `swipe-log`. Never `main`.
