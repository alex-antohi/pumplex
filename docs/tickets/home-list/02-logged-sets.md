# H2: Logged sets

**What to build:** a tap on a logged set opens it again with its dials and a trash icon; changes save at once and the bottom button reads DONE. Trash deletes with no question, shows the −1 SET sign and recounts XP. UNDO and the hold-to-remove go. + ONE MORE SET shows only where it helps and stays under the previous exercise.

**Blocked by:** H1.

**Status:** ready-for-agent

**Spec:** stories 11–19, 16a, 16b; D445–D447, D457, D459, D461.

- [ ] A tap on a logged set opens it with dials; changes save at once; the bottom button reads DONE; LOG SET never logs over a set (D445).
- [ ] DONE returns to the row that was open before the edit (D459).
- [ ] `PxIcon('trash')` only on an open logged set; it deletes with no question; XP is a fresh count (D428); the −1 SET sign shows (D446).
- [ ] The UNDO plate and the hold-to-remove on a done row are gone, with their code (D446, D461).
- [ ] Delete of the only set makes the workout a draft again: FINISH hides, a NOT IN THE PLAN exercise leaves; the stored open row is re-clamped after a middle delete (D457).
- [ ] + ONE MORE SET shows under an exercise only with a logged set and its open row on the last planned set, or all planned sets logged; it stays after the lifter moves on; its tap adds a row, opens it and the list shows it (D447, D444).

- [ ] New texts in en and ro; no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse, never look-alikes: `showChalkSheet`, `showExerciseEdit`, the DAY sheet, `PxIcon('trash')`, `PxIcon('edit')`, `ArcadeKeypad`, the FINISH dialog.
- [ ] Tests first (tdd skill), by widget key, with real phone insets (top about 36 dp plus a bottom inset), at 360 x 780 and 360 x 791 dp, English 1.0 and Romanian 1.6.
- [ ] The flow tests in `test/flows/` that this ticket changes are updated to the new rules (D-numbers), never weakened; run the flow files one at a time.
- [ ] `flutter analyze lib test` is clean; only touched test files run.
- [ ] Merged into the branch `home-list` (fetch first), pushed; never `main`. The OPPO tester checks after the merge.
