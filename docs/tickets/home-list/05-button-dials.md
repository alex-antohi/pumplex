# H5: Button dials

**What to build:** the open row's weight and reps controls become buttons, in the design the owner makes in another session. A drag on the open row then scrolls the list and swipes the day like any other row.

**Blocked by:** H1, and the owner's design (not yet given).

**Status:** waiting for the owner's design

**Spec:** story 32; D456.

- [ ] The owner's design is linked here before work starts.
- [ ] Weight and reps change with buttons; the keypad on the total stays.
- [ ] A drag on the open row scrolls the list and swipes the day.

- [ ] New texts in en and ro; no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse, never look-alikes: `showChalkSheet`, `showExerciseEdit`, the DAY sheet, `PxIcon('trash')`, `PxIcon('edit')`, `ArcadeKeypad`, the FINISH dialog.
- [ ] Tests first (tdd skill), by widget key, with real phone insets (top about 36 dp plus a bottom inset), at 360 x 780 and 360 x 791 dp, English 1.0 and Romanian 1.6.
- [ ] The flow tests in `test/flows/` that this ticket changes are updated to the new rules (D-numbers), never weakened; run the flow files one at a time.
- [ ] `flutter analyze lib test` is clean; only touched test files run.
- [ ] Merged into the branch `home-list` (fetch first), pushed; never `main`. The OPPO tester checks after the merge.
