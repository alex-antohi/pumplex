# 05 Vertical reps slider

Status: open. Needs owner: no. Spec rule 9. D236.

## What

- A vertical slider on the card, 1 rep per notch (range 1–30), snaps on release, haptic `selectionClick` per notch.
- A ghost mark at last time's reps. The value is the reps of the next DONE.
- Replaces the reps stepper in `lib/views/set_log.dart`. Shows on bodyweight moves too.
- Notches big enough for a thumb (the mockup's 7 px is too small: use at least 12 dp per notch, or a shorter visible range that scrolls).

## Done when

- Widget test: a drag of 3 notches up changes reps by +3; DONE logs that value.
