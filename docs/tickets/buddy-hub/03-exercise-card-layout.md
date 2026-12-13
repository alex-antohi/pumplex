---
title: Exercise card layout
labels: [wayfinder:prototype]
parent: MAP.md
status: open
assignee:
blocked_by: [01-decision-constraints.md]
---

# Exercise card layout

## Question

Which less crowded Exercise card do we build? Ideas to test: the dots row goes into the title row as "2 / 6"; only the current set row is big and done rows shrink; the EDIT pencil stays. Also the card touches: tap a ghost row to copy its values; hold a done row to edit or remove it (`showExerciseEdit`, `PxIcon('trash')`). Show 2 or 3 layouts at 360 x 780 dp; the owner picks.

## Owner calls

From [constraints.md](constraints.md):

- D100, D164: the dots jump to a card on tap. Does "2 / 6" in the title row replace them, and is jump-by-tap dropped?
- D235: a tap on a done row edits it today. Does hold replace tap? A remove still asks first (D136).
