# 06: One setup screen, class by swipe, full screen

**What to build:** Setup becomes one full screen, with no body card: the lifter (a sideways swipe changes the class; name, gear and dots under it), male / female, EDIT FACE, HEIGHT, WEIGHT, MUSCLE, NEED A PLAN? and LET'S GO!!!. The CLASS screen and the title "Build your character" go. The head editor is full screen too.

**Blocked by:** 04, 05

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part C

- [x] `CreateView` draws no `Brutal` body card and no shadow: the lifter and the controls sit on the dot background. The head editor (`_head`) fills the screen with no card. The `_bodyCardHeight` grow (D219) changes to the full view.
- [x] `body.title` ("Build your character") goes from the screen and from en / ro.
- [x] A sideways swipe on the lifter changes the class. Reuse `SwipeCarousel` (from `ClassView`) and `ClassCardText` for the class name and gear under the lifter, and one dot per class (lit = shown class). A tap on the head still opens the head editor; a tap on EDIT FACE too.
- [x] Screen reader: the lifter area has the class label and swipe hint (`a11y.classCard`) and Next class / Previous class actions.
- [x] LET'S GO!!! is on this screen, off until NEED A PLAN? has an answer (04). NEXT: CLASS and `nav.nextClass` go.
- [x] `Scene.classSelect`, its `stageRect` case, `_backTo` and `bar.class` go. The top bar's info line in setup (`bar.create`) goes: one screen, no steps. The phone's back on this screen: head editor first, else it leaves the app (as now on CHARACTER).
- [x] All of it fits 360 x 780 and 360 x 791 at RO 1.6 with the nav bar inset: nothing clipped, LET'S GO!!! fully on screen (scroll only if RO 1.6 needs it).
- [x] With reduced motion the class changes at once.
- [x] Tests to move: `setup_test.dart`, `flows/setup_test.dart`, `class_screen_test.dart`, `body_card_scale_test.dart`, `body_slider_steps_test.dart`, `a11y_text_test.dart`, `app_test.dart`, `shots_test.dart` (keys `body-card`, `class-card`, `nav.nextClass`).

## Built

- `lib/views/setup.dart`: new `SetupView` (the first setup, one screen, no `Brutal`, no shadow): lifter area with the male / female toggles, head outline / tap and EDIT FACE (shared `_lifterControls`), then `ClassSwipe`, the three sliders (`_bodySliders`), a one-row NEED A PLAN? YES / NO and the LET'S GO!!! bar (off until answered). The head editor (`key: head-editor`) fills the view, no card. `setupStage` / `setupPanelHeight` place the lifter (scale 3 on 360 x 780 and 360 x 791 with a 48 dp nav bar at text 1.0, 2 at RO 1.6; the panel under the dots scrolls only if it still does not fit, the bar stays).
- `ClassSwipe` (new, in setup.dart) is the reusable class swipe for ticket 10: `swipe` area (lifter room + `ClassCardText(center: true)`) and `CarouselDots`; keys `class-swipe`, `class-dot-<id>`. `SwipeCarousel.swipe` got `steps` (Next class / Previous class custom actions; `ClassView` uses them too), and `slide` is instant with reduced motion.
- Gone: `body.title`, `bar.create`, `bar.class`, `nav.nextClass` (en, ro); `a11y.classNext` / `a11y.classPrev` added. `_info` returns '' in setup (`_TopBar` untouched). `main.dart`: `_view` shows `SetupView`; `Scene.classSelect` is no longer a shell scene (`_backTo`, `_info`, `canPop` lost it). The phone's back: head editor first, else leaves the app.
- Kept for the profile (ticket 10 joins them): `Scene.classSelect` (in `lifterProps`, `stageRect`), `ClassView`, `CreateView` (BODY card with its head editor card; now profile-only, no `buttons` / `needPlan` / `onNext`; no title) and `bodyStage` (panel measured again: 214 + 48 per text step).
- Tests moved: `flows/setup_test` (swipe, dots, reduced motion, screen reader, head editor, back), `flows/support` (`toClassStep` gone, `answerPlan` used), `setup_test`, `class_screen_test`, `body_card_scale_test` (rewritten: 360 x 780 / 791, EN 1.0 and RO 1.6 with nav bar, panel constants), `body_slider_steps_test`, `a11y_text_test`, `app_test`, `shots_test`, `semantics_labels_test`, `area_lifter_test`, `phone_bugs_r4_test` (R4-6: no info line in setup), `flows/menu_backup_test`.
- Not done here (not possible in this environment): phone check, graphify update, docs/raw + /wiki ingest.


**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
