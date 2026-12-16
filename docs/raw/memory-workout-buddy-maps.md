---
name: workout-buddy-maps
description: "Workout-buddy pivot is planned as two wayfinder maps on two branches (more sports, multiplayer); where they live and the D-number ranges"
metadata:
  node_type: memory
  type: project
  originSessionId: 8ca1bfb4-ebe7-4182-ae80-abc377de74ec
  modified: 2026-12-13T11:34:58.878Z
---

The owner split the workout-buddy pivot (13 Dec 2026) into two wayfinder maps, each on its own branch and worktree:
- More sports: `docs/tickets/workout-buddy/MAP.md` on `wayfinder/more-sports` (worktree `.claude/worktrees/more-sports`).
- Multiplayer (shared workout): `docs/tickets/multiplayer/MAP.md` on `wayfinder/multiplayer` (worktree `.claude/worktrees/multiplayer`). Its build comes after more-sports.
- Both split from `wayfinder/workout-buddy` at b8097ac (frozen; cut from origin/lifting-buddy).

**Why:** the owner wants the two features apart. Edit each map only on its own branch.
**How to apply:** parallel ticket sessions get reserved D-number ranges (used so far up to D343: 09 = D304–D313, 06a = D314–D323, 07a = D324–D333, 11 = D334–D343). Climbing decisions were renumbered D274–D282 -> D344–D352 (clash with buddy-hub D271–D283). Reserved: 10a = D353–D362, fog review = D363–D372. Next free D-number: D373. Related: [[lifting-buddy-tickets]].
