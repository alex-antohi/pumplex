# H5: Button dials

**What to build:** the open row's weight and reps controls become W1 and R1 (D463). W1: last weight prefilled and big, "LAST n" under it, buttons −10 / −2.5 / +2.5 / +10 with hold to repeat (faster after about 0.5 s). R1: last reps prefilled and big, "LAST n", big − / + with hold to repeat. A tap on either number opens `ArcadeKeypad`, which keeps weight on the 2.5 kg grid. A drag on the open row then scrolls the list and swipes the day like any other row. Remove `lib/views/weight_dials.dart` and `lib/views/reps_slider.dart` and their tests once the new inputs work; the wiring is in `lib/views/set_log.dart`.

**Design:** prototype `C:\Users\Alex\sources\repos\pumplex\docs\moodboard\number-inputs\index.html` (switch W1 and R1; owner's file, not yet committed; online https://claude.ai/artifact/N9AQGSUbP41k1y81kW8Pwi). Research: `C:\Users\Alex\sources\repos\pumplex\docs\number-input-options.md`.

**Blocked by:** H1.

**Status:** built

**Spec:** story 32; D456, D463.

- [x] W1 and R1 as in the prototype, prefilled from last time, with LAST n (D463).
- [x] Hold to repeat, faster after about 0.5 s; a tap on a number opens the keypad; weight stays on the 2.5 kg grid.
- [x] The inputs set the coming set; a done set is edited by its row (H2).
- [x] The dial and slider code and tests are gone.
- [x] A drag on the open row scrolls the list and swipes the day.

- [x] New texts in en and ro; no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse, never look-alikes: `showChalkSheet`, `showExerciseEdit`, the DAY sheet, `PxIcon('trash')`, `PxIcon('edit')`, `ArcadeKeypad`, the FINISH dialog.
- [x] Tests first (tdd skill), by widget key, with real phone insets (top about 36 dp plus a bottom inset), at 360 x 780 and 360 x 791 dp, English 1.0 and Romanian 1.6.
- [x] The flow tests in `test/flows/` that this ticket changes are updated to the new rules (D-numbers), never weakened; run the flow files one at a time.
- [x] `flutter analyze lib test` is clean; only touched test files run.
- [x] Merged into the branch `home-list` (fetch first), pushed; never `main`. The OPPO tester checks after the merge.

## Built

- W1 and R1 are in `lib/views/number_inputs.dart` (`NumberValue`, `StepButton`, `stepKg`, `gridKg`); `set_log.dart` puts them in the open row.
- Layout: each number is between its buttons (row 1: −10, −2.5, weight, +2.5, +10; row 2: −, reps, +). The prototype has the number over the buttons. That is about 60 dp taller, and the exercise title then leaves the screen. The owner keeps this layout (D465).
- A tap is one step, on release. A hold repeats after 500 ms, from 170 ms down to 45 ms. A drag cancels the press and scrolls the list.
- Weight: the buttons move on the 2.5 kg grid (an old 22 kg goes to 22.5 or 20). Range 0 to 999 kg. The keypad keeps the typed weight, to 0.5 kg (D465).
- Reps: 1 to 99, buttons and keypad (D465). The slider stopped at 30.
- LAST under a number is last time's set (`lastSetOf`). It is the only LAST on the open row: the row line is gone (D464, phone bug 3).
- A done set picked on its row: each step is in memory, and the workout is saved when the finger lifts.
- The open row takes no drag (D456 ends). The day swipe over it comes with H3 and is not tested yet.
- Removed: `weight_dials.dart`, `reps_slider.dart`, `game/notch.dart`, `dialsActive`, their tests and the `log.dial*` texts. New texts: `log.repsUp`, `log.repsDown` (screen reader).
- Merged with H2: the set number and the trash are at the left of the inputs. A bodyweight move shows the weight greyed and off, so every row has one height (D466).
- D464, D465, D466. Not checked on a phone: widget tests and test screenshots only.
