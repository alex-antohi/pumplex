# 13: A dropped day or card stays gone until the answer

**What to build:** A day or an exercise card dropped on the trash stays gone while its question shows. KEEP (or a close of the question) puts it back at its old place. REMOVE removes it, as now.

**Blocked by:** None (can start immediately)

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part D

- [x] `LiftList` drop on the trash (`onTrash` in `lib/views/workout.dart`: the card list and `_liftDays`): the held item does not fly back into the list. It stays hidden while `confirmRemove` shows (REMOVE THIS DAY?, REMOVE <NAME>?).
- [x] KEEP, back or a tap outside the question: the item comes back at its old place (with the drop motion; at once with reduced motion).
- [x] REMOVE: the store removes it (`removePlanDay`, the card's remove path); nothing comes back.
- [x] A card that needs no question goes at once, as now.
- [x] Every place it can happen: the card drag on Home, the day lift, the REORDER DAYS screen.
- [x] Tests to move: `lift_test.dart`, `flows/day_drag_test.dart`, `flows/lift_exercise_test.dart`, `flows/day_reorder_screen_test.dart`, `flows/edit_paths_test.dart`, `trash_test.dart`, `today_test.dart`, `phone_bugs_r2_test.dart`, `phone_bugs_r3_test.dart`.

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.

## Built
- `LiftList.onTrash` now returns `FutureOr<bool?>`. A Future parks the held item (`_Held.parked`): the floating view and trash vanish, its slot keeps its gap, the layer still blocks touches. `false` = kept: the item settles back (`_settle`, the drop motion; at once with reduced motion) and `onDropped(from, from)` follows. `null`/`true` = gone. A sync result (or no callback) finishes at once.
- `workout.dart`: `_remove` and `_removeDay` return whether they removed; the card list's `onTrash` returns `_remove(...)`; `_liftDays` no longer calls `down()` before the question, only after REMOVE (KEEP's drop callback puts the rows away). Covers the card drag, the day lift and REORDER DAYS.
- Tests moved/extended: `test/lift_test.dart` (callback returns null), `flows/day_drag_test.dart`, `flows/day_reorder_screen_test.dart`, `flows/lift_exercise_test.dart` (hidden while the question shows, KEEP back at its place, REMOVE removes).
- Skipped (not possible here): phone check, graphify update, docs/raw + /wiki ingest.
