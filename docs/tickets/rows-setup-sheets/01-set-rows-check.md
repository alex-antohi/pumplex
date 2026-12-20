# 01: Set rows as in the photo, with the check

**What to build:** Every set row of a Home exercise card is always open, as in [set-rows-photo.jpg](set-rows-photo.jpg): the pink set number, the WEIGHT box, "×", the REPS box and the CHECK. A tap on a box opens the keypad for that row. A tap on the check logs the set; a tap on a lit check un-logs it and keeps its values. The open row, LOG SET (hold), DONE and the set trash go from the card.

**Blocked by:** None (can start immediately)

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part A

- [x] A row (`set_rows.dart`): set number (pink, display font), WEIGHT box, "×", REPS box, CHECK button with the brutal shadow. Box fill and border as in the photo. Rows fit 360 dp at RO 1.6 (no clip, no overlap).
- [x] A row that is not logged shows its planned values (`plannedSetLog`) in grey. A typed value shows in white.
- [x] Each row keeps its own planned value: a value typed in row 1 does not change rows 2-4 (owner, 20 Dec 2026).
- [x] A tap on a box opens `ArcadeKeypad` (digits only, a point for kg) for that row and that value. Reuse `NumberValue` for the box if it can take the photo look; else change it, no copy.
- [x] A tap on the check logs the set: lime fill, dark `PxIcon('check')`, white numbers. Set sound, haptic, XP and bursts as LOG SET now. No hold, no fire.
- [x] A tap on a lit check un-logs the set: its XP goes (as a deleted set now); the row keeps its values in white; the check goes dark. A tap again logs it with the same values.
- [x] A logged set's box opens the keypad; the new value saves; the set stays logged.
- [x] + ONE MORE SET stays under the rows. Cardio rows: the set number and the check only.
- [x] The first row that is not logged is still the "next set" for the Buddy line and the hub bar (`store.openSet`).
- [x] Screen reader: a row reads "Set n, w kg, r reps, logged / not logged"; the check is a button "Log set" / "Unlog set" (en and ro).
- [x] CLAUDE.md "Work style": the set row lines say: a tap on the check logs a set; a tap on a lit check un-logs it; no trash, no DONE, no swipes (owner, 20 Dec 2026).
- [x] Tests to move: `flows/log_set_button_test.dart`, `flows/logged_sets_test.dart`, `flows/support.dart`, `set_tap_test.dart`, `set_rows_test.dart`, `card_rows_test.dart`, `set_log_test.dart`, `number_inputs_test.dart`, `sound_test.dart`, `app_test.dart` (keys `log-set`, `set-done`, `set-delete`, `log-strip`).

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.

## Built

Branch `worktree-agent-ad981ff66a009946b`.

- `set_rows.dart`: `SetLadder` now draws every row open: pink number, WEIGHT box, "×", REPS box, CHECK (`Brutal` with an ink shadow, lime when logged). Boxes are `NumberValue` (new optional `height`, `border`, `size`, `ink`, `softInk`; no copy). Planned values grey (`inkQuiet`, kept readable at 4.5:1), typed and logged values white. Cardio rows: number and check only. A bodyweight move's weight box shows a greyed "—" and is off (ticket 02 makes it live).
- Store: `setPlannedSetLog` (a value typed on one row stays on that row), `stagePlannedSet` + `addSet` (the check logs that row's values), `uncheckSet` (un-log: XP goes, values stay, typed, on the first unlogged row). `plannedSetLog` for rows past the coming one no longer follows the rows above.
- `workout.dart` / `exercise_card.dart`: `_check` (log or un-log; same sound, haptic, XP, bursts, −1 SET line as before), `_box` (keypad via the new `typeOnKeypad`), `_tapRow` (a tap on a row outside box and check opens that exercise, D443/D501). `main.dart`: the remove callback calls `uncheckSet`.
- Texts (en, ro): `a11y.unlogSet`, `card.rowOn`, `card.rowOff`, `card.rowOnCardio`, `card.rowOffCardio`; the check reads "Log set" / "Unlog set".
- CLAUDE.md "Work style" set-row lines changed as the ticket says.
- Old code left in place for ticket 03: `LogStrip`, `HoldLogButton`, `ActionButton`, `ThinRow` (still used by the day rows), `onDelete`/`onDone` paths in `workout.dart` (`_delete` is the un-log), the `_edit` field (now never set).
- Tests moved: `flows/support.dart` (new helpers `openKgBox`, `openRepsBox`, `openKgText`, `openRepsText`, `tapCheck`; `deleteSet` taps the lit check; `holdLog` and `swipeDone` gone), `flows/log_set_button_test`, `flows/logged_sets_test`, `set_tap_test`, `set_rows_test`, `card_rows_test`, `set_log_test`, `number_inputs_test`, `sound_test`, `app_test` (no key changes needed beyond `set-done` sizes), `a11y_text_test`, `semantics_labels_test`, `flows/owner_rules_test`, `flows/home_test`, `flows/phone_r4_test`, `flows/phone_r5_test`, `hub_bar_test`, `ui_polish_test`, `day_pages_test`, `card_gestures_test`, `workout_layout_test`, `shots_test`.
- Assumptions: (1) the check of a row after the first unlogged one logs that row's values as the next set (sets stay in order, the later row's plan is consumed); (2) un-logging a middle set shifts the later sets up and puts its values (typed) on the first unlogged row; (3) a tap on a row outside box and check picks that exercise as the open one.
- Not done here (not possible in this environment): phone check, `graphify.exe update .`, lessons in `docs/raw/` and `/wiki ingest`.
