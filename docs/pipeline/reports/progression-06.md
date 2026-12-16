# Report: progression 06, the unlock moment

- **Train:** progression
- **Branch and commit:** `claude/prog-06` at `d6c35014` (pushed), from `origin/progression` (05 in)
- **Checks:** pass: `test/flows/unlock_test.dart` (new, 11), `test/flows/level_menu_test.dart`, `test/flows/xp_test.dart`, `test/flows/finish_test.dart`, `test/flows/forge_test.dart`, `test/flows/home_test.dart`, `test/flows/logged_sets_test.dart`, `test/flows/backup_test.dart`, `test/highest_level_test.dart`, `test/semantics_labels_test.dart`, `test/workout_layout_test.dart`, `test/rules_bursts_test.dart`, `test/burst_text_test.dart`. `flutter analyze lib test`: clean. I also ran all of `test/flows` once: 657 pass, 19 fail. All 19 fail the same way on `origin/progression` without my change (see Open questions).

## What changed

- `lib/main.dart` `_levelUp`: the rungs between the Highest level before and after give the NEW AREA line (`level.newArea`) for each area passed; the higher area goes to the store. The scene and the picked area never move.
- `lib/store.dart`: phone key `new_area_v1` (`newAreaKey`), `newArea` (the dot), `areaLine` (memory only: the coach line), `announceNewArea`, `clearNewAreaDot`, `clearAreaLine`. The next set (`_addSet`) clears the line. `_load` reads the key. `newAreaKey` is in `_restoredKeys`, so LOAD BACKUP clears it; DELETE CHARACTER clears it with `prefs.clear()`.
- `lib/views/level_menu.dart`: `LevelButton(newArea:)` draws a lime dot (`level-dot`) on the box corner and adds "New area open." to its label (`a11y.levelNewArea`). `showLevelMenu(onOpen:)` clears the dot when the Level menu opens.
- `lib/views/workout.dart`: `areaLine` replaces the bubble's line; a Buddy tap clears it. `lib/main.dart` passes it only while no LEVEL burst shows, so the line comes after the burst, and a burst the profile dropped leaves the line for the next return to Home (D576).
- `lib/views/coach_bubble.dart`: `announce` (false for this line, so a screen reader does not read NEW AREA twice after the burst).
- Texts, EN and RO: `level.newArea`, `coach.newArea` (the owner reviews it), `a11y.levelNewArea`. No joke or flavour text.
- Tests: `shownXp` and `barFor` in `test/flows/support.dart` now compare the XP bar's fill (the numbers left the button in 05). This fixed 8 tests of ticket 05's miss in `xp_test`, `finish_test`, `forge_test`, `home_test`, `logged_sets_test`.
- Not built: Tutorial steps and TIPS OFF do not exist in this branch's code, so nothing waits for a Tutorial step. When the tutorial map lands, the line must wait for a step to end (spec D567).

## Decision rows (the orchestrator adds them)

None new (D559, D566, D567, D576, D577).

## Phone steps (the orchestrator runs them)

Reach level 8 fast on the OPPO test data (test character in Riptide Shore, Highest below 8): LOAD BACKUP is quiet, so do not use it. Use a test character at level 7 one set below level 8 (the XP bar nearly full in the Level menu: 220 XP needed for 7 to 8, 10 XP a set, 50 for the first set of a workout), then:
1. Log one set. After the set burst: the LEVEL 8 burst with NEW AREA: GAINSGARD KEEP; no tap needed. A lime dot shows on the level button.
2. When the burst ends: the Buddy's bubble says "Gainsgard Keep is open. Tap your level to go there." The scene is still Riptide Shore.
3. Close and open the app: the dot is still there. Tap the level button: the dot goes; AREA on the Gainsgard row opens the profile on AREA with Gainsgard picked.
4. Remove that set and log it again: no burst, no line, no dot.
5. Open the profile during the burst, go back: the line shows at Home.

## Feel risks (what the owner should try)

- The bubble line comes after the LEVEL burst, not on the Buddy's lift (no lift timing hook): check it feels right.
- The dot is a 14 dp lime square on the box corner: check it does not hide the arrow or the title.

## Open questions

- `test/flows/scene_window_test.dart` (9 cases) and `test/flows/title_row_test.dart` (10 cases) fail on `origin/progression` already, before this ticket (checked on a clean checkout: the scene sits at 0.57 of the height, not 0.45-0.55; the title row ends at 448 dp, not under 429). They look caused by ticket 05's taller top bar on no-hole phones. They need a decision: a shorter bar, or new numbers. I did not touch them.
