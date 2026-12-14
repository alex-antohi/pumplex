# H4: Buddy HISTORY

**What to build:** a Buddy tap during a workout cycles the open row's lift: its tips, then its facts (last time, best), then HISTORY — the last 3 workouts of that lift, one line each, for example "12 Dec: 60 kg × 8, 8, 6". Before the first set the tap keeps showing the day facts and ends the result lines. The HISTORY button on the card goes.

**Blocked by:** None (can start immediately). Touch only the Buddy line code and `hubHistory`; H1 changes `workout.dart` at the same time, so expect a merge and keep the card change small.

**Status:** built

**Spec:** story 30; D452, D461, D239, D279, D430.

- [x] Cycle for the open row's lift: tips, facts, HISTORY (3 lines), then round again (D452).
- [x] Before the first set: the day facts and the end of the result lines stay (D279, D430, D461).
- [x] The HISTORY button/line on the card is gone (D452).
- [x] A lift with no history shows its tips and skips the empty parts.

- [x] New texts in en and ro; no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse, never look-alikes: `showChalkSheet`, `showExerciseEdit`, the DAY sheet, `PxIcon('trash')`, `PxIcon('edit')`, `ArcadeKeypad`, the FINISH dialog.
- [x] Tests first (tdd skill), by widget key, with real phone insets (top about 36 dp plus a bottom inset), at 360 x 780 and 360 x 791 dp, English 1.0 and Romanian 1.6.
- [x] The flow tests in `test/flows/` that this ticket changes are updated to the new rules (D-numbers), never weakened; run the flow files one at a time.
- [x] `flutter analyze lib test` is clean; only touched test files run.
- [x] Merged into the branch `home-list` (fetch first), pushed; never `main`. The OPPO tester checks after the merge.

## Built

- A tap on the Buddy in a workout steps through: the tips, last time, the best, HISTORY, then round again. The count is per exercise card. Before the first set nothing changed (D461).
- HISTORY is one bubble with up to 3 lines, newest first: "12 Dec: 60 kg × 8, 8, 6". Sets with no values give "12 Dec: 3 sets". Two workouts on one day give two lines.
- With no workout of this variation, HISTORY and last time read the exercise's other variations, as before.
- A part with no data is skipped. The line "No history for this exercise yet." is gone.
- The HISTORY line on the card is now the LAST line: "LAST 60 × 8", no tap. With no last time it is empty and keeps its place. Key: `set-last` (was `set-history`).
- The bubble stays beside the Buddy. Each HISTORY line shrinks to fit and does not wrap. A wide bubble would sit under the character.
- `hubHistory` (the day fact before the first set) is not changed.
- New tests: `test/flows/buddy_history_test.dart`. Not checked on a phone.

- Phone round 1 (BUGS-phone 1, 2): HISTORY is one text for each workout, at the normal size; the bubble grows to the left for the longest line, and only a line wider than the screen shrinks. This replaces "the bubble stays beside the Buddy".
