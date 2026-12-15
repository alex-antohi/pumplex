---
title: Decision constraints
labels: [wayfinder:task]
parent: MAP.md
status: closed
assignee: claude (session of Mno)
blocked_by: []
---

# Decision constraints

## Question

Which decisions in `docs/decisions.md` and rules in `docs/product-rules.md` does this map keep, and which must the owner change? Write `constraints.md` next to this ticket: one row per D-number with KEEP or CHANGE, the rule in one line, and the ticket that decides each CHANGE item. Start with D13, D36, D96, D110, D208, D279, D394, D398, D400, D410, D411, D412, D416, D419, D421 and the area code in `lib/game/content.dart` (`defaultAreaFor`, `Area.defaultFor`). Also list every place in `lib/` that uses the class to pick the area.

## Resolution

Listed in [constraints.md](constraints.md): about 40 decisions and 10 rules, each with KEEP or CHANGE and the ticket that decides it. The CHANGE items are D38, D49, D96, D110, D115, D279, D394 (door only), D398, D400, D410, D411, D416, D419, D424, D421 and D157. D400 is the one that ties class to area: 9 places in `lib/` (`Area.defaultFor`, `defaultAreaFor`, two calls in `lib/main.dart`, the home marker in the AREA card). Nothing is decided here.
