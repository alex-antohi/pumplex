# H1: List and open set

**What to build:** the Home shows a fixed scene and, under it, all exercises of the day as one free-scrolling list (title with the EDIT pencil and the 2 / 5 counter, 44 dp set rows, the next exercise directly below). Exactly one row is open with its dials and its LAST line; LOG SET logs it and opens the next one. The list ends with + ADD EXERCISE and, after the first set, FINISH. The sign shows the day name and progress and opens the DAY sheet. NEXT goes. Until H3 the day rows sit at the end of the list so the day can still change.

**Blocked by:** None (can start immediately).

**Status:** built

**Spec:** `docs/tickets/home-list/SPEC.md` stories 1–10, 8a, 8b, 9a, 27–29, 31; D440–D444, D449, D451, D453, D454, D458–D461.

- [x] The scene keeps one fixed height; D437's shrink logic is gone (D440).
- [x] One free-scrolling list, no snap, no NEXT button; NOT IN THE PLAN exercises are sections at their place (D441, D423).
- [x] Set rows are 44 dp (D442).
- [x] One open row; LOG SET logs the first unlogged row of its exercise; a tap on a later unlogged row copies its values (D443, D453).
- [x] After the last unlogged set the open row moves to the next exercise below that has one, then from the top; with none, LOG SET is off and FINISH shows (D454).
- [x] The list moves only when the open row would be hidden, by the least distance (D444, D459).
- [x] After an app restart the open row's exercise is kept; its first unlogged row opens (D458).
- [x] + ADD EXERCISE at the list end opens CHALK; the pick joins the list end with its first row open and is written to the plan day (D451, D460).
- [x] FINISH at the list end after the first set (SAVE / DISCARD / KEEP GOING); FINISH is off the sign (D451, D449).
- [x] The sign shows day name and progress; its tap opens the DAY sheet; the day-line pencil goes (D449).
- [x] The scene marks and lifter follow the open row's exercise (D461).
- [x] Phone note for the tester: a drag on the open row does not scroll the list (D456, until H5).

- [x] New texts in en and ro; no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [x] Reuse, never look-alikes: `showChalkSheet`, `showExerciseEdit`, the DAY sheet, `PxIcon('trash')`, `PxIcon('edit')`, `ArcadeKeypad`, the FINISH dialog.
- [x] Tests first (tdd skill), by widget key, with real phone insets (top about 36 dp plus a bottom inset), at 360 x 780 and 360 x 791 dp, English 1.0 and Romanian 1.6.
- [x] The flow tests in `test/flows/` that this ticket changes are updated to the new rules (D-numbers), never weakened; run the flow files one at a time.
- [x] `flutter analyze lib test` is clean; only touched test files run.
- [x] Merged into the branch `home-list` (fetch first), pushed; never `main`. The OPPO tester checks after the merge.

## Built

- The scene keeps one height (D440). `workoutNeed` and `workoutLift` are gone. D437 is obsolete.
- One list (`exercise-list`). Each exercise is a section: title, "i / n", EDIT pencil, rows. NOT IN THE PLAN exercises are at the end of the day, as before.
- The open row is derived, not stored apart: `store.openSet` starts at the picked exercise and takes the first one with an unlogged row. The pick is persisted, so it survives a restart (D458).
- Rows per exercise: max(planned, done). LOG SET is off when every planned row is logged (D454). ONE MORE SET adds a row.
- UNDO takes back the newest set and picks its exercise (until H2).
- The scene stays on the logged exercise until its hit ends, then follows the open row, and the Buddy names it (`AreaScene.onHitEnd`, no timer).
- The sign is `DaySign`: day name, progress, TODAY tag before the first set. Its tap opens the DAY sheet, also in a workout (D449).
- Until H2, "+ ONE MORE SET" is under every exercise. Until H3, the day rows are at the list end.
- REMOVE DAY in a workout stays on. The list and the sets stay (tested).
- Phone note for the tester: a drag on the open row does not scroll the list (D456, until H5).
- No new D-number.
- The buttons at the list end are 44 dp high (D100).
- Old widget tests now use the list. Tests of removed behaviour are gone: NEXT, the carousel swipe, the D437 shorter scene and whole-card fit.
- Open point: the list has no scroll bar. The day rows at the list end have no scroll mark until H3.
- Open point: "Last exercise. FINISH when you are done." depends on the list order, not on the open sets.
- Not checked on a phone. Widget tests and test screenshots only.

### Advisor (model fable, before the code)

1. Use one `openSet` getter, not a manual advance. A tap on a done row must not change the pick. Taken.
2. No Timer for the scene hold. Start the hit on a `hitRun` change, hold the exercise, let go at the hit end or the next action. Taken.
3. Keep the "done" bubble line during the hold, then say the next exercise. Taken.
4. REMOVE DAY in a workout can be unsafe. Checked: `setPlan` keeps the list, so it stays on (D449).
5. UNDO must move the pick back. Taken.
6. Scroll when the open exercise, row or row count changes. Show FINISH when no row is open. After the frame. Taken.
7. Avoid nested scroll views and `Expanded` in the list. Taken.
8. Keep the H4 merge small: leave the Buddy code as it was. Taken.
9. NOT IN THE PLAN sections keep their place; keep the CHALK preview (D82). Taken.
10. Add an `inSection` test helper. Taken.
