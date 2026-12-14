# H4: Buddy HISTORY

**What to build:** a Buddy tap during a workout cycles the open row's lift: its tips, then its facts (last time, best), then HISTORY — the last 3 workouts of that lift, one line each, for example "12 Dec: 60 kg × 8, 8, 6". Before the first set the tap keeps showing the day facts and ends the result lines. The HISTORY button on the card goes.

**Blocked by:** None (can start immediately). Touch only the Buddy line code and `hubHistory`; H1 changes `workout.dart` at the same time, so expect a merge and keep the card change small.

**Status:** ready-for-agent

**Spec:** story 30; D452, D461, D239, D279, D430.

- [ ] Cycle for the open row's lift: tips, facts, HISTORY (3 lines), then round again (D452).
- [ ] Before the first set: the day facts and the end of the result lines stay (D279, D430, D461).
- [ ] The HISTORY button/line on the card is gone (D452).
- [ ] A lift with no history shows its tips and skips the empty parts.

- [ ] New texts in en and ro; no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse, never look-alikes: `showChalkSheet`, `showExerciseEdit`, the DAY sheet, `PxIcon('trash')`, `PxIcon('edit')`, `ArcadeKeypad`, the FINISH dialog.
- [ ] Tests first (tdd skill), by widget key, with real phone insets (top about 36 dp plus a bottom inset), at 360 x 780 and 360 x 791 dp, English 1.0 and Romanian 1.6.
- [ ] The flow tests in `test/flows/` that this ticket changes are updated to the new rules (D-numbers), never weakened; run the flow files one at a time.
- [ ] `flutter analyze lib test` is clean; only touched test files run.
- [ ] Merged into the branch `home-list` (fetch first), pushed; never `main`. The OPPO tester checks after the merge.
