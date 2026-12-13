---
title: Baseline numbers and capability list
labels: [wayfinder:task]
status: closed
assignee: claude (baseline session)
parent: MAP.md
blocked_by: []
---

# Baseline numbers and capability list

## Question

What are today's numbers, and where does each capability live? On `main` plus `origin/lifting-buddy`, count:
screens and sheets; taps from app open to the first logged set (new player, returning player with a plan,
returning player without a plan); setup steps; player-facing words and rules (XP bonuses, modes, titles, tags,
button labels). Then list every player capability (log a set, plan days, add / forge / edit an exercise, past
sessions, lifter editor, backup and restore, ...) with the screen or sheet that holds it. Write the result to
`docs/tickets/simplify/baseline.md`. AFK: read the code and `screenmap/flowchart.md`; a phone check is optional.

## Resolution

See [baseline.md](baseline.md) (13 Dec 2026, from code on `origin/lifting-buddy` a3c6909, no phone run).

- 17 screens and sheets (10 screens, 7 sheets), plus 9 confirm dialogs and 3 overlays.
- Taps to the first set: new player 9; returning with a plan 2 (1 with an open workout); returning without a plan 2 with history, 5 without.
- 4 setup steps, none with a required choice.
- 63 rules, 54 button labels, 36 game terms, 556 distinct English words without exercise names.
