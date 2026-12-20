# 14: FOCUS without JUMP, CARRY and CARDIO

**What to build:** The FOCUS options are the six body parts only. The WHOLE BODY words JUMP, CARRY and CARDIO go from the FOCUS picker (owner, 20 Dec 2026). A saved focus with them loads without them.

**Blocked by:** None (can start immediately)

**Status:** not started

**Spec:** [SPEC.md](SPEC.md), part H

- [ ] `BodyTags.multi` (`lib/views/chalk.dart`, the FOCUS picker of CHALK and of the plan sheet) shows the six body tags only: no JUMP, CARRY, CARDIO on the ground.
- [ ] `LogStore.planFocus` / `setPlanFocus` (`_focusIds`) take body part ids only; a saved `jump`, `carry` or `cardio` is dropped when read.
- [ ] The plan builder takes no WHOLE BODY word from the focus (`planWholeBodyWords` in `lib/game/plan.dart` and its loop go if no other user).
- [ ] The FOCUS card title lists body parts only.
- [ ] ADD EXERCISE with no focus still shows the JUMP, CARRY and CARDIO rows after the six parts (they are rows, not focus options). Search still finds those moves.
- [ ] Tests to move: the tests that pick `jump`, `carry` or `cardio` as focus (`grep -rln "jump\|carry\|cardio" test`), `chalk_rows_test.dart`, `plan_test.dart`.

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
