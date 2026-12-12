# 01 Dialogue bar; DONE logs, world tap off

Status: open. Needs owner: no. Spec rules 1–3. D229, D230.

## What

- A `DialogueBar` widget under the world in `lib/views/workout.dart`: DONE – YOUR TURN (full width, biggest) and a row with TIP, NEXT MOVE, ONE MORE SET, UNDO (each ≥ 48 dp).
- DONE calls the same path as the old world tap (`_hit` → `store.addSet`), with the same haptics and sound.
- UNDO calls `_undo`. NEXT MOVE moves the carousel one card on; disabled on the last card.
- TIP and ONE MORE SET are wired as no-ops with keys for now (tickets 07 and 04).
- The world object no longer logs or undoes a set (remove `onHit` / hold from `AreaScene` for sets).
- Space: the world and card keep fitting on a 360 × 780 dp screen; check `workout_layout.dart`.

## Done when

- Widget tests: DONE adds one set; UNDO removes one; NEXT MOVE shows card 2; a tap on the world object adds nothing.
- Update the set-logging tests that tap the world object.
- `flutter analyze lib test` is clean. Phone check: nothing clipped.

