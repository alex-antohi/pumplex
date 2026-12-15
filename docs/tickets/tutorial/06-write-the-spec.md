---
title: Write the tutorial spec
labels: [wayfinder:task]
status: closed
assignee: claude
parent: MAP.md
blocked_by: [03-tutorial-look.md, 04-tips-list.md, 05-reminders-skip-replay.md]
---

# Write the tutorial spec

## Question

Write `docs/tickets/tutorial/SPEC.md` from the closed tickets and their decisions, ready for `/to-tickets`.
It points at the swipe-log spec and does not repeat it.

Also blocked by tickets on other maps (check they are closed on their branches): "Burger place and how the menu
opens" (`wayfinder/burger-menu`). The progression tickets are closed (D560–D570). Settle anything left in "Not yet specified" first.

## Resolution (15 Dec 2026)

Spec written: [SPEC.md](SPEC.md). It names the real controls after the other builds (swipe rows, day rail, burger and
Menu, level button) and lists what this build needs from each. One Fable review: D619, D640–D645 (block D640–D649 from
the orchestrator). Eight owner questions (Q1–Q8) are open in the spec; their answers take D646–D649. Next: the owner's
OK, then `/to-tickets` into `docs/tickets/tutorial-build/`.
