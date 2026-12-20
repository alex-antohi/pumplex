# 14: FOCUS without JUMP, CARRY and CARDIO

**What to build:** The FOCUS options are the six body parts only. The WHOLE BODY words JUMP, CARRY and CARDIO go from the FOCUS picker (owner, 20 Dec 2026). A saved focus with them loads without them.

**Blocked by:** None (can start immediately)

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part H

- [x] `BodyTags.multi` (`lib/views/chalk.dart`, the FOCUS picker of CHALK and of the plan sheet) shows the six body tags only: no JUMP, CARRY, CARDIO on the ground.
- [x] `LogStore.planFocus` / `setPlanFocus` (`_focusIds`) take body part ids only; a saved `jump`, `carry` or `cardio` is dropped when read.
- [x] The plan builder takes no WHOLE BODY word from the focus (`planWholeBodyWords` in `lib/game/plan.dart` and its loop go if no other user).
- [x] The FOCUS card title lists body parts only.
- [x] ADD EXERCISE with no focus still shows the JUMP, CARRY and CARDIO rows after the six parts (they are rows, not focus options). Search still finds those moves.
- [x] Tests to move: the tests that pick `jump`, `carry` or `cardio` as focus (`grep -rln "jump\|carry\|cardio" test`), `chalk_rows_test.dart`, `plan_test.dart`.


## Built

- `BodyTags` (`lib/views/chalk.dart`): the WHOLE BODY strip, `_wholeBody` and the `wholeBody` flag are gone; `BodyTags.multi` shows the six tags. The FOCUS card title lists body parts only. The `chalk.wholeBody` text is removed from en and ro (no other user).
- `lib/store.dart`: `_focusIds` is the six body part ids; a saved `jump`, `carry` or `cardio` is dropped on read and on write.
- `lib/game/plan.dart`: `planWholeBodyWords`, its loop and the `jump`/`carry`/`cardio` entries of `focusPatterns` are gone (no other user).
- `lib/game/chalk.dart`: `chalkGroupedRows` ignores a whole-body id in `focus`. `chalkWholeBodyIds` stays: with no focus the JUMP, CARRY and CARDIO rows show after the six parts; search is untouched.
- Tests moved: `chalk_rows_test.dart`, `plan_test.dart` (Q5 now says the plan builder adds nothing for them).
- Not done here (no phone, no tools): phone check, graphify update, docs/raw + /wiki ingest.

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
