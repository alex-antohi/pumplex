---
title: Active workout bar
labels: [wayfinder:prototype]
parent: MAP.md
status: closed
assignee: claude (session of Mno)
blocked_by: [02-buddy-hub-home.md, 03-exercise-card-layout.md, 04-world-touches.md]
---

# Active workout bar

## Question

Which buttons stay in the dialogue bar during the active workout, and how is it drawn? LOG SET is the big button. Remove what moved to the world or the card; keep one bar look shared with the hub. Show 2 or 3 options, in the full screen with the chosen card.

## Owner calls

From [constraints.md](constraints.md):

- D228, D229: "DONE – YOUR TURN" becomes LOG SET.
- D230, D239: which of TIP, HISTORY, NEXT MOVE, ONE MORE SET, UNDO leave the bar?
- D163, D164: UNDO is also a plate under the scene. Pick one home.

## Owner answers (13 Dec 2026)

Still open: the prototype (the bar drawn in the full screen) closes this ticket.

- The bar holds LOG SET (big) plus HISTORY, NEXT MOVE and ONE MORE SET (about 110 dp each).
- TIP moves to the Buddy tap ([World touches](04-world-touches.md)). UNDO lives only on its plate under the scene.

## Prototype

Throwaway branch `prototype/buddy-hub` (4eb2dd1), file `docs/moodboard/buddy-hub/prototype.html?q=bar&v=A` (variants A, B, C, each with the Ladder card). Owner picked B.

## Resolution (13 Dec 2026)

Owner picked **B, one row** (prototype `prototype/buddy-hub` 4eb2dd1, `?q=bar&v=B`). This replaces the earlier answer (LOG SET plus three small buttons).

- The bar is one row of about 64 dp: NEXT MOVE on the left, a wide LOG SET on the right (thumb side, about 70 % of the width).
- ONE MORE SET leaves the bar: it is a "+ ONE MORE SET" row at the end of the set ladder.
- HISTORY leaves the bar: it is a "LAST 60 x 8 · HISTORY" line inside the open set row; a tap puts the history line in the bubble (D239 behaviour).
- TIP is the Buddy tap ([World touches](04-world-touches.md)); UNDO is the plate under the scene.
- The world gets about 50 dp back (about 250 dp in the prototype).
