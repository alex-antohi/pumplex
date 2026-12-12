# 06 Two weight dials

Status: done (12 Dec 2026, branch lifting-buddy-06). Needs owner: answered (a tap on the total opens the keypad, D101). Spec rule 10. D237.

## What

- Two round dials on weighted cards: left 10 kg per notch, right 2.5 kg per notch (0 / 2.5 / 5 / 7.5, wraps into the left dial).
- The total shows big between them, with LAST {kg} under it.
- Only a drag turns a dial (a threshold, as the D66 swipe rule); a tap does nothing. Haptic per notch.
- No upper wall at 150 kg: the left dial keeps counting.
- Replaces the weight stepper in `lib/views/set_log.dart`.

## Ask first

- Does a tap on the total open the keypad (D101) as a fallback?

## Done when

- Widget tests: a drag of one notch on the left dial adds 10 kg; four notches on the right dial add 10 kg in all (wrap); DONE logs the total.

## Notes (done)

- `lib/views/weight_dials.dart`: `WeightDials` (keys `dial-big`, `dial-fine`, `log-kg-value` on the total, `log-kg-last`). Dials are 52 dp with a 10 / 2.5 label. The left hand points at the tens (16 notches, it goes round, no wall at 150 kg). The right hand points at 0 / 2.5 / 5 / 7.5.
- `lib/views/set_log.dart`: the first `Expanded` of the strip row is now `WeightDials` (it was the kg `_Stepper`). The strip keeps its 94 dp height, so the card loses no room.
- `lib/store.dart`: `carryToNext` (see the choice on DONE below).
- i18n: `log.last` (LAST {kg} / ULTIMA {kg}), `log.dialBig`, `log.dialFine` (screen-reader labels).
- Tests: `test/weight_dials_test.dart` (9). Updated: set_log, card_gestures, card_rows.
- Phone check (OPPO LRV4L7TSW8T4BECU, 360 x 791 dp, release build with the upload key, `adb install -r`): nothing clipped. Two notches up on the left dial: 52.5 -> 72.5. One up on the right: 72.5 -> 75 (the hand wraps to 0). A tap on a dial: no change. A tap on the total: the keypad with 75. DONE: the new set took the total on screen (55 x 17). Shots in `build/phone/t06_*.png` of the worktree (not in git). The USB link dropped twice; each step waits for the device.

## Choices (owner asleep; change any of them)

- Turn = a drag up (more) or down (less), 18 dp a notch, with a selection haptic per notch. Not a turn round the dial as in the mockup: the dial is small, and a drag round it starts sideways, so the card swipe (D66) won it. A sideways swipe over a dial still changes the card. The hands still move like a clock.
- A tap on a dial does nothing. A tap on the total opens the keypad (D101, the owner's answer).
- Never below 0 kg. The top is the old 999 kg cap (no wall at 150).
- LAST = the weight of the same set number on the last day of this move; past that day's sets, its last set; "—" with no last day.
- Bodyweight moves keep the dials. Spec rule 11 says "no weight strip today", but today they have one, and D122 allows added weight.
- DONE logs what the strip shows (spec rule 1). Before, a change to the newest done set did not reach the next set: the next set took the last day's set of its number (D107). Now a change to the newest set is carried (muted, D84) into the coming set (`store.carryToNext`). A change to an older set (a tapped row) does not touch the coming set. This covers reps too.

## Merge note for ticket 05 (reps slider, same 04 base)

- Shared file: `lib/views/set_log.dart`. 06 changed: the header comment; an `import 'weight_dials.dart'`; `save()` (it now also calls `store.carryToNext` for the newest set); the first `Expanded` of the strip row (kg); and a new static `_lastKg`. The second `Expanded` (the reps `_Stepper`) and `_Stepper` / `_RepeatButton` are not changed, so 05 can replace them. After the merge, check that the reps slider calls `save(reps: ...)`, so its value reaches the coming set too.
- If 05 removes `_Stepper` and `_RepeatButton`, nothing in 06 uses them.
- Tests: 06 changed only the kg parts of `set_log_test.dart` and `card_gestures_test.dart` (a `_dial` helper; the kg stepper loops are now dial drags).
