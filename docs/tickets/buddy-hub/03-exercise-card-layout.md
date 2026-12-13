---
title: Exercise card layout
labels: [wayfinder:prototype]
parent: MAP.md
status: closed
assignee: claude (session of Mno)
blocked_by: [01-decision-constraints.md]
---

# Exercise card layout

## Question

Which less crowded Exercise card do we build? Ideas to test: the dots row goes into the title row as "2 / 6"; only the current set row is big and done rows shrink; the EDIT pencil stays. Also the card touches: tap a ghost row to copy its values; hold a done row to edit or remove it (`showExerciseEdit`, `PxIcon('trash')`). Show 2 or 3 layouts at 360 x 780 dp; the owner picks.

## Owner calls

From [constraints.md](constraints.md):

- D100, D164: the dots jump to a card on tap. Does "2 / 6" in the title row replace them, and is jump-by-tap dropped?
- D235: a tap on a done row edits it today. Does hold replace tap? A remove still asks first (D136).

## Owner answers (13 Dec 2026)

Still open: the prototype (2 or 3 card layouts) closes this ticket.

- "2 / 6" in the title row replaces the dots; tap-to-jump is dropped (swipe and NEXT MOVE stay). Frees 32 dp.
- A tap on a done row still edits it (D235). A hold removes it, after a confirm (D136).
- A tap on a ghost row copies its weight and reps to the dials and the slider.

## Prototype

Throwaway branch `prototype/buddy-hub` (4f2254e), file `docs/moodboard/buddy-hub/prototype.html?q=card&v=A` (variants A, B, C). Owner picked B.

## Resolution (13 Dec 2026)

Owner picked **B, Ladder** (prototype `prototype/buddy-hub`, `?q=card&v=B`):

- One list of set rows, top to bottom. Done rows are thin lime rows above; ghost rows are thin dashed rows below.
- The current row opens in place (pink frame) and holds the weight dials, the total and the reps slider. There is no separate log strip.
- The world is shorter (about 210 dp in the prototype) to give the card room.
- Title row: name, "2 / 5", EDIT pencil. No dots.
- Touches as answered: tap a done row = edit, hold = remove with a confirm, tap a ghost row = copy its values.
