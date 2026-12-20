# 13: A dropped day or card stays gone until the answer

**What to build:** A day or an exercise card dropped on the trash stays gone while its question shows. KEEP (or a close of the question) puts it back at its old place. REMOVE removes it, as now.

**Blocked by:** None (can start immediately)

**Status:** not started

**Spec:** [SPEC.md](SPEC.md), part D

- [ ] `LiftList` drop on the trash (`onTrash` in `lib/views/workout.dart`: the card list and `_liftDays`): the held item does not fly back into the list. It stays hidden while `confirmRemove` shows (REMOVE THIS DAY?, REMOVE <NAME>?).
- [ ] KEEP, back or a tap outside the question: the item comes back at its old place (with the drop motion; at once with reduced motion).
- [ ] REMOVE: the store removes it (`removePlanDay`, the card's remove path); nothing comes back.
- [ ] A card that needs no question goes at once, as now.
- [ ] Every place it can happen: the card drag on Home, the day lift, the REORDER DAYS screen.
- [ ] Tests to move: `lift_test.dart`, `flows/day_drag_test.dart`, `flows/lift_exercise_test.dart`, `flows/day_reorder_screen_test.dart`, `flows/edit_paths_test.dart`, `trash_test.dart`, `today_test.dart`, `phone_bugs_r2_test.dart`, `phone_bugs_r3_test.dart`.

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.
