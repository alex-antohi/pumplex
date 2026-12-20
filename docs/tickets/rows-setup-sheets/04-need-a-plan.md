# 04: NEED A PLAN? on the first setup screen

**What to build:** The first setup screen gets NEED A PLAN? with YES and NO. Neither is lit at the start; the button to go on is grey and off until the lifter taps one. At LET'S GO!!!, YES builds the first plan and NO builds none. The plan message with the 5-second countdown goes. (Setup still has two screens here; ticket 06 joins them.)

**Blocked by:** None (can start immediately)

**Status:** not started

**Spec:** [SPEC.md](SPEC.md), part C

- [ ] On the CHARACTER screen (`CreateView`), above NEXT: the label NEED A PLAN? (`setup.needPlan`, RO "AI NEVOIE DE UN PLAN?") and two buttons YES / NO (`plan.yes`, `plan.no`; keys `need-plan-yes`, `need-plan-no`). The picked one is lime. Reuse `BrutalButton`.
- [ ] NEXT (and later LET'S GO!!!) is grey and off until YES or NO is picked (owner, 20 Dec 2026).
- [ ] The answer is kept in the setup draft (`main.dart`), so BACK from CLASS shows it still lit.
- [ ] LET'S GO!!! (`_finishSetup`): YES builds the plan as the plan message's YES does now; NO builds none. The Home opens as now, with the LET'S GO burst.
- [ ] `askPlan`, `PlanMessage`, `planDefault`, `planCountdown` and `plan.auto` / `plan.ask` / `plan.own` / `plan.createForMe` go (en and ro), if no other user.
- [ ] Tests to move: `flows/plan_message_test.dart` (to the YES / NO buttons), `flows/setup_test.dart`, `flows/support.dart`, `setup_test.dart`, `app_test.dart`, `semantics_labels_test.dart`, `home_finish_test.dart`, `area_lifter_test.dart`.

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
