# H2: Logged sets

**What to build:** a tap on a logged set opens it again with its dials and a trash icon; changes save at once and the bottom button reads DONE. Trash deletes with no question, shows the −1 SET sign and recounts XP. UNDO and the hold-to-remove go. + ONE MORE SET shows only where it helps and stays under the previous exercise.

**Blocked by:** H1.

**Status:** built

**Spec:** stories 11–19, 16a, 16b; D445–D447, D457, D459, D461.

- [x] A tap on a logged set opens it with dials; changes save at once; the bottom button reads DONE; LOG SET never logs over a set (D445).
- [x] DONE returns to the row that was open before the edit (D459).
- [x] `PxIcon('trash')` only on an open logged set; it deletes with no question; XP is a fresh count (D428); the −1 SET sign shows (D446).
- [x] The UNDO plate and the hold-to-remove on a done row are gone, with their code (D446, D461).
- [x] Delete of the only set makes the workout a draft again: FINISH hides, a NOT IN THE PLAN exercise leaves; the stored open row is re-clamped after a middle delete (D457).
- [x] + ONE MORE SET shows under an exercise only with a logged set and its open row on the last planned set, or all planned sets logged; it stays after the lifter moves on; its tap adds a row, opens it and the list shows it (D447, D444).

- [x] New texts in en and ro; no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse, never look-alikes: `showChalkSheet`, `showExerciseEdit`, the DAY sheet, `PxIcon('trash')`, `PxIcon('edit')`, `ArcadeKeypad`, the FINISH dialog.
- [x] Tests first (tdd skill), by widget key, with real phone insets (top about 36 dp plus a bottom inset), at 360 x 780 and 360 x 791 dp, English 1.0 and Romanian 1.6.
- [x] The flow tests in `test/flows/` that this ticket changes are updated to the new rules (D-numbers), never weakened; run the flow files one at a time.
- [x] `flutter analyze lib test` is clean; only touched test files run.
- [x] Merged into the branch `home-list` (fetch first), pushed; never `main`. The OPPO tester checks after the merge.

## Built

- A tap on a done row opens it. The dials save each change. The bar button reads DONE (`dialogue.editDone`) and only closes the row (D445, D459).
- The open logged row has the trash (`set-trash`) under its number, 44 x 44 dp. It is in `set_rows.dart`, in the strip's `leading`, so the input widgets did not change.
- A done row with no dials (cardio) opens too, with the trash at its right. Without it the set could not go.
- The trash keeps the pick, so the row open before is open again. A middle delete needs no clamp: the open row is derived.
- After the last set of an exercise goes, the next one keeps its values (D193, as the hold did).
- + ONE MORE SET: a logged set, and the open set on the last planned row or all rows logged. After a tap on a full exercise the new row is the last planned one, so the button stays.
- Gone with their code: the UNDO plate, `_Plate`, the hold on a row, the remove dialog for a set, `undoNewestSet`, `newestSetId`, `nav.undo`, `set.removeTitle`, `set.removeDetail`.
- New texts: `dialogue.editDone` (DONE / GATA), `card.trash` (screen reader label of the trash).
- No new D-number.
- Not checked on a phone. Widget tests only.
