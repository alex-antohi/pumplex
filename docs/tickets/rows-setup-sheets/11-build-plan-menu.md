# 11: BUILD A PLAN FOR ME in the Menu

**What to build:** BUILD A PLAN leaves the end of the Home list. The burger Menu has a first group with one row, BUILD A PLAN FOR ME. It works before the first set; after it, the row is greyed and off. With a plan, it asks REPLACE YOUR PLAN? first.

**Blocked by:** None (can start immediately)

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part E

- [x] `DayEndBlock` (`lib/views/day_pager.dart`) loses BUILD A PLAN (`today-build-plan`, `onBuildPlan`), on the live list and on the peeks (`lib/views/workout.dart`).
- [x] `showMenuSheet` (`lib/main.dart`) gets a first group: a `MenuRow` BUILD A PLAN FOR ME (key `menu-build-plan`; `summary.planBuildPlan` changes to "BUILD A PLAN FOR ME", RO "FĂ-MI UN PLAN").
- [x] Before the first set: with no plan, the row runs `buildPlanFromGear` (the GEAR rack first when no gear is set). With a plan, it asks first with `confirmRemove`: REPLACE YOUR PLAN? (`plan.replaceTitle`, RO "ÎNLOCUIEȘTI PLANUL?"), KEEP / REPLACE (`plan.replace`, RO "ÎNLOCUIEȘTE"; key prefix `plan-replace`). REPLACE builds the new plan (`buildFreshPlan`) and Home opens on its day 1.
- [x] After the first set: the row shows greyed and off (no tap, screen reader "dimmed").
- [x] The Menu closes before the GEAR rack or the question opens (the Menu's `close`, D592).
- [x] The GEAR rack's button (`gear-build`) reads BUILD A PLAN FOR ME too (same text key).
- [x] Tests to move: `day_sheet_test.dart`, `quest_cards_test.dart`, `hub_bar_test.dart`, `chalk_rows_test.dart`, `home_first_set_test.dart`, `today_test.dart`, `flows/menu_test.dart` (keys `today-build-plan`, `gear-build`).

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.

## Built
- `DayEndBlock` has no BUILD A PLAN (`onBuildPlan` and `today-build-plan` are gone, live list and peeks).
- `planGroup` (`lib/views/menu.dart`) is the first Menu group: one row `menu-build-plan` (`_ActionRow`, which now has `off`). `MenuRow.onTap` may be null: the row is dimmed (opacity .4), no tap, semantics `enabled: false`. `GameShellState._buildPlanForMe` (`lib/main.dart`) closes the Menu with its own `close`, asks REPLACE YOUR PLAN? (`confirmRemove`, prefix `plan-replace`) when a plan exists, then runs `buildPlanFromGear` (GEAR rack first with no gear). `buildFreshPlan` replaces the plan and opens day 1 (tested).
- Texts: `summary.planBuildPlan` = BUILD A PLAN FOR ME / FĂ-MI UN PLAN (the GEAR rack button reads the same); new `plan.replaceTitle`, `plan.replace` (en, ro).
- Tests moved: day_sheet, quest_cards, hub_bar, chalk_rows, home_first_set, today, flows/menu; new tests for REPLACE/KEEP and the off row (day_sheet_test).
- Skipped (not possible here): phone check, graphify update, docs/raw + /wiki ingest.
