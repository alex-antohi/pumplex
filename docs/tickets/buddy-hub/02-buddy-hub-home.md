---
title: Buddy hub on HOME
labels: [wayfinder:prototype]
parent: MAP.md
status: open
assignee:
blocked_by: [01-decision-constraints.md]
---

# Buddy hub on HOME

## Question

How does HOME look and behave when the Buddy leads? First draft to test: the big button is START (today's quest card); the small row is NEW WORKOUT, EDIT PLAN, LAST TIME, HISTORY; the quest cards stay above and swipe. NEW WORKOUT asks: Plan day (`showPlanSheet`) or One-off workout (`showChalkSheet`). Show 2 or 3 options, with the bubble lines on screen. No joke lines.

## Owner calls

From [constraints.md](constraints.md):

- D49, D148, D152, D181: HOME is per-card START WORKOUT. Which day does the bar's START start, and where do the move lists go?
- D130: the label START WORKOUT becomes START?
- D149, D167, D133: EDIT PLAN in the bar has no card. Which day does it open? Is `showPlanSheet` also a day picker?
- D134 "no new remark texts anywhere": may the Buddy speak on HOME, and with which kind of line?
- D49 "no hub screen": the hub must stay a state of the workout scene.

## Owner answers (13 Dec 2026)

Still open: the prototype (2 or 3 HOME options) closes this ticket.

- The quest cards stay and swipe. The bar's big button starts the card on screen (keeps D49, one tap).
- The label stays START WORKOUT (RO ÎNCEPE ANTRENAMENTUL).
- EDIT PLAN in the bar opens the day of the card on screen. With no plan it reads MAKE A PLAN.
- The Buddy speaks on HOME with facts only ("Next up: Legs. 5 moves.", "Last time: Push, 3 days ago."). No greeting, no remark. D134 changes to allow these lines.
- NEW WORKOUT turns the bar into PLAN DAY (`showPlanSheet`) and JUST TODAY (`showChalkSheet`), plus BACK.

## Prototype

Throwaway branch `prototype/buddy-hub` (4f2254e), file `docs/moodboard/buddy-hub/prototype.html?q=home&v=A` (variants A, B, C). Waiting for the owner's pick.
