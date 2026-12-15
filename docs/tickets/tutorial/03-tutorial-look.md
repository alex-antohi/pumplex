---
title: The look of a tutorial step
labels: [wayfinder:prototype]
status: closed
assignee: claude
parent: MAP.md
blocked_by: [02-tutorial-steps.md]
---

# The look of a tutorial step

## Question

How does a tutorial step look and move on the phone? Compare in `docs/moodboard/tutorial/`: a Buddy tip
in the Coach bubble with a pulsing ring (D212) on the real control, the same with a dim layer and a
spotlight, and the nudge alone. Decide when the spotlight is used (owner: only if it does not slow the start
much), how the player sees SKIP, how a step ends, and the reduced-motion version. Use the real home,
set row and Coach bubble; no look-alikes. Draw Home as it will be: the swipe-log row with no LOG SET bar
(D506–D508), the day rail (day-rail spec on `lift-feel`) and the burger (D539 on `wayfinder/burger-menu`).

## Resolution (15 Dec 2026)

Owner picked **variant B, Spotlight** in [the mockup](../../moodboard/tutorial/index.html) (commit 0461bf5b). Decision D618.

- Step 1: dim layer with two lit holes (the open row, the Coach bubble), 0.2 s fade, no tap, taps go through;
  lime ring on the row with the D512 nudge inside; the Buddy line and SKIP in the bubble.
- Steps 2 and 3, Tips and Reminders: ring + bubble, screen live.
- Reduced motion: dim at once, static ring, no nudge.
- Rejected: A (ring + tip only; the tip can be missed), C (nudge only; a swipe right to log is unusual and motion
  alone may not explain it).
