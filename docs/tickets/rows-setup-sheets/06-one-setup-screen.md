# 06: One setup screen, class by swipe, full screen

**What to build:** Setup becomes one full screen, with no body card: the lifter (a sideways swipe changes the class; name, gear and dots under it), male / female, EDIT FACE, HEIGHT, WEIGHT, MUSCLE, NEED A PLAN? and LET'S GO!!!. The CLASS screen and the title "Build your character" go. The head editor is full screen too.

**Blocked by:** 04, 05

**Status:** not started

**Spec:** [SPEC.md](SPEC.md), part C

- [ ] `CreateView` draws no `Brutal` body card and no shadow: the lifter and the controls sit on the dot background. The head editor (`_head`) fills the screen with no card. The `_bodyCardHeight` grow (D219) changes to the full view.
- [ ] `body.title` ("Build your character") goes from the screen and from en / ro.
- [ ] A sideways swipe on the lifter changes the class. Reuse `SwipeCarousel` (from `ClassView`) and `ClassCardText` for the class name and gear under the lifter, and one dot per class (lit = shown class). A tap on the head still opens the head editor; a tap on EDIT FACE too.
- [ ] Screen reader: the lifter area has the class label and swipe hint (`a11y.classCard`) and Next class / Previous class actions.
- [ ] LET'S GO!!! is on this screen, off until NEED A PLAN? has an answer (04). NEXT: CLASS and `nav.nextClass` go.
- [ ] `Scene.classSelect`, its `stageRect` case, `_backTo` and `bar.class` go. The top bar's info line in setup (`bar.create`) goes: one screen, no steps. The phone's back on this screen: head editor first, else it leaves the app (as now on CHARACTER).
- [ ] All of it fits 360 x 780 and 360 x 791 at RO 1.6 with the nav bar inset: nothing clipped, LET'S GO!!! fully on screen (scroll only if RO 1.6 needs it).
- [ ] With reduced motion the class changes at once.
- [ ] Tests to move: `setup_test.dart`, `flows/setup_test.dart`, `class_screen_test.dart`, `body_card_scale_test.dart`, `body_slider_steps_test.dart`, `a11y_text_test.dart`, `app_test.dart`, `shots_test.dart` (keys `body-card`, `class-card`, `nav.nextClass`).

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
