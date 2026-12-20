# 04: NEED A PLAN? on the first setup screen

**What to build:** The first setup screen gets NEED A PLAN? with YES and NO. Neither is lit at the start; the button to go on is grey and off until the lifter taps one. At LET'S GO!!!, YES builds the first plan and NO builds none. The plan message with the 5-second countdown goes. (Setup still has two screens here; ticket 06 joins them.)

**Blocked by:** None (can start immediately)

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part C

- [x] On the CHARACTER screen (`CreateView`), above NEXT: the label NEED A PLAN? (`setup.needPlan`, RO "AI NEVOIE DE UN PLAN?") and two buttons YES / NO (`plan.yes`, `plan.no`; keys `need-plan-yes`, `need-plan-no`). The picked one is lime. Reuse `BrutalButton`.
- [x] NEXT (and later LET'S GO!!!) is grey and off until YES or NO is picked (owner, 20 Dec 2026).
- [x] The answer is kept in the setup draft (`main.dart`), so BACK from CLASS shows it still lit.
- [x] LET'S GO!!! (`_finishSetup`): YES builds the plan as the plan message's YES does now; NO builds none. The Home opens as now, with the LET'S GO burst.
- [x] `askPlan`, `PlanMessage`, `planDefault`, `planCountdown` and `plan.auto` / `plan.ask` / `plan.own` / `plan.createForMe` go (en and ro), if no other user.
- [x] Tests to move: `flows/plan_message_test.dart` (to the YES / NO buttons), `flows/setup_test.dart`, `flows/support.dart`, `setup_test.dart`, `app_test.dart`, `semantics_labels_test.dart`, `home_finish_test.dart`, `area_lifter_test.dart`.

## Built

- `CreateView` got `needPlan` / `onNeedPlan` and a `_NeedPlan` row (label `setup.needPlan`, two `BrutalButton`s `need-plan-yes` / `need-plan-no`, lime when picked) above the NEXT bar. NEXT is off (`onNext` null, `BrutalButton` greys it) until one is picked. The lifter editor shows no row.
- `main.dart`: `_needPlan` in the setup draft (`_resetDraft` clears it; BACK keeps it). `ClassView.onGo` is null until answered. `_finishSetup`: YES builds the plan (as the plan message did), NO builds none; the LET'S GO burst is as before.
- `lib/views/plan_message.dart` deleted (`askPlan`, `PlanMessage`, `planDefault`, `planCountdown`); `plan.auto|ask|own|createForMe` removed (en, ro); `setup.needPlan` added. `plan.yes` / `plan.no` reused.
- Tests moved: `flows/plan_message_test.dart` deleted (its countdown rules are gone); new NEED A PLAN? group in `flows/setup_test.dart` (nothing lit, NEXT off, tap lights, YES builds a plan, NO none, BACK keeps it); `flows/support.dart` has `answerPlan` / `toClassStep` in place of `planAccept`; `setup_test.dart`, `app_test.dart`, `semantics_labels_test.dart`, `home_finish_test.dart`, `area_lifter_test.dart`, `class_screen_test.dart`, `a11y_text_test.dart`, `shots_test.dart`, `flows/menu_backup_test.dart` answer YES first.
- Not done here (not possible in this environment): phone check, graphify update, docs/raw + /wiki ingest.


**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
