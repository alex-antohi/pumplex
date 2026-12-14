# H5: Button dials

**What to build:** the open row's weight and reps controls become W1 and R1 (D463). W1: last weight prefilled and big, "LAST n" under it, buttons −10 / −2.5 / +2.5 / +10 with hold to repeat (faster after about 0.5 s). R1: last reps prefilled and big, "LAST n", big − / + with hold to repeat. A tap on either number opens `ArcadeKeypad`, which keeps weight on the 2.5 kg grid. A drag on the open row then scrolls the list and swipes the day like any other row. Remove `lib/views/weight_dials.dart` and `lib/views/reps_slider.dart` and their tests once the new inputs work; the wiring is in `lib/views/set_log.dart`.

**Design:** prototype `C:\Users\Alex\sources\repos\pumplex\docs\moodboard\number-inputs\index.html` (switch W1 and R1; owner's file, not yet committed; online https://claude.ai/artifact/N9AQGSUbP41k1y81kW8Pwi). Research: `C:\Users\Alex\sources\repos\pumplex\docs\number-input-options.md`.

**Blocked by:** H1.

**Status:** ready-for-agent

**Spec:** story 32; D456, D463.

- [ ] W1 and R1 as in the prototype, prefilled from last time, with LAST n (D463).
- [ ] Hold to repeat, faster after about 0.5 s; a tap on a number opens the keypad; weight stays on the 2.5 kg grid.
- [ ] The inputs set the coming set; a done set is edited by its row (H2).
- [ ] The dial and slider code and tests are gone.
- [ ] A drag on the open row scrolls the list and swipes the day.

- [ ] New texts in en and ro; no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse, never look-alikes: `showChalkSheet`, `showExerciseEdit`, the DAY sheet, `PxIcon('trash')`, `PxIcon('edit')`, `ArcadeKeypad`, the FINISH dialog.
- [ ] Tests first (tdd skill), by widget key, with real phone insets (top about 36 dp plus a bottom inset), at 360 x 780 and 360 x 791 dp, English 1.0 and Romanian 1.6.
- [ ] The flow tests in `test/flows/` that this ticket changes are updated to the new rules (D-numbers), never weakened; run the flow files one at a time.
- [ ] `flutter analyze lib test` is clean; only touched test files run.
- [ ] Merged into the branch `home-list` (fetch first), pushed; never `main`. The OPPO tester checks after the merge.
