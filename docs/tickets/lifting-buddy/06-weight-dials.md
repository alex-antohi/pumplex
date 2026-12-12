# 06 Two weight dials

Status: open. Needs owner: answered (a tap on the total opens the keypad, D101). Spec rule 10. D237.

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
