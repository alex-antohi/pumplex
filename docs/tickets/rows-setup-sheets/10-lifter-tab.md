# 10: The LIFTER tab joins BODY and CLASS

**What to build:** The profile's tabs become LIFTER | AREA | WORKOUTS. LIFTER is the one setup screen of 06 (lifter with class swipe, male / female, EDIT FACE, HEIGHT, WEIGHT, MUSCLE), full, with no card, and without NEED A PLAN?, LET'S GO!!! and the language toggle.

**Blocked by:** 06, 09

**Status:** not started

**Spec:** [SPEC.md](SPEC.md), part F

- [ ] `EditorTabs` shows LIFTER | AREA | WORKOUTS (`editor.lifter`, RO "PERSONAJ"); `editor.body` and `editor.class` go if no other user. Keys `editor-tab-0..2`.
- [ ] `lifterProps` is LIFTER, AREA. LIFTER is `CreateView` with `buttons: false` and the class swipe of 06 (the same widget as setup, not a copy).
- [ ] A class swipe saves at once; a slider saves when let go; a head change saves at once (as now).
- [ ] It fits the 82% sheet at 360 x 780 and 360 x 791 at RO 1.6 (scroll only if RO 1.6 needs it).
- [ ] Phone check on both phones: profile → LIFTER: swipe the class, change the body, open the head editor, close with the arrow.
- [ ] Tests to move: `profile_test.dart`, `flows/profile_test.dart`, `class_screen_test.dart`, `semantics_labels_test.dart`, `a11y_text_test.dart`, `loops_test.dart`.

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
