# 03 Haptics per kind of set

Status: done. Needs owner: no. Spec rule 3. Builds the haptic part of D94.

## What

- A pure function `setHaptic(...)` returns the kind: heavy (critical or first of session), medium (normal), selection (past the cap).
- `_hit` calls it. `_undo` uses `lightImpact`.

## Done when

- Unit test of the function for each case.
- Widget test: a tap on the object sends `HapticFeedbackType.mediumImpact` or heavy; an undo sends `lightImpact`.
