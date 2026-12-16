---
title: Pace table
labels: [wayfinder:task]
parent: MAP.md
status: closed
assignee: claude (session of Mno)
blocked_by: []
---

# Pace table

## Question

When does a typical lifter reach each level from 1 to 50? Use the XP rules in force (10 per set, +50 for the first set of a workout, 8% critical ×3) and the level curve in `docs/rules.md`. Take the sets per workout from the plan size of each mode (Sofa to Nightmare, see the plan builder in `lib/`) and 2, 3 and 4 workouts a week. Write `pace-table.md` next to this ticket: for each mode and frequency, the week and the workout number of each level. Mark the levels that open something today (titles 1, 3, 6, 10, 15, 20, 25, 30, 40, 50; colours 6, 10, 15, 20).

## Resolution

Done on 15 Dec 2026. The table is in [pace-table.md](pace-table.md). It uses 3 sets per move (the plan has no fixed set count: D111, D505), the moves per day of D33, and the expected XP of 8% critical ×3. The code curve matches `docs/rules.md`. Level 10 comes at week 2 to 5, level 20 at week 4 to 16, level 50 at week 22 to 94, depending on mode and workouts a week.
