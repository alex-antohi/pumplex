# 10: The LIFTER tab joins BODY and CLASS

**What to build:** The profile's tabs become LIFTER | AREA | WORKOUTS. LIFTER is the one setup screen of 06 (lifter with class swipe, male / female, EDIT FACE, HEIGHT, WEIGHT, MUSCLE), full, with no card, and without NEED A PLAN?, LET'S GO!!! and the language toggle.

**Blocked by:** 06, 09

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part F

- [x] `EditorTabs` shows LIFTER | AREA | WORKOUTS (`editor.lifter`, RO "PERSONAJ"); `editor.body` and `editor.class` go if no other user. Keys `editor-tab-0..2`.
- [x] `lifterProps` is LIFTER, AREA. LIFTER is `SetupView` with `buttons: false` (`CreateView` is gone) and the class swipe of 06 (the same widget as setup, not a copy).
- [x] A class swipe saves at once; a slider saves when let go; a head change saves at once (as now).
- [x] It fits the 82% sheet at 360 x 780 and 360 x 791 at RO 1.6 (scroll only if RO 1.6 needs it).
- [ ] Phone check on both phones: profile → LIFTER: swipe the class, change the body, open the head editor, close with the arrow.
- [x] Tests to move: `profile_test.dart`, `flows/profile_test.dart`, `class_screen_test.dart`, `semantics_labels_test.dart`, `a11y_text_test.dart`, `loops_test.dart`.

## Built

- `lib/views/lifter_editor.dart`: `lifterProps` is LIFTER, AREA. `EditorTabs` shows LIFTER | AREA | WORKOUTS (`editor.lifter`: "LIFTER" / "PERSONAJ"; keys `editor-tab-0..2`; `editor.body` and `editor.class` removed in en and ro). LIFTER is `SetupView(buttons: false)` (the same widget and `ClassSwipe` as the first setup, no card): no NEED A PLAN?, no LET'S GO!!!, no language toggle (that is in the top bar, setup only). A class swipe saves at once (`onClass`), a slider saves when let go (`onSlideEnd`), a head change saves at once as before. `profile_sheet.dart`: `showProfileSheet(prop: 1)` is AREA; WORKOUTS is 2.
- `lib/views/setup.dart`: `SetupView` got `buttons` and `onSlideEnd`; `setupStage` and `setupPanelHeight` got `buttons: false` (sliders only: 196 dp + 48 per text step, measured; the bar slot is 8 dp). Gone: `CreateView`, `bodyStage`, `ClassView`, `classLayout`, the body card's height memory, and `_Nav`'s BACK. `Scene.classSelect` is gone (`stage.dart`, `main.dart`); `stageRect(Scene.create, buttons: false)` is the LIFTER stage.
- Tests moved: `profile_test`, `flows/profile_test`, `flows/level_menu_test`, `level_door`, `class_screen_test`, `a11y_text_test`, `app_test`, `body_card_scale_test` (the LIFTER panel is measured; new fit test in the 82% sheet at 360 x 780 / 791, EN 1.0 and RO 1.6), `body_slider_steps_test`, `shots_test`, and the tab indexes in `semantics_labels_test`, `loops_test`, `area_lifter_test`, `phone_bugs_r4_test`, `flows/areas_test`. A class swipe does not move the sheet (checked).
- Not done here (not possible in this environment): the phone check, graphify update, docs/raw + /wiki ingest (those two boxes stay open).

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
