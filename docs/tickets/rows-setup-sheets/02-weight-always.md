# 02: The weight is always editable

**What to build:** A bodyweight move (push-up, pull-up) has a live WEIGHT box. It shows a grey "—" until the lifter types extra kg. The typed kg saves and shows like any weight.

**Blocked by:** 01

**Status:** built

**Spec:** [SPEC.md](SPEC.md), part A

- [x] The WEIGHT box of every row takes a tap and opens `ArcadeKeypad`, also when `hasWeight` (`set_log.dart`) is false. The greyed, off weight (D466) goes.
- [x] With no kg typed, a bodyweight row shows a grey "—". With kg typed, white, as any weight; history and the Buddy line show it (`pipText`, `kgText`).
- [x] Typing 0 or clearing the box gives "—" again.
- [x] Cardio stays without a WEIGHT box (01).
- [x] Tests to move: `flows/owner_rules_test.dart`, `number_inputs_test.dart`, `set_log_test.dart`, `card_rows_test.dart`, `a11y_text_test.dart` (key `log-kg-*`, `hasWeight`).

**Common to every ticket**
- Tests first (tdd). Flow tests by widget key and visible text at 360 x 780 and 360 x 791 with real insets, EN 1.0 and RO 1.6.
- Old tests move to the new behaviour or go with their code; never weakened. Run only the touched test files; `flutter analyze lib test` is clean.
- New texts in en and ro. No joke, tagline or flavour lines (owner, 29 Nov 2026).
- Reuse the widgets named in the ticket. No look-alike controls. No new package.
- Phone check on both phones (`com.alex.pumplex` only; reach the screen with the app's own features). Both flows when the screen is in both (first setup and profile).
- After the code change: `graphify.exe update .`. At the end: lessons to `docs/raw/`, then `/wiki ingest`.
- Tick the boxes and write a short "Built" section.

## Built
- `hasWeight` and the greyed, off weight (D466) are gone: `SetLadder` has no `weighted` flag, every row's WEIGHT box opens `ArcadeKeypad`. Cardio has no WEIGHT box, as before.
- A bodyweight row shows `rowKgText` ("—", grey as a planned value) until kg is typed; typed kg saves and shows white in the row, history, `pipText` and the Buddy line (`kg > 0`).
- Typing 0, or DEL then OK on the keypad, saves 0 kg = "—": `typeOnKeypad` has `allowEmpty` (kg only); `_box` in `workout.dart` treats an empty weight as 0.
- Tests moved: `number_inputs_test.dart` (live weight, 0, cleared, `pipText`), `set_log_test.dart` (squat; the `hasWeight` test goes with its function), `card_rows_test.dart`, `quest_done_test.dart` (no `hasWeight`).
- Not done here (not possible in this environment): phone check, graphify update, docs/raw + /wiki ingest.
