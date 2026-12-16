---
name: simplify-map
description: Simplify PUMPLEX wayfinder map on wayfinder/simplify; owner says all com.alex.pumplex data can be lost
metadata:
  node_type: memory
  type: project
  originSessionId: 147885ec-415d-400d-9b73-07ec8ec5a401
  modified: 2026-12-13T15:19:42.669Z
---

Wayfinder map "Simplify PUMPLEX": `docs/tickets/simplify/MAP.md` on branch `wayfinder/simplify`
(worktree `.claude/worktrees/simplify`). Map CLOSED 13 Dec 2026: `SPEC.md` written (commit 7d3a51f). D374–D421 used;
next free D440. MERGED into main 13 Dec 2026 (08232a8, owner asked me to merge); wiki started in docs/wiki (2587e88) with the lessons. Leftover worktree folders under .claude/worktrees (sb-*, merge-simplify, wiki-init) are locked by daemons: delete after a PC restart.
Open owner point: the number keypad (ArcadeKeypad) is kept; without it screens + sheets would be 9, not 10.

Owner decision (13 Dec 2026): all data in `com.alex.pumplex` can be lost; cut the UPGRADE scene and old-app import;
backup stays but its format can change.

**Why:** the owner wants a massively simpler app; old saves hold it back.
**How to apply:** do not plan save migrations for pumplex in this effort; still never touch gym_app / gym_app.anca.
Related: [[buddy-hub-map]], [[workout-buddy-maps]].

Owner, 14 Dec 2026: after the home-list merge into main, add docs/rules.md: only the rules in force now, grouped by screen, each with its D-number; decisions.md stays as the history. **Why:** decisions.md is 345 rows / 181 KB, 133 replaced, too big for agents. **How to apply:** do it right after the home-list merge, include D440–D468.
