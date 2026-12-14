# H1: List and open set

**What to build:** the Home shows a fixed scene and, under it, all exercises of the day as one free-scrolling list (title with the EDIT pencil and the 2 / 5 counter, 44 dp set rows, the next exercise directly below). Exactly one row is open with its dials and its LAST line; LOG SET logs it and opens the next one. The list ends with + ADD EXERCISE and, after the first set, FINISH. The sign shows the day name and progress and opens the DAY sheet. NEXT goes. Until H3 the day rows sit at the end of the list so the day can still change.

**Blocked by:** None (can start immediately).

**Status:** ready-for-agent

**Spec:** `docs/tickets/home-list/SPEC.md` stories 1–10, 8a, 8b, 9a, 27–29, 31; D440–D444, D449, D451, D453, D454, D458–D461.

- [ ] The scene keeps one fixed height; D437's shrink logic is gone (D440).
- [ ] One free-scrolling list, no snap, no NEXT button; NOT IN THE PLAN exercises are sections at their place (D441, D423).
- [ ] Set rows are 44 dp (D442).
- [ ] One open row; LOG SET logs the first unlogged row of its exercise; a tap on a later unlogged row copies its values (D443, D453).
- [ ] After the last unlogged set the open row moves to the next exercise below that has one, then from the top; with none, LOG SET is off and FINISH shows (D454).
- [ ] The list moves only when the open row would be hidden, by the least distance (D444, D459).
- [ ] After an app restart the open row's exercise is kept; its first unlogged row opens (D458).
- [ ] + ADD EXERCISE at the list end opens CHALK; the pick joins the list end with its first row open and is written to the plan day (D451, D460).
- [ ] FINISH at the list end after the first set (SAVE / DISCARD / KEEP GOING); FINISH is off the sign (D451, D449).
- [ ] The sign shows day name and progress; its tap opens the DAY sheet; the day-line pencil goes (D449).
- [ ] The scene marks and lifter follow the open row's exercise (D461).
- [ ] Phone note for the tester: a drag on the open row does not scroll the list (D456, until H5).

- [ ] New texts in en and ro; no joke, tagline or flavour lines (owner, 29 Nov 2026).
- [ ] Reuse, never look-alikes: `showChalkSheet`, `showExerciseEdit`, the DAY sheet, `PxIcon('trash')`, `PxIcon('edit')`, `ArcadeKeypad`, the FINISH dialog.
- [ ] Tests first (tdd skill), by widget key, with real phone insets (top about 36 dp plus a bottom inset), at 360 x 780 and 360 x 791 dp, English 1.0 and Romanian 1.6.
- [ ] The flow tests in `test/flows/` that this ticket changes are updated to the new rules (D-numbers), never weakened; run the flow files one at a time.
- [ ] `flutter analyze lib test` is clean; only touched test files run.
- [ ] Merged into the branch `home-list` (fetch first), pushed; never `main`. The OPPO tester checks after the merge.
