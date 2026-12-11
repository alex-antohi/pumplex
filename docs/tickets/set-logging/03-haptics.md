# 03 Haptics per kind of set

Status: done. Needs owner: no. Spec rule 3. Keeps D94: the critical heavy haptic moved from `main.dart` `_addSet` into `setHaptic`, so a set gives one haptic, not two.

## What

- A pure function `setHaptic(...)` returns the kind: heavy (critical or first of session), medium (normal), selection (past the cap).
- `_hit` calls it. `_undo` uses `lightImpact`, and does nothing at 0 sets (no false −1 SET).

## Done when

- Unit test of the function for each case.
- Widget test: a tap on the object sends `HapticFeedbackType.mediumImpact` or heavy; an undo sends `lightImpact`.
