# Build notes, agent B (CHALK, FORGE, EDIT sheet)

Items 2, 3, 9, 13, 18, 19, 20. Decisions D143, D144, D145, D153, D154.

## Built

- Item 2 and 13 (D143, D145): `showChalkSheet` (`lib/views/chalk.dart`) sets `store.chalk` at EVERY open (empty, or the swap words), so the rule holds whatever closed the last sheet (DONE, phone back, swipe, tap outside); no `PopScope` needed. The words are not cleared while CHALK is open, so item 3 works. FILTERS now calls `store.setChalk({})`.
- Item 3 (D144): the add no longer calls `store.setChalk(const {})`. CHALK stays on the list, the card shows IN TODAY / IN THE DAY (the card already read the live state).
- Item 18 (D143): new `chalkWordsOfExercise(id)` (body, tool, move: one word per row, pattern left out). `showChalkSheet` gets `words:`. A Today swap is detected by `store.swapTarget` (set by `startSwap`, so `workout.dart` needed no change). The plan-day swap passes `words:` from `plan_sheet.dart`.
- Item 9 (D153): `ExerciseEditSheet` shows an edit icon after the name of a forged move, a tap opens `showForgeEdit`; BACK and SAVE pop back to the EDIT sheet (it stays under FORGE); MELT has a trash icon (key `forge-melt-icon`) and keeps its confirm dialog; after a MELT the EDIT sheet closes too. The long press on the move name in `workout.dart` is removed (the `onEdit` parameter, its argument and the `forge.dart` import).
- Item 19 (D154): the NEW ITEM! card has no button; `forge.another` is removed from EN and RO. It closes by itself 3 s after it is fully in (`kRevealStay`; a tap closes early; with reduced motion the 3 s start at once). Then the first CHALK screen shows, with nothing picked (`onFreshChalk`).
- Item 20 (D154): new key `forge.revealHintDay` (EN: ADDED TO THE DAY, RO: ADĂUGAT LA ZI) when FORGE was opened from a plan day (`onPick != null`).

## Tests

- Baseline: 382 passed, 14 skipped, 0 failed (run while my first edits were starting; no failure then).
- Final: 387 passed, 14 skipped, 0 failed; `flutter analyze` no issues (5 new tests).
- Changed: `test/open_chalk_helper.dart` (new `tapOpeningChalk`, `chalkStoreOf`, `openChalkSheet(carryWords:)`: tests that set `store.chalk` before opening still see their results; the words are put back right after the tap, before the sheet builds; `carryWords: false` opens as the lifter does). `chalk_test.dart` (FILTERS, add, three forge reveal tests, FORGE edit through the EDIT sheet, MELT, FORJA keys), `plan_sheet_test.dart`, `today_test.dart`, `all_variants_test.dart`, `forge_sheet_test.dart`, `forge_test.dart` (comments).
- Added: fresh open after DONE / back / tap outside (`chalk_test`); swap from the Today EDIT sheet (words, first pick, next open fresh); NEW ITEM! card has no button and closes after 3 s; EDIT sheet of a catalog move has no edit icon; plan day: swap words, ADDED TO THE DAY, fresh open after the swap.

## Touched outside my files

- `lib/views/workout.dart`: removed the long-press `onEdit` (7 lines + parameter + `onLongPress` + import), as the brief says.
- `lib/views/plan_sheet.dart`: `_openChalk` passes `words:` for the swap (2 lines + import). Needed for item 18.
- `assets/i18n/en.json`, `ro.json`: `forge.revealHintDay` added, `forge.another` removed.
- Merge note: this worktree was behind `flow-handoff` (the docs were missing), so I fast-forwarded the branch to commit 62ee315 (documents only).

## Not built

None.

## Unclear

- FORGE's BACK TO CHALK button (not the NEW ITEM! card): kept as before, it reopens CHALK with the words that were picked (CHALK opens with them through `words:`). Only the close of the NEW ITEM! card opens a fresh CHALK. Reading with the smallest change.
- A Today swap that goes through FORGE: after the card the first CHALK screen shows fresh (nothing picked), not the swap words.

## Bugs seen outside my items

- MELT of a forged move that is in a plan day leaves its id in the plan day (`meltForged` removes it from Today only). The plan-day EDIT sheet is guarded against the missing id; the plan row itself is not cleaned.
